import SwiftUI

@main
@MainActor
struct InraApp: App {
    var body: some Scene {
        WindowGroup {
            // M0 先显示 HealthKit 真机探针；C 路线验证通过后再换回正式首页。
            HealthProbeView()
        }
    }
}
