import SwiftUI
import WidgetKit

@main
struct CuktechPulseApp: App {
    @State private var viewModel = ChargerViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            DashboardView(vm: viewModel)
                .onOpenURL { url in
                    viewModel.handleIncomingURL(url)
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        AppConfig.syncToSharedKeychain()
                        viewModel.startPolling()
                        WidgetCenter.shared.reloadAllTimelines()
                    case .background, .inactive:
                        viewModel.stopPolling()
                    @unknown default:
                        break
                    }
                }
        }
    }
}
