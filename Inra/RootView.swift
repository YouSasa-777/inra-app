import SwiftUI
import UIKit

struct RootView: View {
    @StateObject private var model = InraAppModel()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(InraBackgroundStorage.mainColorKey) private var mainColorHex = ""
    @AppStorage(InraBackgroundStorage.imageTokenKey) private var imageToken = ""

    /// When a custom dark backdrop is active, keep text and system chrome
    /// readable even if the user separately picked Light appearance.
    private var resolvedColorScheme: ColorScheme? {
        if !imageToken.isEmpty {
            return .dark
        }
        if let color = UIColor(inraHex: mainColorHex) {
            return color.inraIsLightBackground ? .light : .dark
        }
        return model.appearanceMode.colorScheme
    }

    var body: some View {
        TabView(selection: $model.selectedTab) {
            ForEach(model.visibleTabs) { tab in
                tabRoot(for: tab)
                    .environmentObject(model)
                    .tabItem { Label(tab.title, systemImage: tab.systemImage) }
                    .tag(tab)
            }
        }
        .tint(Color.inraAccent)
        .preferredColorScheme(resolvedColorScheme)
        .task {
            await model.bootstrap()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await model.refreshOnAppActivation() }
        }
    }

    @ViewBuilder
    private func tabRoot(for tab: InraTab) -> some View {
        switch tab {
        case .today:
            SummaryView()
        case .activity:
            TrainingView()
        case .capacity:
            CapacityView()
        case .coach:
            CoachView()
        case .profile:
            SettingsView()
        }
    }
}
