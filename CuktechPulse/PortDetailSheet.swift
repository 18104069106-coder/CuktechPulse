import SwiftUI

struct PortDetailSheet: View {
    @Bindable var vm: ChargerViewModel
    let port: PortID
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @State private var countdownMinutes: Double = 0
    @State private var limitWh: Double = 0
    @State private var limitMode: String = "once"

    private let quickMinutes = [0, 15, 30, 60, 90, 120, 240]
    private let quickWh: [Double] = [0, 20, 30, 50, 80, 100]

    var body: some View {
        let t = vm.status.telemetry(for: port)
        let lim = vm.limit(for: port)

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // MD3 Tonal Header Card
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text(port.displayName)
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(MD3.onPrimaryContainer(scheme))
                                MD3Badge(t.displayProtocol, tone: .secondary)
                            }
                            Text(String(format: "%.1f V · %.2f A · 本次 %.2f Wh", t.voltage, t.current, lim.sessionWh))
                                .font(.system(size: 13, weight: .regular))
                                .monospacedDigit()
                                .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.8))
                        }
                        Spacer()
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(formatPower(t.power))
                                .font(.system(size: 36, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(MD3.onPrimaryContainer(scheme))
                            Text("W")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(MD3.onPrimaryContainer(scheme).opacity(0.75))
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MD3.primaryContainer(scheme))
                    )

                    // Countdown Timer Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("定时断电", systemImage: "timer")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(MD3.onSurface(scheme))
                            Spacer()
                            Text(formatDurationMinutes(Int(countdownMinutes)))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(countdownMinutes > 0 ? MD3.primary(scheme) : MD3.onSurfaceVariant(scheme))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickMinutes, id: \.self) { m in
                                    MD3FilterChip(
                                        m == 0 ? "关闭" : formatDurationMinutes(m),
                                        selected: Int(countdownMinutes) == m
                                    ) {
                                        countdownMinutes = Double(m)
                                        Task { await vm.setCountdown(port: port, minutes: m) }
                                    }
                                }
                            }
                        }

                        Slider(value: $countdownMinutes, in: 0...360, step: 5)
                            .tint(MD3.primary(scheme))

                        Button {
                            Task { await vm.setCountdown(port: port, minutes: Int(countdownMinutes)) }
                        } label: {
                            Text("应用定时（\(formatDurationMinutes(Int(countdownMinutes)))）")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(MD3.primary(scheme)))
                                .foregroundStyle(MD3.onPrimary(scheme))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                    )

                    // Charge Limit (Wh) Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("电量上限断电", systemImage: "bolt.shield.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(MD3.onSurface(scheme))
                            Spacer()
                            Text(limitWh > 0 ? String(format: "%.0f Wh", limitWh) : "关闭")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(limitWh > 0 ? MD3.tertiary(scheme) : MD3.onSurfaceVariant(scheme))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickWh, id: \.self) { w in
                                    MD3FilterChip(
                                        w == 0 ? "关闭" : "\(Int(w)) Wh",
                                        selected: abs(limitWh - w) < 0.5
                                    ) {
                                        limitWh = w
                                        Task { await vm.setChargeLimit(port: port, wh: w, mode: limitMode) }
                                    }
                                }
                            }
                        }

                        Slider(value: $limitWh, in: 0...200, step: 5)
                            .tint(MD3.primary(scheme))

                        HStack(spacing: 8) {
                            MD3FilterChip("仅本次生效", selected: limitMode == "once") {
                                limitMode = "once"
                            }
                            MD3FilterChip("长期有效", selected: limitMode == "always") {
                                limitMode = "always"
                            }
                            Spacer()
                        }

                        Button {
                            Task { await vm.setChargeLimit(port: port, wh: limitWh, mode: limitMode) }
                        } label: {
                            Text(limitWh > 0 ? "保存电量上限（\(Int(limitWh)) Wh）" : "关闭电量上限")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(MD3.secondaryContainer(scheme)))
                                .foregroundStyle(MD3.onSecondaryContainer(scheme))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                    )

                    // Protocol Switches
                    VStack(alignment: .leading, spacing: 12) {
                        Label("快充协议开关", systemImage: "cpu")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(MD3.onSurface(scheme))

                        ForEach(port.supportedProtocols, id: \.self) { proto in
                            let enabled = vm.status.isProtocolEnabled(proto, on: port)
                            Toggle(isOn: Binding(
                                get: { enabled },
                                set: { val in
                                    Task { await vm.setProtocol(port: port, proto: proto, on: val) }
                                }
                            )) {
                                Text("\(port.shortName) \(proto.uppercased()) 协议")
                                    .font(.system(size: 14, weight: .regular))
                                    .foregroundStyle(MD3.onSurface(scheme))
                            }
                            .tint(MD3.primary(scheme))
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                    )
                }
                .padding(16)
            }
            .background(MD3.surfaceContainerLow(scheme).ignoresSafeArea())
            .navigationTitle("\(port.displayName) 控制")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                countdownMinutes = Double(min(360, vm.status.countdownMinutes(for: port)))
                limitWh = min(200, vm.limit(for: port).wh)
                limitMode = vm.limit(for: port).mode
            }
        }
    }
}
