import AppIntents
import Foundation
import WidgetKit

struct CuktechWidgetConfigIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "酷态科流光配置"
    static let description: IntentDescription? = IntentDescription("配置酷态科蓝牙服务端地址（默认直连局域网服务端）")

    @Parameter(title: "服务端地址", default: "http://192.168.8.219:18199")
    var serverURL: String

    init() {}
}

struct RefreshWidgetIntent: AppIntent {
    static let title: LocalizedStringResource = "刷新充电功率"
    static let description: IntentDescription? = IntentDescription("立即重新拉取充电器实时功率与端口状态")

    init() {}

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct TogglePortIntent: AppIntent {
    static let title: LocalizedStringResource = "开关充电口"
    static let description: IntentDescription? = IntentDescription("在小组件中直接开启或关闭指定充电端口")

    @Parameter(title: "端口", default: "c1")
    var portRaw: String

    @Parameter(title: "开启", default: true)
    var turnOn: Bool

    @Parameter(title: "服务端地址", default: "http://192.168.8.219:18199")
    var serverURL: String

    init() {}

    init(port: PortID, turnOn: Bool, serverURL: String) {
        self.portRaw = port.rawValue
        self.turnOn = turnOn
        self.serverURL = serverURL
    }

    func perform() async throws -> some IntentResult {
        if let port = PortID(rawValue: portRaw.lowercased()) {
            let api = CuktechAPI(baseURL: serverURL, timeout: 5)
            try? await api.setPort(port, on: turnOn)
            try? await Task.sleep(for: .milliseconds(350))
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
