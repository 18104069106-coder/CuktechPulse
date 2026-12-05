import Charts
import SwiftUI

struct DashboardView: View {
    @Bindable var vm: ChargerViewModel
    @Environment(\.colorScheme) private var scheme
    @State private var selectedPort: PortID?
    @State private var showSettings = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                MD3.surface(scheme).ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 16) {
                        topAppBar
                        heroSummaryCard
                        portsGridSection
                        powerChartCard
                        sceneModeCard
                        deviceSettingsCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
                .refreshable {
                    await vm.refreshAll()
                }

                // Pure Google Material 3 Snackbar
                if let toast = vm.toastMessage {
                    HStack(spacing: 10) {
                        Text(toast)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(MD3.inverseOnSurface(scheme))
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(MD3.inverseSurface(scheme))
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $selectedPort) { port in
                PortDetailSheet(vm: vm, port: port)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet(vm: vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - MD3 Top App Bar

    private var topAppBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("酷态科 10 Ultra")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(MD3.onSurface(scheme))
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusIndicatorColor)
                        .frame(width: 8, height: 8)
                    Text(statusSubtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(MD3.onSurfaceVariant(scheme))
                }
            }
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
                    .frame(width: 44, height: 44)
                    .background(
                        Circle().fill(MD3.surfaceContainerHigh(scheme))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 4)
    }

    private var statusIndicatorColor: Color {
        if !vm.isOnline { return MD3.error(scheme) }
        return vm.status.connected ? MD3.tertiary(scheme) : .orange
    }

    private var statusSubtitle: String {
        if !vm.isOnline {
            return vm.errorMessage ?? "未连接服务端 · 点右上角配置"
        }
        let netMode = vm.isPublicTunnel ? "Cloudflare 公网" : "局域网直连"
        if !vm.status.connected {
            return "\(netMode) · 蓝牙未连接"
        }
        return "\(netMode) · 固件 \(vm.status.firmwareVersion)"
    }

    // MARK: - MD3 Primary Tonal Hero Card

    private var heroSummaryCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text("实时总输出")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundStyle(MD3.onPrimaryContainer(scheme))

                Spacer()

                Text(vm.status.sceneMode.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(MD3.onPrimary(scheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(MD3.primary(scheme)))
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(formatPower(vm.status.totalPower))
                    .font(.system(size: 56, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(MD3.onPrimaryContainer(scheme))
                    .contentTransition(.numericText(value: vm.status.totalPower))
                    .animation(.snappy(duration: 0.3), value: vm.status.totalPower)
                Text("W")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.75))

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(vm.status.activePorts.count) / 4 口供电中")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MD3.onPrimaryContainer(scheme))
                    Text("今日峰值 \(String(format: "%.1f", vm.energyStats.peakPowerW)) W")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.75))
                }
            }

            // MD3 Segmented Linear Progress Track
            segmentedPowerTrack

            // 3 Tonal Metric Blocks
            HStack(spacing: 8) {
                metricBlock(label: "今日输出", value: String(format: "%.1f Wh", vm.energyStats.totalWh))
                metricBlock(label: "平均功率", value: String(format: "%.1f W", vm.energyStats.avgPowerW))
                metricBlock(label: "充电次数", value: "\(vm.energyStats.sessionCount) 次")
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(MD3.primaryContainer(scheme))
        )
    }

    private var segmentedPowerTrack: some View {
        GeometryReader { geo in
            let activeItems: [(port: PortID, power: Double)] = PortID.allCases.compactMap { port in
                let p = vm.status.telemetry(for: port).power
                return p > 0.1 ? (port, p) : nil
            }
            let total = max(activeItems.reduce(0.0) { $0 + $1.power }, 0.1)
            let gapTotal = CGFloat(max(0, activeItems.count - 1)) * 4
            let usableWidth = max(0, geo.size.width - gapTotal)

            HStack(spacing: 4) {
                if activeItems.isEmpty {
                    Capsule(style: .continuous)
                        .fill(MD3.onPrimaryContainer(scheme).opacity(0.14))
                } else {
                    ForEach(activeItems, id: \.port) { item in
                        Capsule(style: .continuous)
                            .fill(MD3.portSegmentColor(item.port, scheme))
                            .frame(width: max(10, usableWidth * CGFloat(item.power / total)))
                    }
                }
            }
        }
        .frame(height: 10)
        .animation(.snappy(duration: 0.3), value: vm.status.totalPower)
    }

    private func metricBlock(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(MD3.onSurfaceVariant(scheme))
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(MD3.onSurface(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(MD3.surface(scheme))
        )
    }

    // MARK: - Google Home Style 2x2 Port Tiles

    private var portsGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("端口控制")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(MD3.onSurface(scheme))
                Spacer()
                Text("点按卡片设定时与电量上限")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
            }
            .padding(.horizontal, 4)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(PortID.allCases) { port in
                    portTile(for: port)
                }
            }
        }
    }

    private func portTile(for port: PortID) -> some View {
        let t = vm.status.telemetry(for: port)
        let countdown = vm.status.countdownMinutes(for: port)
        let limit = vm.limit(for: port)
        let isBusy = vm.pendingPorts.contains(port)

        let tileBg: Color = {
            if !t.enabled { return MD3.surfaceContainerLow(scheme) }
            if t.active { return MD3.secondaryContainer(scheme) }
            return MD3.surfaceContainer(scheme)
        }()

        let titleFg: Color = t.active ? MD3.onSecondaryContainer(scheme) : MD3.onSurface(scheme)
        let subFg: Color = t.active ? MD3.onSecondaryContainer(scheme).opacity(0.78) : MD3.onSurfaceVariant(scheme)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    selectedPort = port
                } label: {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(t.active ? MD3.primary(scheme) : MD3.surfaceContainerHighest(scheme))
                                .frame(width: 34, height: 34)
                            Image(systemName: port.symbolName)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(t.active ? MD3.onPrimary(scheme) : MD3.onSurfaceVariant(scheme))
                        }
                        Text(port.displayName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(titleFg)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                Toggle("", isOn: Binding(
                    get: { t.enabled },
                    set: { newVal in
                        Task { await vm.togglePort(port, to: newVal) }
                    }
                ))
                .labelsHidden()
                .tint(MD3.primary(scheme))
                .scaleEffect(0.84)
                .disabled(isBusy || !vm.isOnline || !vm.status.connected)
            }

            Button {
                selectedPort = port
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(formatPower(t.power))
                            .font(.system(size: 30, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(titleFg)
                            .contentTransition(.numericText(value: t.power))
                        Text("W")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(subFg)
                    }

                    Text(String(format: "%.1f V · %.2f A", t.voltage, t.current))
                        .font(.system(size: 12, weight: .regular))
                        .monospacedDigit()
                        .foregroundStyle(subFg)

                    HStack(spacing: 6) {
                        MD3Badge(t.displayProtocol, tone: t.active ? .primary : .neutral)

                        if countdown > 0 {
                            MD3Badge("\(countdown)m", icon: "timer", tone: .tertiary)
                        } else if limit.wh > 0 {
                            MD3Badge(String(format: "%.0fWh", limit.wh), icon: "bolt.shield.fill", tone: .tertiary)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(tileBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(!t.enabled ? MD3.outlineVariant(scheme) : .clear, lineWidth: 1)
        )
    }

    // MARK: - MD3 Power Curve Card with Segmented Button

    private var powerChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("总功率趋势")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(MD3.onSurface(scheme))
                Spacer()
                md3TimeSegmentedControl
            }

            if vm.chartPoints.isEmpty {
                Text("暂无功率历史记录")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
                    .frame(maxWidth: .infinity, minHeight: 110)
            } else {
                Chart(vm.chartPoints) { point in
                    AreaMark(
                        x: .value("时间", point.id),
                        y: .value("功率", point.power)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                MD3.primary(scheme).opacity(0.24),
                                MD3.primary(scheme).opacity(0.02),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("时间", point.id),
                        y: .value("功率", point.power)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round))
                    .foregroundStyle(MD3.primary(scheme))
                }
                .chartXAxis(.hidden)
                .chartYScale(domain: .automatic(includesZero: true))
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.7))
                            .foregroundStyle(MD3.outlineVariant(scheme).opacity(0.5))
                        AxisValueLabel {
                            if let w = value.as(Double.self) {
                                Text("\(Int(w))W")
                                    .font(.system(size: 10))
                                    .foregroundStyle(MD3.onSurfaceVariant(scheme))
                            }
                        }
                    }
                }
                .frame(height: 132)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(MD3.surfaceContainer(scheme))
        )
    }

    private var md3TimeSegmentedControl: some View {
        let options = [30, 60, 120]
        return HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.element) { index, m in
                let selected = vm.chartMinutes == m
                Button {
                    vm.setChartMinutes(m)
                } label: {
                    HStack(spacing: 4) {
                        if selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                        }
                        Text(m < 60 ? "\(m)分" : "\(m / 60)时")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(selected ? MD3.secondaryContainer(scheme) : .clear)
                    .foregroundStyle(selected ? MD3.onSecondaryContainer(scheme) : MD3.onSurfaceVariant(scheme))
                }
                .buttonStyle(.plain)

                if index < options.count - 1 {
                    Rectangle()
                        .fill(MD3.outlineVariant(scheme))
                        .frame(width: 1, height: 28)
                }
            }
        }
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(MD3.outlineVariant(scheme), lineWidth: 1))
    }

    // MARK: - MD3 Scene Mode Tonal Selector

    private var sceneModeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("充电策略模式")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(MD3.onSurface(scheme))

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(SceneMode.allCases) { mode in
                    let isSelected = vm.status.sceneMode == mode
                    Button {
                        Task { await vm.setSceneMode(mode) }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isSelected ? "checkmark" : mode.symbolName)
                                .font(.system(size: 13, weight: .semibold))
                            Text(mode.title)
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isSelected ? MD3.secondaryContainer(scheme) : MD3.surfaceContainerHigh(scheme))
                        )
                        .foregroundStyle(isSelected ? MD3.onSecondaryContainer(scheme) : MD3.onSurface(scheme))
                    }
                    .buttonStyle(.plain)
                    .disabled(!vm.isOnline || !vm.status.connected)
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(MD3.surfaceContainer(scheme))
        )
    }

    // MARK: - MD3 Device Settings List Card

    private var deviceSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("充电器设置")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(MD3.onSurface(scheme))

            HStack {
                Text("屏幕常亮与息屏")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(MD3.onSurface(scheme))
                Spacer()
                Menu {
                    ForEach(ScreenSaveTime.allCases) { item in
                        Button(item.title) {
                            Task { await vm.setPIID(6, value: item.rawValue, label: "息屏时间") }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(vm.status.screenSaveTime.title)
                            .font(.system(size: 13, weight: .medium))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(MD3.secondaryContainer(scheme)))
                    .foregroundStyle(MD3.onSecondaryContainer(scheme))
                }
            }

            Divider().overlay(MD3.outlineVariant(scheme))

            md3SwitchRow("空载自动息屏", isOn: vm.status.idleScreenOff) { val in
                Task { await vm.setPIID(19, value: val ? 1 : 0, label: "空载自动息屏") }
            }
            md3SwitchRow("屏幕方向锁定", isOn: vm.status.screenRotationLock) { val in
                Task { await vm.setPIID(20, value: val ? 1 : 0, label: "屏幕方向锁定") }
            }
            md3SwitchRow("USB-A 小电流模式", isOn: vm.status.usbASmallCurrent) { val in
                Task { await vm.setPIID(15, value: val ? 1 : 0, label: "USB-A 小电流") }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(MD3.surfaceContainer(scheme))
        )
    }

    private func md3SwitchRow(_ title: String, isOn: Bool, onChange: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: onChange)) {
            Text(title)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(MD3.onSurface(scheme))
        }
        .tint(MD3.primary(scheme))
        .disabled(!vm.isOnline || !vm.status.connected)
    }
}
