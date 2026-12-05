import SwiftUI
import WidgetKit

struct SettingsSheet: View {
    @Bindable var vm: ChargerViewModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = ""
    @State private var testStatus: String?
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("BLE 服务端地址", systemImage: "network")
                            .font(.system(size: 15, weight: .bold, design: .rounded))

                        TextField("http://192.168.8.219:18199", text: $urlInput)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.system(size: 14, design: .monospaced))
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(MD3.surfaceContainerHigh(scheme))
                            )

                        HStack(spacing: 10) {
                            Button {
                                Task { await testConnection() }
                            } label: {
                                HStack(spacing: 6) {
                                    if isTesting {
                                        ProgressView().controlSize(.small)
                                    } else {
                                        Image(systemName: "antenna.radiowaves.left.and.right")
                                    }
                                    Text("测试连接")
                                }
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(MD3.surfaceContainerHigh(scheme)))
                                .foregroundStyle(.primary)
                            }
                            .buttonStyle(.plain)
                            .disabled(isTesting)

                            Button {
                                vm.updateServerURL(urlInput)
                                WidgetCenter.shared.reloadAllTimelines()
                                dismiss()
                            } label: {
                                Text("保存并连接")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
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

                        if let testStatus {
                            Text(testStatus)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(testStatus.hasPrefix("连接成功") ? MD3.mintLive : .red)
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        Label("蓝牙连接控制", systemImage: "dot.radiowaves.left.and.right")
                            .font(.system(size: 15, weight: .bold, design: .rounded))

                        HStack(spacing: 10) {
                            Button {
                                Task { await vm.setBLEEnabled(true) }
                            } label: {
                                Text("连接充电器")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Capsule().fill(MD3.mintLive.opacity(0.2)))
                                    .foregroundStyle(MD3.mintLive)
                            }
                            .buttonStyle(.plain)

                            Button {
                                Task { await vm.setBLEEnabled(false) }
                            } label: {
                                Text("断开蓝牙")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Capsule().fill(Color.red.opacity(0.16)))
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(MD3.hairline(scheme), lineWidth: 1))
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Label("桌面小组件地址提示", systemImage: "square.grid.2x2.fill")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                        Text("小组件默认直连 \(AppConfig.defaultServerURL)（无需 App Group 权限，兼容企业证书自签）。如果以后电脑 IP 变更或想改用 Tailscale IP，长按桌面小组件点击「编辑小组件」即可同步修改地址。")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundStyle(MD3.secondaryText(scheme))
                            .fixedSize(horizontal: false, vertical: true)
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
            .navigationTitle("连接设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                urlInput = vm.serverURL
            }
        }
    }

    private func testConnection() async {
        isTesting = true
        defer { isTesting = false }
        let testAPI = CuktechAPI(baseURL: urlInput, timeout: 5)
        do {
            let ms = try await testAPI.pingLatencyMs()
            testStatus = "连接成功（延迟 \(ms) ms）"
        } catch {
            testStatus = "连接失败：\(error.localizedDescription)"
        }
    }
}
