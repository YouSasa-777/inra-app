import SwiftUI

@main
@MainActor
struct InraApp: App {
    init() {
        // Local-only feasibility probe. Normal launches never enter this path.
        if ProcessInfo.processInfo.arguments.contains("--rhr-coverage-audit") {
            Task { await RHRAuditRunner.run() }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
