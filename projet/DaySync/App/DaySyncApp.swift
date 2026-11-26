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
        if ProcessInfo.processInfo.arguments.contains("-seedDemoData") {
            try? DemoSeeder.loadDemo(in: container.mainContext)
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
