import Foundation
import SwiftUI

public enum AppConfig {
    public static let defaultServerURL = "http://192.168.8.219:18199"
    public static let serverURLKey = "cuktech_server_url"
    public static let apiKeyStorageKey = "cuktech_api_key"

    public static var bundledDefaultURL: String {
        if let v = Bundle.main.object(forInfoDictionaryKey: "CuktechDefaultURL") as? String {
            let trimmed = v.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
        }
        return defaultServerURL
    }

    public static var bundledDefaultKey: String {
        if let v = Bundle.main.object(forInfoDictionaryKey: "CuktechDefaultKey") as? String {
            return v.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    public static func normalizedURL(_ raw: String) -> String {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return bundledDefaultURL }
        if !trimmed.hasPrefix("http://") && !trimmed.hasPrefix("https://") {
            trimmed = "http://" + trimmed
        }
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        return trimmed
    }

    /// Parses either a plain base URL + separate API key, or a combined URL like
    /// `https://cuktech.example.com?key=xxxx` / `https://cuktech.example.com#xxxx`.
    public static func parseEndpoint(_ rawURL: String, fallbackKey: String = "") -> (baseURL: String, apiKey: String) {
        let normalized = normalizedURL(rawURL)
        let fallback = fallbackKey.trimmingCharacters(in: .whitespacesAndNewlines)

        guard var comps = URLComponents(string: normalized) else {
            return (normalized, fallback)
        }

        var extractedKey = ""
        if let items = comps.queryItems {
            for item in items where item.name == "key" || item.name == "token" {
                if let val = item.value, !val.isEmpty {
                    extractedKey = val
                }
            }
            let remaining = items.filter { $0.name != "key" && $0.name != "token" }
            comps.queryItems = remaining.isEmpty ? nil : remaining
        }
        if extractedKey.isEmpty, let frag = comps.fragment, !frag.isEmpty {
            extractedKey = frag
            comps.fragment = nil
        }

        var cleanBase = comps.string ?? normalized
        while cleanBase.hasSuffix("/") {
            cleanBase.removeLast()
        }
        let finalKey = extractedKey.isEmpty ? fallback : extractedKey
        return (cleanBase, finalKey)
    }

    public static func combinedShareURL(baseURL: String, apiKey: String) -> String {
        let parsed = parseEndpoint(baseURL, fallbackKey: apiKey)
        if parsed.apiKey.isEmpty {
            return parsed.baseURL
        }
        return "\(parsed.baseURL)?key=\(parsed.apiKey)"
    }

    public static func resolveEffectiveEndpoint(overrideURL: String = "", overrideKey: String = "") -> (baseURL: String, apiKey: String) {
        let trimmedOverrideURL = overrideURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedOverrideKey = overrideKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedOverrideURL.isEmpty {
            return parseEndpoint(
                trimmedOverrideURL,
                fallbackKey: trimmedOverrideKey.isEmpty ? savedAPIKey : trimmedOverrideKey
            )
        }
        return parseEndpoint(savedServerURL, fallbackKey: trimmedOverrideKey.isEmpty ? savedAPIKey : trimmedOverrideKey)
    }

    public static func syncToSharedKeychain() {
        _ = SharedKeychain.set(savedServerURL, forKey: serverURLKey)
        _ = SharedKeychain.set(savedAPIKey, forKey: apiKeyStorageKey)
    }

    public static var savedServerURL: String {
        get {
            if let kc = SharedKeychain.string(forKey: serverURLKey), !kc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return normalizedURL(kc)
            }
            if let ud = UserDefaults.standard.string(forKey: serverURLKey), !ud.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return normalizedURL(ud)
            }
            return normalizedURL(bundledDefaultURL)
        }
        set {
            let clean = normalizedURL(newValue)
            UserDefaults.standard.set(clean, forKey: serverURLKey)
            _ = SharedKeychain.set(clean, forKey: serverURLKey)
        }
    }

    public static var savedAPIKey: String {
        get {
            if let kc = SharedKeychain.string(forKey: apiKeyStorageKey) {
                let trimmed = kc.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
            if let ud = UserDefaults.standard.string(forKey: apiKeyStorageKey) {
                let trimmed = ud.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
            return bundledDefaultKey
        }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            UserDefaults.standard.set(clean, forKey: apiKeyStorageKey)
            _ = SharedKeychain.set(clean, forKey: apiKeyStorageKey)
        }
    }
}

