import AppIntents
import SwiftUI
import WidgetKit

struct CuktechWidgetEntry: TimelineEntry {
    let date: Date
    let status: ChargerStatus
    let todayWh: Double
    let isOnline: Bool
    let serverURL: String
    let apiKey: String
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
            serverURL: AppConfig.defaultServerURL,
            apiKey: ""
        )
    }

    func snapshot(for configuration: CuktechWidgetConfigIntent, in context: Context) async -> CuktechWidgetEntry {
        if context.isPreview {
            return placeholder(in: context)
        }
        return await loadEntry(serverURL: configuration.serverURL, apiKey: configuration.apiKey)
    }

    func timeline(for configuration: CuktechWidgetConfigIntent, in context: Context) async -> Timeline<CuktechWidgetEntry> {
        let entry = await loadEntry(serverURL: configuration.serverURL, apiKey: configuration.apiKey)
        let nextRefresh = Date().addingTimeInterval(300)
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    private func loadEntry(serverURL: String, apiKey: String) async -> CuktechWidgetEntry {
        let parsed = AppConfig.resolveEffectiveEndpoint(overrideURL: serverURL, overrideKey: apiKey)
        let api = CuktechAPI(baseURL: parsed.baseURL, apiKey: parsed.apiKey, timeout: 6)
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
                serverURL: parsed.baseURL,
                apiKey: parsed.apiKey
            )
        } catch {
            return CuktechWidgetEntry(
                date: Date(),
                status: ChargerStatus(),
                todayWh: 0,
                isOnline: false,
                serverURL: parsed.baseURL,
                apiKey: parsed.apiKey
            )
        }
    }
}

struct CuktechWidgetView: View {
    let entry: CuktechWidgetEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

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

    // MARK: - Pure MD3 Small Widget (Pixel Battery Style)

    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(MD3.primaryContainer(scheme))
                            .frame(width: 24, height: 24)
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(MD3.onPrimaryContainer(scheme))
                    }
                    Text("10 Ultra")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MD3.onSurface(scheme))
                }
                Spacer()
                Button(intent: RefreshWidgetIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(MD3.onSecondaryContainer(scheme))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(MD3.secondaryContainer(scheme)))
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(entry.isOnline ? formatPower(entry.status.totalPower) : "--")
                    .font(.system(size: 36, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(MD3.onSurface(scheme))
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                Text("W")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
            }

            if let primaryActive = entry.status.activePorts.first {
                let t = entry.status.telemetry(for: primaryActive)
                HStack(spacing: 4) {
                    Text("\(primaryActive.shortName) · \(t.displayProtocol)")
                        .font(.system(size: 11, weight: .medium))
                    if entry.status.activePorts.count > 1 {
                        Text("+\(entry.status.activePorts.count - 1)")
                            .font(.system(size: 10, weight: .semibold))
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(MD3.primaryContainer(scheme))
                )
                .foregroundStyle(MD3.onPrimaryContainer(scheme))
            } else {
                Text(entry.isOnline ? (entry.status.connected ? "待机空载" : "蓝牙未连") : "未连接")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
            }

            HStack {
                Text(String(format: "今日 %.1f Wh", entry.todayWh))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
                Spacer()
                Circle()
                    .fill(statusDotColor)
                    .frame(width: 6, height: 6)
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            MD3.surfaceContainer(scheme)
        }
    }

    // MARK: - Pure MD3 Medium Widget (Pixel Battery 2x2 Tonal Tiles)

    private var mediumWidget: some View {
        HStack(spacing: 10) {
            // Left: MD3 Primary Container Summary Card
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("10 Ultra")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MD3.onPrimaryContainer(scheme))
                    Spacer()
                    Button(intent: RefreshWidgetIntent()) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(MD3.onPrimary(scheme))
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(MD3.primary(scheme)))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(entry.isOnline ? formatPower(entry.status.totalPower) : "--")
                        .font(.system(size: 32, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(MD3.onPrimaryContainer(scheme))
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                    Text("W")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.78))
                }

                Text(entry.isOnline ? (entry.status.connected ? String(format: "今日 %.1f Wh", entry.todayWh) : "蓝牙未连") : "离线")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.85))
                    .lineLimit(1)

                Text(entry.date, style: .time)
                    .font(.system(size: 9))
                    .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.65))
            }
            .padding(12)
            .frame(width: 112)
            .frame(maxHeight: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(MD3.primaryContainer(scheme))
            )

            // Right: 2x2 Interactive MD3 Port Pills
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    md3PortPill(.c1)
                    md3PortPill(.c2)
                }
                HStack(spacing: 8) {
                    md3PortPill(.c3)
                    md3PortPill(.a)
                }
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            MD3.surface(scheme)
        }
    }

    private func md3PortPill(_ port: PortID) -> some View {
        let t = entry.status.telemetry(for: port)
        let countdown = entry.status.countdownMinutes(for: port)

        let bg: Color = {
            if !t.enabled { return MD3.surfaceContainerLow(scheme) }
            return t.active ? MD3.secondaryContainer(scheme) : MD3.surfaceContainerHigh(scheme)
        }()
        let fg: Color = t.active ? MD3.onSecondaryContainer(scheme) : MD3.onSurface(scheme)
        let sub: Color = t.active ? MD3.onSecondaryContainer(scheme).opacity(0.78) : MD3.onSurfaceVariant(scheme)

        return Button(intent: TogglePortIntent(port: port, turnOn: !t.enabled, serverURL: entry.serverURL, apiKey: entry.apiKey)) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(port.shortName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(fg)
                    Spacer()
                    Circle()
                        .fill(t.enabled ? (t.active ? MD3.primary(scheme) : MD3.tertiary(scheme)) : MD3.outlineVariant(scheme))
                        .frame(width: 6, height: 6)
                }
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(formatPower(t.power))
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(fg)
                    Text("W")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(sub)
                }
                HStack(spacing: 4) {
                    Text(t.displayProtocol)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(sub)
                        .lineLimit(1)
                    if countdown > 0 {
                        Text("\(countdown)m")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(MD3.tertiary(scheme))
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(bg)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Lock Screen Widgets

    private var lockRectangularWidget: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 11, weight: .semibold))
                Text("酷态科 10 Ultra")
                    .font(.system(size: 12, weight: .semibold))
            }
            Text(entry.isOnline ? "\(formatPower(entry.status.totalPower)) W · \(entry.status.activePorts.count)口供电" : "未连接")
                .font(.system(size: 14, weight: .semibold))
                .monospacedDigit()
            if let first = entry.status.activePorts.first {
                let t = entry.status.telemetry(for: first)
                Text("\(first.shortName) \(formatPower(t.power))W \(t.displayProtocol) · 今日 \(String(format: "%.1f", entry.todayWh))Wh")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Text("今日累计 \(String(format: "%.1f", entry.todayWh)) Wh")
                    .font(.system(size: 10))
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
                .font(.system(size: 16, weight: .semibold))
                .monospacedDigit()
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var statusDotColor: Color {
        if !entry.isOnline { return MD3.error(scheme) }
        return entry.status.connected ? MD3.tertiary(scheme) : .orange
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
        .configurationDisplayName("酷态科电控")
        .description("Google Material 3 风格查看实时总功率、四口状态并一键开关。")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryCircular,
        ])
        .contentMarginsDisabled()
    }
}
