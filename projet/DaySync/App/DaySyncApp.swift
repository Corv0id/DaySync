import SwiftUI
import SwiftData

@main
struct DaySyncApp: App {
    @State private var router = AppRouter()
    /// Restores a running timer from UserDefaults before the first screen appears.
    @State private var focusStore = FocusTimerStore()

    let container: ModelContainer

    init() {
        // A try! here is acceptable: the app can't work without its store.
        self.container = try! ModelContainer(for: Schema(DaySyncSchema.models))
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-seedDemoData") {
            try? DemoSeeder.loadDemo(in: container.mainContext)
            UserDefaults.standard.set(true, forKey: "onboarding.seen")   // demo and test runs skip the welcome
        }
        if arguments.contains("-showOnboarding") {
            UserDefaults.standard.set(false, forKey: "onboarding.seen")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(router)
                .environment(focusStore)
        }
        .modelContainer(container)
    }
}
