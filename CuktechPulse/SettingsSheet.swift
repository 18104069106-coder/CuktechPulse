import SwiftUI
import UIKit
import WidgetKit

struct SettingsSheet: View {
    @Bindable var vm: ChargerViewModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = ""
    @State private var keyInput: String = ""
    @State private var testStatus: String?
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Server & Cloudflare Public Access Card
                    VStack(alignment: .leading, spacing: 14) {
                        Label("服务端连接配置", systemImage: "network")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(MD3.onSurface(scheme))

                        VStack(alignment: .leading, spacing: 6) {
                            Text("服务端地址（局域网 IP 或 Cloudflare 公网域名）")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(MD3.onSurfaceVariant(scheme))
                            TextField("https://cuktech.你的域名.com", text: $urlInput)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.system(size: 14, design: .monospaced))
                                .padding(13)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(MD3.outline(scheme), lineWidth: 1)
                                )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("公网访问密钥（局域网留空；若上方粘贴了带 ?key= 的链接会自动识别）")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(MD3.onSurfaceVariant(scheme))
                            SecureField("可选：公网 API 密钥", text: $keyInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.system(size: 14, design: .monospaced))
                                .padding(13)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(MD3.outline(scheme), lineWidth: 1)
                                )
                        }

                        HStack(spacing: 10) {
                            Button {
                                Task { await testConnection() }
                            } label: {
                                HStack(spacing: 6) {
                                    if isTesting {
                                        ProgressView().controlSize(.small)
                                    } else {
                                        Image(systemName: "bolt.horizontal.fill")
                                    }
                                    Text("测试连接")
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(MD3.secondaryContainer(scheme)))
                                .foregroundStyle(MD3.onSecondaryContainer(scheme))
                            }
                            .buttonStyle(.plain)
                            .disabled(isTesting)

                            Button {
                                vm.updateConnection(url: urlInput, key: keyInput)
                                WidgetCenter.shared.reloadAllTimelines()
                                dismiss()
                            } label: {
                                Text("保存并连接")
                                    .font(.system(size: 14, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Capsule().fill(MD3.primary(scheme)))
                                    .foregroundStyle(MD3.onPrimary(scheme))
                            }
                            .buttonStyle(.plain)
                        }

                        if let testStatus {
                            Text(testStatus)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(testStatus.hasPrefix("连接成功") ? MD3.tertiary(scheme) : MD3.error(scheme))
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                    )

                    // Automatic Widget Sync Info Card
                    VStack(alignment: .leading, spacing: 8) {
                        Label("桌面小组件自动同步", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(MD3.onSurface(scheme))

                        Text("在上方点击「保存并连接」后，服务端地址与密钥会通过同团队钥匙串（Shared Keychain）自动同步给所有桌面与锁屏小组件，直接添加小组件即可使用，无需手动编辑小组件。")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(MD3.onSurfaceVariant(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MD3.surfaceContainer(scheme))
                    )

                    // BLE Adapter Control
                    VStack(alignment: .leading, spacing: 12) {
                        Label("蓝牙网关控制", systemImage: "dot.radiowaves.left.and.right")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(MD3.onSurface(scheme))

                        HStack(spacing: 10) {
                            Button {
                                Task { await vm.setBLEEnabled(true) }
                            } label: {
                                Text("重连充电器蓝牙")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Capsule().fill(MD3.tertiaryContainer(scheme)))
                                    .foregroundStyle(MD3.onTertiaryContainer(scheme))
                            }
                            .buttonStyle(.plain)

                            Button {
                                Task { await vm.setBLEEnabled(false) }
                            } label: {
                                Text("断开蓝牙")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Capsule().fill(MD3.errorContainer(scheme)))
                                    .foregroundStyle(MD3.onErrorContainer(scheme))
                            }
                            .buttonStyle(.plain)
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
            .navigationTitle("连接与公网设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                urlInput = vm.serverURL
                keyInput = vm.apiKey
            }
        }
    }

    private func testConnection() async {
        isTesting = true
        defer { isTesting = false }
        let testAPI = CuktechAPI(baseURL: urlInput, apiKey: keyInput, timeout: 6)
        do {
            let ms = try await testAPI.pingLatencyMs()
            testStatus = "连接成功（延迟 \(ms) ms）"
        } catch {
            testStatus = "连接失败：\(error.localizedDescription)"
        }
    }
}