public enum PortID: String, CaseIterable, Identifiable, Codable, Sendable {
    case c1 = "c1"
    case c2 = "c2"
    case c3 = "c3"
    case a = "a"

    public var id: String { rawValue }

    public var statusKey: String {
        switch self {
        case .c1: return "1"
        case .c2: return "2"
        case .c3: return "3"
        case .a:  return "4"
        }
    }

    public var displayName: String {
        switch self {
        case .c1: return "USB-C1"
        case .c2: return "USB-C2"
        case .c3: return "USB-C3"
        case .a:  return "USB-A"
        }
    }

    public var shortName: String {
        switch self {
        case .c1: return "C1"
        case .c2: return "C2"
        case .c3: return "C3"
        case .a:  return "A"
        }
    }

    public var countdownPIID: Int {
        switch self {
        case .c1: return 9
        case .c2: return 10
        case .c3: return 11
        case .a:  return 12
        }
    }

    public var supportedProtocols: [String] {
        switch self {
        case .c1, .c2: return ["pd", "pps", "ufcs"]
        case .c3, .a:  return ["ufcs", "scp"]
        }
    }

    public var symbolName: String {
        switch self {
        case .c1, .c2, .c3: return "bolt.fill"
        case .a: return "powerplug.fill"
        }
    }
}

public enum SceneMode: Int, CaseIterable, Identifiable, Sendable {
    case ai = 1
    case digital = 2
    case singlePort = 3
    case balanced = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .ai: return "AI 智能"
        case .digital: return "数码生态"
        case .singlePort: return "单口优先"
        case .balanced: return "均衡模式"
        }
    }

    public var symbolName: String {
        switch self {
        case .ai: return "sparkles"
        case .digital: return "laptopcomputer.and.iphone"
        case .singlePort: return "bolt.circle.fill"
        case .balanced: return "scale.3d"
        }
    }
}

public enum ScreenSaveTime: Int, CaseIterable, Identifiable, Sendable {
    case min1 = 5
    case min5 = 1
    case min10 = 2
    case min30 = 3
    case alwaysOn = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .min1: return "1分钟"
        case .min5: return "5分钟"
        case .min10: return "10分钟"
        case .min30: return "30分钟"
        case .alwaysOn: return "常亮"
        }
    }
}

public struct PortTelemetry: Codable, Equatable, Sendable {
    public let voltage: Double
    public let current: Double
    public let power: Double
    public let active: Bool
    public let protocolName: String
    public let enabled: Bool

    enum CodingKeys: String, CodingKey {
        case voltage, current, power, active, enabled
        case protocolName = "protocol"
    }

    public init(
        voltage: Double = 0,
        current: Double = 0,
        power: Double = 0,
        active: Bool = false,
        protocolName: String = "idle",
        enabled: Bool = true
    ) {
        self.voltage = voltage
        self.current = current
        self.power = power
        self.active = active
        self.protocolName = protocolName
        self.enabled = enabled
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        voltage = (try? c.decode(Double.self, forKey: .voltage)) ?? 0
        current = (try? c.decode(Double.self, forKey: .current)) ?? 0
        power = (try? c.decode(Double.self, forKey: .power)) ?? 0
        active = (try? c.decode(Bool.self, forKey: .active)) ?? false
        protocolName = (try? c.decode(String.self, forKey: .protocolName)) ?? "idle"
        enabled = (try? c.decode(Bool.self, forKey: .enabled)) ?? true
    }

    public var displayProtocol: String {
        let trimmed = protocolName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed.lowercased() == "idle" {
            return enabled ? "空闲" : "已关断"
        }
        return trimmed
    }
}

public struct ChargerStatus: Codable, Equatable, Sendable {
    public let connected: Bool
    public let authenticated: Bool
    public let ports: [String: PortTelemetry]
    public let settings: [String: Int]
    public let protocolSwitches: [String: [String: Bool]]
    public let deviceModel: String
    public let firmwareVersion: String
    public let mqttConnected: Bool

    enum CodingKeys: String, CodingKey {
        case connected, authenticated, ports, settings
        case protocolSwitches = "protocol_switches"
        case deviceModel = "device_model"
        case firmwareVersion = "firmware_version"
        case mqttConnected = "mqtt_connected"
    }

