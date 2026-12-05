import Charts
import SwiftUI

struct DashboardView: View {
    @Bindable var vm: ChargerViewModel
    @Environment(\.colorScheme) private var scheme
    @State private var selectedPort: PortID?
    @State private var showSettings = false

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
    ]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                MD3.canvas(scheme).ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 18) {
                        headerBar
                        heroPowerCard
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

                if let toast = vm.toastMessage {
                    Text(toast)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.black.opacity(0.84))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(
                                            LinearGradient(
                                                colors: [MD3.geminiBlue, MD3.auroraViolet, MD3.cyanSpark],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            ),
                                            lineWidth: 1
                                        )
                                )
                        )
                        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
                        .padding(.bottom, 20)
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
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Top Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("CUKTECH 10 Ultra")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 7, height: 7)
                    Text(statusSubtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                }
            }
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 42, height: 42)
                    .background(
                        Circle()
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(Circle().strokeBorder(MD3.hairline(scheme), lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
    }

    private var statusDotColor: Color {
        if !vm.isOnline { return .red }
        return vm.status.connected ? MD3.mintLive : .orange
    }

    private var statusSubtitle: String {
        if !vm.isOnline { return "无法连接服务端 · 点右上角检查地址" }
        if !vm.status.connected { return "服务在线 · 蓝牙未连接" }
        return "蓝牙已连 · 固件 \(vm.status.firmwareVersion)"
    }

    // MARK: - Hero Aurora Power Card

    private var heroPowerCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(MD3.geminiBlue)
                    Text("实时总输出")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule(style: .continuous))

                Spacer()

                Text(vm.status.sceneMode.title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule(style: .continuous))
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(formatPower(vm.status.totalPower))
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: vm.status.totalPower))
                    .animation(.snappy(duration: 0.35), value: vm.status.totalPower)
                Text("W")
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(vm.status.activePorts.count) / 4 活跃")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                    Text("峰值 \(String(format: "%.1f", vm.energyStats.peakPowerW)) W")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(MD3.secondaryText(scheme))
                }
            }

            // Proportions bar across 4 ports
            powerDistributionBar

            // Today's stats footer pills
            HStack(spacing: 10) {
                statChip(icon: "bolt.batteryblock.fill", label: "今日输出", value: String(format: "%.1f Wh", vm.energyStats.totalWh))
                statChip(icon: "gauge.with.dots.needle.67percent", label: "均功", value: String(format: "%.1f W", vm.energyStats.avgPowerW))
                statChip(icon: "repeat.circle.fill", label: "次数", value: "\(vm.energyStats.sessionCount) 次")
            }
        }
        .padding(22)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(MD3.surfaceContainer(scheme))
                AuroraGlowCanvas(intensity: vm.glowIntensity, animate: true)
                    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            }
        )
        .overlay(AuroraRingStroke(cornerRadius: 32, intensity: vm.glowIntensity, lineWidth: 1.8, animate: true))
        .shadow(
            color: MD3.geminiBlue.opacity(scheme == .dark ? 0.16 * vm.glowIntensity : 0.10),
            radius: 24,
            y: 10
        )
    }

    private var powerDistributionBar: some View {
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
                        .fill(MD3.surfaceContainerHigh(scheme).opacity(0.75))
                } else {
                    ForEach(activeItems, id: \.port) { item in
                        Capsule(style: .continuous)
                            .fill(item.port.accentColor)
                            .frame(width: max(8, usableWidth * CGFloat(item.power / total)))
                    }
                }
            }
        }
        .frame(height: 8)
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: vm.status.totalPower)
    }

    private func statChip(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(MD3.geminiBlue)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - 2x2 Port Cards Grid

    private var portsGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("端口监控与控制")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
                Text("点卡片设倒计时 / 限额")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
            }
            .padding(.horizontal, 4)

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(PortID.allCases) { port in
                    portCard(for: port)
                }
            }
        }
    }

    private func portCard(for port: PortID) -> some View {
        let t = vm.status.telemetry(for: port)
        let countdown = vm.status.countdownMinutes(for: port)
        let limit = vm.limit(for: port)
        let isBusy = vm.pendingPorts.contains(port)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    selectedPort = port
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: port.symbolName)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(t.active ? port.accentColor : MD3.secondaryText(scheme))
                        Text(port.displayName)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                Toggle("", isOn: Binding(
                    get: { t.enabled },
                    set: { newVal in
                        Task { await vm.togglePort(port, to: newVal) }
                    }
                ))
                .labelsHidden()
                .tint(port.accentColor)
                .scaleEffect(0.82)
                .disabled(isBusy || !vm.isOnline || !vm.status.connected)
            }

            Button {
                selectedPort = port
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(formatPower(t.power))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(t.active ? .primary : MD3.secondaryText(scheme))
                            .contentTransition(.numericText(value: t.power))
                        Text("W")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(MD3.secondaryText(scheme))
                    }

                    Text(String(format: "%.1f V · %.2f A", t.voltage, t.current))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(MD3.secondaryText(scheme))

                    HStack(spacing: 6) {
                        ProtocolPill(text: t.displayProtocol, active: t.active, accent: port.accentColor)

                        if countdown > 0 {
                            HStack(spacing: 3) {
                                Image(systemName: "timer")
                                    .font(.system(size: 9, weight: .bold))
                                Text("\(countdown)m")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(MD3.auroraViolet.opacity(0.22)))
                            .foregroundStyle(MD3.auroraViolet)
                        } else if limit.wh > 0 {
                            HStack(spacing: 2) {
                                Image(systemName: "battery.75percent")
                                    .font(.system(size: 9, weight: .bold))
                                Text(String(format: "%.0fWh", limit.wh))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(MD3.cyanSpark.opacity(0.2)))
                            .foregroundStyle(MD3.cyanSpark)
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
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(MD3.surfaceContainer(scheme))
                if t.active {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [port.accentColor.opacity(scheme == .dark ? 0.16 : 0.09), .clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    t.active ? port.accentColor.opacity(0.55) : MD3.hairline(scheme),
                    lineWidth: t.active ? 1.5 : 1
                )
        )
    }

    // MARK: - Live Power Curve Card

    private var powerChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("总功率曲线", systemImage: "waveform.path.ecg")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
                HStack(spacing: 6) {
                    ForEach([30, 60, 120], id: \.self) { m in
                        Button {
                            vm.setChartMinutes(m)
                        } label: {
                            Text(m < 60 ? "\(m)分" : "\(m / 60)时")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule().fill(vm.chartMinutes == m ? MD3.geminiBlue : MD3.surfaceContainerHigh(scheme))
                                )
                                .foregroundStyle(vm.chartMinutes == m ? .white : MD3.secondaryText(scheme))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if vm.chartPoints.isEmpty {
                Text("暂无功率历史采样")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(MD3.secondaryText(scheme))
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
                                MD3.geminiBlue.opacity(0.42),
                                MD3.auroraViolet.opacity(0.18),
                                .clear,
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
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [MD3.geminiBlue, MD3.auroraViolet, MD3.cyanSpark],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                }
                .chartXAxis(.hidden)
                .chartYScale(domain: .automatic(includesZero: true))
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                            .foregroundStyle(MD3.hairline(scheme))
                        AxisValueLabel {
                            if let w = value.as(Double.self) {
                                Text("\(Int(w))W")
                                    .font(.system(size: 10, design: .rounded))
                                    .foregroundStyle(MD3.secondaryText(scheme))
                            }
                        }
                    }
                }
                .frame(height: 130)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(MD3.surfaceContainer(scheme))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
        )
    }

    // MARK: - Scene Mode Selector

    private var sceneModeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("充电场景模式", systemImage: "wand.and.stars")
                .font(.system(size: 15, weight: .bold, design: .rounded))

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(SceneMode.allCases) { mode in
                    let isSelected = vm.status.sceneMode == mode
                    Button {
                        Task { await vm.setSceneMode(mode) }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: mode.symbolName)
                                .font(.system(size: 14, weight: .semibold))
                            Text(mode.title)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(isSelected ? MD3.geminiBlue.opacity(scheme == .dark ? 0.30 : 0.14) : MD3.surfaceContainerHigh(scheme))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(isSelected ? MD3.geminiBlue : .clear, lineWidth: 1.4)
                        )
                        .foregroundStyle(isSelected ? MD3.geminiBlue : .primary)
                    }
                    .buttonStyle(.plain)
                    .disabled(!vm.isOnline || !vm.status.connected)
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(MD3.surfaceContainer(scheme))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
        )
    }

    // MARK: - Device Quick Settings

    private var deviceSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("设备快捷设置", systemImage: "gearshape.2.fill")
                .font(.system(size: 15, weight: .bold, design: .rounded))

            HStack {
                Text("息屏时间")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                Spacer()
                Menu {
                    ForEach(ScreenSaveTime.allCases) { item in
                        Button(item.title) {
                            Task { await vm.setPIID(6, value: item.rawValue, label: "息屏时间") }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(vm.status.screenSaveTime.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(MD3.surfaceContainerHigh(scheme)))
                    .foregroundStyle(.primary)
                }
            }

            Divider().overlay(MD3.hairline(scheme))

            quickToggleRow("空闲息屏", isOn: vm.status.idleScreenOff) { val in
                Task { await vm.setPIID(19, value: val ? 1 : 0, label: "空闲息屏") }
            }
            quickToggleRow("屏幕方向锁", isOn: vm.status.screenRotationLock) { val in
                Task { await vm.setPIID(20, value: val ? 1 : 0, label: "屏幕方向锁") }
            }
            quickToggleRow("USB-A 小电流模式", isOn: vm.status.usbASmallCurrent) { val in
                Task { await vm.setPIID(15, value: val ? 1 : 0, label: "USB-A 小电流") }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(MD3.surfaceContainer(scheme))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
        )
    }

    private func quickToggleRow(_ title: String, isOn: Bool, onChange: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: onChange)) {
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
        }
        .tint(MD3.geminiBlue)
        .disabled(!vm.isOnline || !vm.status.connected)
    }
}
