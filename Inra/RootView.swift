import SwiftUI

struct RootView: View {
    @StateObject private var model = InraAppModel()

    var body: some View {
        TabView(selection: $model.selectedTab) {
            TodayView()
                .environmentObject(model)
                .tabItem { Label("今日", systemImage: "sun.max.fill") }
                .tag(InraTab.today)

            TrainingView()
                .environmentObject(model)
                .tabItem { Label("训练", systemImage: "figure.outdoor.cycle") }
                .tag(InraTab.training)

            SettingsView()
                .environmentObject(model)
                .tabItem { Label("我的", systemImage: "person.crop.circle") }
                .tag(InraTab.settings)
        }
        .tint(Color.inraAccent)
        .task {
            await model.bootstrap()
        }
    }
}
