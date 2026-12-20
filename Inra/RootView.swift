import SwiftUI

struct RootView: View {
    @StateObject private var model = InraAppModel()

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
        .preferredColorScheme(model.appearanceMode.colorScheme)
        .task {
            await model.bootstrap()
        }
    }

    @ViewBuilder
    private func tabRoot(for tab: InraTab) -> some View {
        switch tab {
        case .today:
            SummaryView()
        case .body:
            BodyView()
        case .activity:
            TrainingView()
        case .capacity:
            CapacityView()
        case .profile:
            SettingsView()
        }
    }
}