    public init(
        connected: Bool = false,
        authenticated: Bool = false,
        ports: [String: PortTelemetry] = [:],
        settings: [String: Int] = [:],
        protocolSwitches: [String: [String: Bool]] = [:],
        deviceModel: String = "CUKTECH 10 Ultra",
        firmwareVersion: String = "--",
        mqttConnected: Bool = false
    ) {
        self.connected = connected
        self.authenticated = authenticated
        self.ports = ports
        self.settings = settings
        self.protocolSwitches = protocolSwitches
        self.deviceModel = deviceModel
        self.firmwareVersion = firmwareVersion
        self.mqttConnected = mqttConnected
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        connected = (try? c.decode(Bool.self, forKey: .connected)) ?? false
        authenticated = (try? c.decode(Bool.self, forKey: .authenticated)) ?? false
        ports = (try? c.decode([String: PortTelemetry].self, forKey: .ports)) ?? [:]

        var parsedSettings: [String: Int] = [:]
        if let rawDict = try? c.decode([String: FlexibleInt].self, forKey: .settings) {
            for (k, v) in rawDict {
                if let intVal = v.intValue {
                    parsedSettings[k] = intVal
                }
            }
        }
        settings = parsedSettings

        protocolSwitches = (try? c.decode([String: [String: Bool]].self, forKey: .protocolSwitches)) ?? [:]
        deviceModel = (try? c.decode(String.self, forKey: .deviceModel)) ?? "CUKTECH 10 Ultra"
        firmwareVersion = (try? c.decode(String.self, forKey: .firmwareVersion)) ?? "--"
        mqttConnected = (try? c.decode(Bool.self, forKey: .mqttConnected)) ?? false
    }

    public func telemetry(for port: PortID) -> PortTelemetry {
        ports[port.statusKey] ?? PortTelemetry()
    }

    public var totalPower: Double {
        PortID.allCases.reduce(0.0) { $0 + telemetry(for: $1).power }
    }

    public var activePorts: [PortID] {
        PortID.allCases.filter { telemetry(for: $0).active }
    }

    public func countdownMinutes(for port: PortID) -> Int {
        settings[String(port.countdownPIID)] ?? 0
    }

    public var sceneMode: SceneMode {
        SceneMode(rawValue: settings["5"] ?? 1) ?? .ai
    }

    public var screenSaveTime: ScreenSaveTime {
        ScreenSaveTime(rawValue: settings["6"] ?? 1) ?? .min5
    }

    public var usbASmallCurrent: Bool {
        (settings["15"] ?? 0) == 1
    }

    public var idleScreenOff: Bool {
        (settings["19"] ?? 0) == 1
    }

    public var screenRotationLock: Bool {
        (settings["20"] ?? 0) == 1
    }

    public func isProtocolEnabled(_ proto: String, on port: PortID) -> Bool {
        protocolSwitches[port.rawValue]?[proto.lowercased()] ?? true
    }

    public static var placeholder: ChargerStatus {
        ChargerStatus(
            connected: true,
            authenticated: true,
            ports: [
                "1": PortTelemetry(voltage: 19.9, current: 2.8, power: 55.7, active: true, protocolName: "PD", enabled: true),
                "2": PortTelemetry(voltage: 9.0, current: 2.1, power: 18.9, active: true, protocolName: "PPS", enabled: true),
                "3": PortTelemetry(voltage: 0, current: 0, power: 0, active: false, protocolName: "idle", enabled: true),
                "4": PortTelemetry(voltage: 0, current: 0, power: 0, active: false, protocolName: "idle", enabled: true),
            ],
            settings: ["5": 1, "6": 1, "9": 45, "19": 1],
            protocolSwitches: [
                "c1": ["pd": true, "pps": true, "ufcs": true],
                "c2": ["pd": true, "pps": true, "ufcs": true],
                "c3": ["ufcs": true, "scp": true],
                "a":  ["ufcs": true, "scp": true],
            ],
            deviceModel: "CUKTECH 10 Ultra",
            firmwareVersion: "2.1.2_0079",
            mqttConnected: true
        )
    }
}

public struct PortChargeLimit: Codable, Equatable, Sendable {
    public let wh: Double
    public let mode: String
    public let fired: Bool
    public let sessionWh: Double
    public let sessionSec: Double
    public let avgPowerW: Double
    public let isCharging: Bool

