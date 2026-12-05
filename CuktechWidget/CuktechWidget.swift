import AppIntents
import SwiftUI
import WidgetKit

struct CuktechWidgetEntry: TimelineEntry {
    let date: Date
    let status: ChargerStatus
    let todayWh: Double
    let isOnline: Bool
    let serverURL: String
}

struct CuktechWidgetProvider: AppIntentTimelineProvider {
    typealias Entry = CuktechWidgetEntry
    typealias Intent = CuktechWidgetConfigIntent

    func placeholder(in context: Context) -> CuktechWidgetEntry {
        CuktechWidgetEntry(
            date: Date(),
            status: .placeholder,
            todayWh: 27.4,
            isOnline: true,
            serverURL: AppConfig.defaultServerURL
        )
    }

    func snapshot(for configuration: CuktechWidgetConfigIntent, in context: Context) async -> CuktechWidgetEntry {
        if context.isPreview {
            return placeholder(in: context)
        }
        return await loadEntry(serverURL: configuration.serverURL)
    }

    func timeline(for configuration: CuktechWidgetConfigIntent, in context: Context) async -> Timeline<CuktechWidgetEntry> {
        let entry = await loadEntry(serverURL: configuration.serverURL)
        let nextRefresh = Date().addingTimeInterval(300) // Refresh every 5 min
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    private func loadEntry(serverURL: String) async -> CuktechWidgetEntry {
        let normalized = AppConfig.normalizedURL(serverURL)
        let api = CuktechAPI(baseURL: normalized, timeout: 5)
        do {
            async let statusReq = api.fetchStatus()
            async let statsReq = try? api.fetchEnergyStats(period: "today")
            let status = try await statusReq
            let stats = await statsReq
            return CuktechWidgetEntry(
                date: Date(),
                status: status,
                todayWh: stats?.totalWh ?? 0,
                isOnline: true,
                serverURL: normalized
            )
        } catch {
            return CuktechWidgetEntry(
                date: Date(),
                status: ChargerStatus(),
                todayWh: 0,
                isOnline: false,
                serverURL: normalized
            )
        }
    }
}

struct CuktechWidgetView: View {
    let entry: CuktechWidgetEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    private var intensity: Double {
        guard entry.isOnline && entry.status.connected else { return 0.14 }
        return min(1.0, max(0.22, entry.status.totalPower / 100.0))
    }

    var body: some View {
        switch family {
        case .systemSmall:
            smallWidget
        case .systemMedium:
            mediumWidget
        case .accessoryRectangular:
            lockRectangularWidget
        case .accessoryCircular:
            lockCircularWidget
        default:
            mediumWidget
        }
    }

