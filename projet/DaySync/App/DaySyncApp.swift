import SwiftUI
import SwiftData

@main
struct DaySyncApp: App {
    @State private var router = AppRouter()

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
        }
        .modelContainer(container)
    }
}
