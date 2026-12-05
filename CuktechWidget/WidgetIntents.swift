import AppIntents
import Foundation
import WidgetKit

struct CuktechWidgetConfigIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "酷态科电控配置"
    static let description: IntentDescription? = IntentDescription("默认自动同步 App 内地址与密钥，留空即可直接使用")

    @Parameter(title: "自定义地址（留空则自动同步 App）", default: "")
    var serverURL: String

    @Parameter(title: "自定义密钥（留空则自动同步 App）", default: "")
    var apiKey: String

    init() {}
}

struct RefreshWidgetIntent: AppIntent {
    static let title: LocalizedStringResource = "刷新充电状态"
    static let description: IntentDescription? = IntentDescription("立即重新获取充电器实时功率与各端口状态")

    init() {}

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct TogglePortIntent: AppIntent {
    static let title: LocalizedStringResource = "开关充电端口"
    static let description: IntentDescription? = IntentDescription("在桌面小组件中直接开启或关闭指定充电端口")

    @Parameter(title: "端口", default: "c1")
    var portRaw: String

    @Parameter(title: "开启", default: true)
    var turnOn: Bool

    @Parameter(title: "服务端地址", default: "http://192.168.8.219:18199")
    var serverURL: String

    @Parameter(title: "访问密钥", default: "")
    var apiKey: String

    init() {}

    init(port: PortID, turnOn: Bool, serverURL: String, apiKey: String) {
        self.portRaw = port.rawValue
        self.turnOn = turnOn
        self.serverURL = serverURL
        self.apiKey = apiKey
    }

    func perform() async throws -> some IntentResult {
        if let port = PortID(rawValue: portRaw.lowercased()) {
            let parsed = AppConfig.resolveEffectiveEndpoint(overrideURL: serverURL, overrideKey: apiKey)
            let api = CuktechAPI(baseURL: parsed.baseURL, apiKey: parsed.apiKey, timeout: 6)
            try? await api.setPort(port, on: turnOn)
            try? await Task.sleep(for: .milliseconds(350))
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