    // MARK: - Small Home Screen Widget

    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 6, height: 6)
                    Text("10 Ultra")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                }
                Spacer()
                Button(intent: RefreshWidgetIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(MD3.geminiBlue)
                        .frame(width: 24, height: 24)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(entry.isOnline ? formatPower(entry.status.totalPower) : "--")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                Text("W")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
            }

            if let primaryActive = entry.status.activePorts.first {
                let t = entry.status.telemetry(for: primaryActive)
                HStack(spacing: 4) {
                    Text(primaryActive.shortName)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(primaryActive.accentColor)
                    Text("·")
                        .foregroundStyle(MD3.secondaryText(scheme))
                    Text(t.displayProtocol)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                    if entry.status.activePorts.count > 1 {
                        Text("+\(entry.status.activePorts.count - 1)")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(MD3.secondaryText(scheme))
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())
            } else {
                Text(entry.isOnline ? (entry.status.connected ? "待机空载" : "蓝牙未连") : "离线")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
            }

            HStack {
                Text(String(format: "今日 %.1f Wh", entry.todayWh))
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
                Spacer()
                Text(entry.date, style: .time)
                    .font(.system(size: 9, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            ZStack {
                MD3.surfaceContainer(scheme)
                AuroraGlowCanvas(intensity: intensity, animate: false)
                WidgetAuroraBorder(intensity: intensity, lineWidth: 1.5)
            }
        }
    }

    // MARK: - Medium Home Screen Widget (with Interactive Port Toggles)

    private var mediumWidget: some View {
        HStack(spacing: 12) {
            // Left: Total Power + Today Wh + Refresh
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 7, height: 7)
                    Text("CUKTECH")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                    Spacer()
                    Button(intent: RefreshWidgetIntent()) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(MD3.geminiBlue)
                            .frame(width: 22, height: 22)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(entry.isOnline ? formatPower(entry.status.totalPower) : "--")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                    Text("W")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                }

                Text(entry.isOnline ? (entry.status.connected ? "今日 \(String(format: "%.1f", entry.todayWh)) Wh" : "蓝牙未连接") : "服务端离线")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
                    .lineLimit(1)

                Text(entry.date, style: .time)
                    .font(.system(size: 9, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme).opacity(0.8))
            }
            .frame(width: 112)

            // Right: 2x2 Port Tiles with Interactive Toggle
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    widgetPortTile(.c1)
                    widgetPortTile(.c2)
                }
                HStack(spacing: 8) {
                    widgetPortTile(.c3)
                    widgetPortTile(.a)
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            ZStack {
                MD3.surfaceContainer(scheme)
                AuroraGlowCanvas(intensity: intensity, animate: false)
                WidgetAuroraBorder(intensity: intensity, lineWidth: 1.5)
            }
        }
    }

    private func widgetPortTile(_ port: PortID) -> some View {
        let t = entry.status.telemetry(for: port)
        let countdown = entry.status.countdownMinutes(for: port)
        return Button(intent: TogglePortIntent(port: port, turnOn: !t.enabled, serverURL: entry.serverURL)) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(port.shortName)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(t.active ? port.accentColor : MD3.secondaryText(scheme))
                    Spacer()
                    Circle()
                        .fill(t.enabled ? (t.active ? port.accentColor : MD3.mintLive.opacity(0.65)) : Color.gray.opacity(0.4))
                        .frame(width: 6, height: 6)
                }
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(formatPower(t.power))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(t.active ? .primary : MD3.secondaryText(scheme))
                    Text("W")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                }
                HStack(spacing: 4) {
                    Text(t.displayProtocol)
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundStyle(t.active ? port.accentColor : MD3.secondaryText(scheme))
                        .lineLimit(1)
                    if countdown > 0 {
                        Text("⏱\(countdown)m")
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .foregroundStyle(MD3.auroraViolet)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(t.active ? port.accentColor.opacity(0.55) : MD3.hairline(scheme), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Lock Screen Widgets

    private var lockRectangularWidget: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("酷态科 10 Ultra")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            Text(entry.isOnline ? "\(formatPower(entry.status.totalPower)) W · \(entry.status.activePorts.count)口充电" : "服务端离线")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .monospacedDigit()
            if let first = entry.status.activePorts.first {
                let t = entry.status.telemetry(for: first)
                Text("\(first.shortName) \(formatPower(t.power))W \(t.displayProtocol) · 今日 \(String(format: "%.1f", entry.todayWh))Wh")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Text("今日累计 \(String(format: "%.1f", entry.todayWh)) Wh")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var lockCircularWidget: some View {
        Gauge(value: min(max(entry.status.totalPower, 0), 120), in: 0...120) {
            Image(systemName: "bolt.fill")
        } currentValueLabel: {
            Text(entry.isOnline ? "\(Int(entry.status.totalPower.rounded()))" : "--")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var dotColor: Color {
        if !entry.isOnline { return .red }
        return entry.status.connected ? MD3.mintLive : .orange
    }
}

struct CuktechPowerWidget: Widget {
    let kind: String = "CuktechPowerWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: CuktechWidgetConfigIntent.self,
            provider: CuktechWidgetProvider()
        ) { entry in
            CuktechWidgetView(entry: entry)
        }
        .configurationDisplayName("酷态科实时功率")
        .description("以 Google 流光风格查看总功率、四口状态并一键开关充电口。")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryCircular,
        ])
        .contentMarginsDisabled()
    }
}
