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
                VStack(spacing: 18) {
                    // Header live metrics
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(port.displayName)
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                ProtocolPill(text: t.displayProtocol, active: t.active, accent: port.accentColor)
                            }
                            Text(String(format: "%.1f V · %.2f A · 本次已充 %.2f Wh", t.voltage, t.current, lim.sessionWh))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(MD3.secondaryText(scheme))
                        }
                        Spacer()
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(formatPower(t.power))
                                .font(.system(size: 36, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text("W")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(MD3.secondaryText(scheme))
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(
                                RoundedRectangle(cornerRadius: 26, style: .continuous)
                                    .strokeBorder(port.accentColor.opacity(0.4), lineWidth: 1.3)
                            )
                    )

                    // Countdown Control Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("定时断电（倒计时）", systemImage: "timer")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Spacer()
                            Text(formatDurationMinutes(Int(countdownMinutes)))
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(countdownMinutes > 0 ? MD3.auroraViolet : MD3.secondaryText(scheme))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickMinutes, id: \.self) { m in
                                    let selected = Int(countdownMinutes) == m
                                    Button {
                                        countdownMinutes = Double(m)
                                        Task { await vm.setCountdown(port: port, minutes: m) }
                                    } label: {
                                        Text(m == 0 ? "关闭" : formatDurationMinutes(m))
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule().fill(selected ? MD3.auroraViolet : MD3.surfaceContainerHigh(scheme))
                                            )
                                            .foregroundStyle(selected ? .white : .primary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Slider(value: $countdownMinutes, in: 0...360, step: 5)
                            .tint(MD3.auroraViolet)

                        Button {
                            Task { await vm.setCountdown(port: port, minutes: Int(countdownMinutes)) }
                        } label: {
                            Text("应用倒计时（\(formatDurationMinutes(Int(countdownMinutes)))）")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    Capsule().fill(
                                        LinearGradient(
                                            colors: [MD3.geminiBlue, MD3.auroraViolet],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                )
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
                    )

                    // Charge Limit (Wh) Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("充电量限额自动断电", systemImage: "bolt.shield.fill")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Spacer()
                            Text(limitWh > 0 ? String(format: "%.0f Wh", limitWh) : "关闭")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(limitWh > 0 ? MD3.cyanSpark : MD3.secondaryText(scheme))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickWh, id: \.self) { w in
                                    let selected = abs(limitWh - w) < 0.5
                                    Button {
                                        limitWh = w
                                        Task { await vm.setChargeLimit(port: port, wh: w, mode: limitMode) }
                                    } label: {
                                        Text(w == 0 ? "关闭" : "\(Int(w)) Wh")
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule().fill(selected ? MD3.cyanSpark : MD3.surfaceContainerHigh(scheme))
                                            )
                                            .foregroundStyle(selected ? .white : .primary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Slider(value: $limitWh, in: 0...200, step: 5)
                            .tint(MD3.cyanSpark)

                        Picker("生效模式", selection: $limitMode) {
                            Text("仅本次生效").tag("once")
                            Text("长期有效").tag("always")
                        }
                        .pickerStyle(.segmented)

                        Button {
                            Task { await vm.setChargeLimit(port: port, wh: limitWh, mode: limitMode) }
                        } label: {
                            Text(limitWh > 0 ? "保存限额（\(Int(limitWh)) Wh）" : "关闭充电量限额")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(MD3.cyanSpark))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
                    )

                    // Protocol Switches
                    VStack(alignment: .leading, spacing: 12) {
                        Label("快充协议开关", systemImage: "cpu.fill")
                            .font(.system(size: 15, weight: .bold, design: .rounded))

                        ForEach(port.supportedProtocols, id: \.self) { proto in
                            let enabled = vm.status.isProtocolEnabled(proto, on: port)
                            Toggle(isOn: Binding(
                                get: { enabled },
                                set: { val in
                                    Task { await vm.setProtocol(port: port, proto: proto, on: val) }
                                }
                            )) {
                                Text("\(port.shortName) \(proto.uppercased()) 协议")
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                            }
                            .tint(port.accentColor)
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
                    )
                }
                .padding(16)
            }
            .background(MD3.canvas(scheme).ignoresSafeArea())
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
