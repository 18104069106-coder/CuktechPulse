import Foundation
import Observation
import SwiftUI
import UIKit
import WidgetKit

@MainActor
@Observable
final class ChargerViewModel {
    var serverURL: String = AppConfig.savedServerURL
    var apiKey: String = AppConfig.savedAPIKey
    var status: ChargerStatus = ChargerStatus()
    var chargeLimits: [String: PortChargeLimit] = [:]
    var energyStats: EnergyStats = EnergyStats()
    var chartPoints: [PowerPoint] = []
    var chartMinutes: Int = 60

    var isOnline: Bool = false
    var isRefreshing: Bool = false
    var lastUpdated: Date?
    var errorMessage: String?
    var toastMessage: String?
    var pendingPorts: Set<PortID> = []

    private var pollTask: Task<Void, Never>?
    private var slowCounter: Int = 0

    init() {
        startPolling()
    }

    var api: CuktechAPI {
        CuktechAPI(baseURL: serverURL, apiKey: apiKey, timeout: 7)
    }

    var isPublicTunnel: Bool {
        serverURL.lowercased().hasPrefix("https://")
    }

    func updateConnection(url rawURL: String, key rawKey: String) {
        let parsed = AppConfig.parseEndpoint(rawURL, fallbackKey: rawKey)
        serverURL = parsed.baseURL
        apiKey = parsed.apiKey
        AppConfig.savedServerURL = parsed.baseURL
        AppConfig.savedAPIKey = parsed.apiKey
        Task {
            await refreshAll()
        }
    }

    /// Supports `cuktechpulse://setup?url=https://...&key=...` for 1-tap configuration
    func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "cuktechpulse" else { return }
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        let items = comps.queryItems ?? []
        let targetURL = items.first(where: { $0.name == "url" })?.value ?? ""
        let targetKey = items.first(where: { $0.name == "key" || $0.name == "token" })?.value ?? ""
        guard !targetURL.isEmpty else { return }
        updateConnection(url: targetURL, key: targetKey)
        WidgetCenter.shared.reloadAllTimelines()
        showToast("已导入连接配置")
    }

    func startPolling() {
        stopPolling()
        pollTask = Task { [weak self] in
            guard let self else { return }
            await self.refreshAll()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                if Task.isCancelled { break }
                await self.refreshFast()
                self.slowCounter += 1
                if self.slowCounter >= 6 {
                    self.slowCounter = 0
                    await self.refreshSlow()
                }
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    func refreshAll() async {
        isRefreshing = true
        defer { isRefreshing = false }
        await refreshFast()
        await refreshSlow()
    }

    func refreshFast() async {
        do {
            let s = try await api.fetchStatus()
            status = s
            isOnline = true
            lastUpdated = Date()
            errorMessage = nil
        } catch {
            isOnline = false
            errorMessage = error.localizedDescription
        }
    }

    func refreshSlow() async {
        guard isOnline else { return }
        async let limitsTask = try? api.fetchChargeLimits()
        async let statsTask = try? api.fetchEnergyStats(period: "today")
        async let chartTask = try? api.fetchTotalPowerChart(minutes: chartMinutes)

        if let limits = await limitsTask {
            chargeLimits = limits
        }
        if let stats = await statsTask {
            energyStats = stats
        }
        if let points = await chartTask {
            chartPoints = points
        }
    }

    func setChartMinutes(_ minutes: Int) {
        chartMinutes = minutes
        Task {
            if let points = try? await api.fetchTotalPowerChart(minutes: minutes) {
                chartPoints = points
            }
        }
    }

    func togglePort(_ port: PortID, to on: Bool) async {
        pendingPorts.insert(port)
        defer { pendingPorts.remove(port) }
        impactHaptic(.medium)
        do {
            try await api.setPort(port, on: on)
            showToast("\(port.displayName) 已\(on ? "开启" : "关闭")")
            try? await Task.sleep(for: .milliseconds(350))
            await refreshFast()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            showToast("操作失败：\(error.localizedDescription)")
        }
    }

    func setCountdown(port: PortID, minutes: Int) async {
        impactHaptic(.light)
        do {
            try await api.setCountdown(port: port, minutes: minutes)
            showToast(minutes > 0 ? "\(port.displayName) 已设 \(formatDurationMinutes(minutes)) 后断电" : "\(port.displayName) 倒计时已关闭")
            try? await Task.sleep(for: .milliseconds(350))
            await refreshFast()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            showToast("设置倒计时失败：\(error.localizedDescription)")
        }
    }

    func setChargeLimit(port: PortID, wh: Double, mode: String) async {
        impactHaptic(.light)
        do {
            try await api.setChargeLimit(port: port, wh: wh, mode: mode)
            if wh > 0 {
                showToast("\(port.displayName) 限额已设为 \(String(format: "%.0f", wh)) Wh")
            } else {
                showToast("\(port.displayName) 电量限额已关闭")
            }
            await refreshSlow()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            showToast("设置限额失败：\(error.localizedDescription)")
        }
    }

    func setProtocol(port: PortID, proto: String, on: Bool) async {
        impactHaptic(.light)
        do {
            try await api.setProtocol(port: port, proto: proto, on: on)
            showToast("\(port.shortName) \(proto.uppercased()) 已\(on ? "开启" : "关闭")")
            try? await Task.sleep(for: .milliseconds(350))
            await refreshFast()
        } catch {
            showToast("协议切换失败：\(error.localizedDescription)")
        }
    }

    func setSceneMode(_ mode: SceneMode) async {
        impactHaptic(.medium)
        do {
            try await api.setSceneMode(mode)
            showToast("已切换至 \(mode.title)")
            try? await Task.sleep(for: .milliseconds(350))
            await refreshFast()
        } catch {
            showToast("切换场景失败：\(error.localizedDescription)")
        }
    }

    func setPIID(_ piid: Int, value: Int, label: String) async {
        impactHaptic(.light)
        do {
            try await api.setPIID(piid, value: value)
            showToast("\(label)已更新")
            try? await Task.sleep(for: .milliseconds(350))
            await refreshFast()
        } catch {
            showToast("设置失败：\(error.localizedDescription)")
        }
    }

    func setBLEEnabled(_ enabled: Bool) async {
        impactHaptic(.medium)
        do {
            try await api.setBLEEnabled(enabled)
            showToast(enabled ? "正在连接蓝牙..." : "已断开蓝牙连接")
            try? await Task.sleep(for: .milliseconds(500))
            await refreshFast()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            showToast("蓝牙操作失败：\(error.localizedDescription)")
        }
    }

    func limit(for port: PortID) -> PortChargeLimit {
        chargeLimits[port.rawValue] ?? PortChargeLimit()
    }

    func showToast(_ msg: String) {
        withAnimation(.snappy(duration: 0.25)) {
            toastMessage = msg
        }
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            if toastMessage == msg {
                withAnimation(.easeOut(duration: 0.2)) {
                    toastMessage = nil
                }
            }
        }
    }

    private func impactHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }
}