    enum CodingKeys: String, CodingKey {
        case wh, mode, fired
        case sessionWh = "session_wh"
        case sessionSec = "session_sec"
        case avgPowerW = "avg_power_w"
        case isCharging = "is_charging"
    }

    public init(
        wh: Double = 0,
        mode: String = "once",
        fired: Bool = false,
        sessionWh: Double = 0,
        sessionSec: Double = 0,
        avgPowerW: Double = 0,
        isCharging: Bool = false
    ) {
        self.wh = wh
        self.mode = mode
        self.fired = fired
        self.sessionWh = sessionWh
        self.sessionSec = sessionSec
        self.avgPowerW = avgPowerW
        self.isCharging = isCharging
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        wh = (try? c.decode(Double.self, forKey: .wh)) ?? 0
        mode = (try? c.decode(String.self, forKey: .mode)) ?? "once"
        fired = (try? c.decode(Bool.self, forKey: .fired)) ?? false
        sessionWh = (try? c.decode(Double.self, forKey: .sessionWh)) ?? 0
        sessionSec = (try? c.decode(Double.self, forKey: .sessionSec)) ?? 0
        avgPowerW = (try? c.decode(Double.self, forKey: .avgPowerW)) ?? 0
        isCharging = (try? c.decode(Bool.self, forKey: .isCharging)) ?? false
    }
}

public struct ChargeLimitsResponse: Codable, Sendable {
    public let ok: Bool
    public let limits: [String: PortChargeLimit]
}

public struct EnergyStats: Codable, Equatable, Sendable {
    public let period: String
    public let totalWh: Double
    public let sessionCount: Int
    public let avgPowerW: Double
    public let peakPowerW: Double
    public let totalDurationSec: Double

    enum CodingKeys: String, CodingKey {
        case period
        case totalWh = "total_wh"
        case sessionCount = "session_count"
        case avgPowerW = "avg_power_w"
        case peakPowerW = "peak_power_w"
        case totalDurationSec = "total_duration_sec"
    }

    public init(
        period: String = "today",
        totalWh: Double = 0,
        sessionCount: Int = 0,
        avgPowerW: Double = 0,
        peakPowerW: Double = 0,
        totalDurationSec: Double = 0
    ) {
        self.period = period
        self.totalWh = totalWh
        self.sessionCount = sessionCount
        self.avgPowerW = avgPowerW
        self.peakPowerW = peakPowerW
        self.totalDurationSec = totalDurationSec
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        period = (try? c.decode(String.self, forKey: .period)) ?? "today"
        totalWh = (try? c.decode(Double.self, forKey: .totalWh)) ?? 0
        sessionCount = (try? c.decode(Int.self, forKey: .sessionCount)) ?? 0
        avgPowerW = (try? c.decode(Double.self, forKey: .avgPowerW)) ?? 0
        peakPowerW = (try? c.decode(Double.self, forKey: .peakPowerW)) ?? 0
        totalDurationSec = (try? c.decode(Double.self, forKey: .totalDurationSec)) ?? 0
    }
}

public struct ChartSeries: Codable, Sendable {
    public let label: String
    public let data: [Double?]
}

public struct ChartDatasets: Codable, Sendable {
    public let power: [ChartSeries]?

    public init(power: [ChartSeries]? = nil) {
        self.power = power
    }
}

public struct ChartResponse: Codable, Sendable {
    public let ok: Bool
    public let labels: [String]
    public let datasets: ChartDatasets

    enum CodingKeys: String, CodingKey {
        case ok, labels, datasets
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ok = (try? c.decode(Bool.self, forKey: .ok)) ?? true
        labels = (try? c.decode([String].self, forKey: .labels)) ?? []
        datasets = (try? c.decode(ChartDatasets.self, forKey: .datasets)) ?? ChartDatasets()
    }
}

private struct FlexibleInt: Decodable {
    let intValue: Int?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let v = try? container.decode(Int.self) {
            intValue = v
        } else if let v = try? container.decode(Double.self) {
            intValue = Int(v)
        } else if let v = try? container.decode(Bool.self) {
            intValue = v ? 1 : 0
        } else if let v = try? container.decode(String.self), let parsed = Int(v) {
            intValue = parsed
        } else {
            intValue = nil
        }
    }
}

public struct PowerPoint: Identifiable, Equatable, Sendable {
    public let id: Int
    public let label: String
    public let power: Double
}

public struct ActionAck: Codable, Sendable {
    public let ok: Bool?
    public let error: String?
}
