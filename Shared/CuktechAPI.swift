import Foundation

public enum CuktechAPIError: LocalizedError {
    case invalidURL
    case unauthorized
    case httpError(Int, String)
    case serverError(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "服务器地址无效"
        case .unauthorized:
            return "访问密钥无效或缺失（401）"
        case .httpError(let code, let msg):
            return "HTTP \(code): \(msg)"
        case .serverError(let msg):
            return msg
        }
    }
}

public struct CuktechAPI: Sendable {
    public let baseURL: String
    public let apiKey: String
    public let timeout: TimeInterval

    public init(
        baseURL: String = AppConfig.savedServerURL,
        apiKey: String = AppConfig.savedAPIKey,
        timeout: TimeInterval = 8
    ) {
        let parsed = AppConfig.parseEndpoint(baseURL, fallbackKey: apiKey)
        self.baseURL = parsed.baseURL
        self.apiKey = parsed.apiKey
        self.timeout = timeout
    }

    private func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout + 2
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }

    private func endpoint(_ path: String) throws -> URL {
        guard let url = URL(string: baseURL + path) else {
            throw CuktechAPIError.invalidURL
        }
        return url
    }

    private func applyAuth(_ req: inout URLRequest) {
        if !apiKey.isEmpty {
            req.setValue(apiKey, forHTTPHeaderField: "X-API-Key")
        }
    }

    private func get<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        let url = try endpoint(path)
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = timeout
        applyAuth(&req)
        let session = makeSession()
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse {
            if http.statusCode == 401 {
                throw CuktechAPIError.unauthorized
            }
            if !(200...299).contains(http.statusCode) {
                let body = String(data: data, encoding: .utf8) ?? ""
                throw CuktechAPIError.httpError(http.statusCode, body)
            }
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func post(_ path: String, body: [String: Any]) async throws {
        let url = try endpoint(path)
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = timeout
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyAuth(&req)
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let session = makeSession()
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse {
            if http.statusCode == 401 {
                throw CuktechAPIError.unauthorized
            }
            if !(200...299).contains(http.statusCode) {
                let msg = String(data: data, encoding: .utf8) ?? "请求失败"
                throw CuktechAPIError.httpError(http.statusCode, msg)
            }
        }
        if let ack = try? JSONDecoder().decode(ActionAck.self, from: data), ack.ok == false {
            throw CuktechAPIError.serverError(ack.error ?? "操作失败")
        }
    }

    public func fetchStatus() async throws -> ChargerStatus {
        try await get("/api/status", as: ChargerStatus.self)
    }

    public func fetchChargeLimits() async throws -> [String: PortChargeLimit] {
        let resp = try await get("/api/charge-limits", as: ChargeLimitsResponse.self)
        return resp.limits
    }

    public func fetchEnergyStats(period: String = "today") async throws -> EnergyStats {
        try await get("/api/energy/stats?period=\(period)", as: EnergyStats.self)
    }

    public func fetchTotalPowerChart(minutes: Int = 30) async throws -> [PowerPoint] {
        let resp = try await get("/api/chart?minutes=\(minutes)", as: ChartResponse.self)
        guard let series = resp.datasets.power?.first(where: { $0.label.lowercased() == "total" }) else {
            return []
        }
        let count = min(resp.labels.count, series.data.count)
        guard count > 0 else { return [] }
        let step = max(1, count / 60)
        var points: [PowerPoint] = []
        var idx = 0
        while idx < count {
            let val = series.data[idx] ?? 0
            points.append(PowerPoint(id: idx, label: resp.labels[idx], power: max(0, val)))
            idx += step
        }
        if let last = points.last, last.id != count - 1 {
            points.append(PowerPoint(id: count - 1, label: resp.labels[count - 1], power: max(0, series.data[count - 1] ?? 0)))
        }
        return points
    }

    public func setPort(_ port: PortID, on: Bool) async throws {
        try await post("/api/port", body: [
            "port": port.rawValue,
            "action": on ? "on" : "off",
        ])
    }

    public func setPIID(_ piid: Int, value: Int) async throws {
        try await post("/api/set", body: [
            "piid": piid,
            "value": value,
        ])
    }

    public func setCountdown(port: PortID, minutes: Int) async throws {
        let clamped = max(0, min(1440, minutes))
        try await setPIID(port.countdownPIID, value: clamped)
    }

    public func setSceneMode(_ mode: SceneMode) async throws {
        try await setPIID(5, value: mode.rawValue)
    }

    public func setProtocol(port: PortID, proto: String, on: Bool) async throws {
        try await post("/api/protocol", body: [
            "port": port.rawValue,
            "protocol": proto.lowercased(),
            "action": on ? "on" : "off",
        ])
    }

    public func setChargeLimit(port: PortID, wh: Double, mode: String) async throws {
        let clamped = max(0, min(1000, wh))
        try await post("/api/charge-limits", body: [
            "port": port.rawValue,
            "wh": clamped,
            "mode": mode,
        ])
    }

    public func setBLEEnabled(_ enabled: Bool) async throws {
        try await post("/api/enable", body: ["enabled": enabled])
    }

    public func pingLatencyMs() async throws -> Int {
        let start = Date()
        _ = try await fetchStatus()
        return Int(Date().timeIntervalSince(start) * 1000)
    }
}
