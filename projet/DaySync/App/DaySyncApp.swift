import SwiftUI
import SwiftData

@main
struct DaySyncApp: App {
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(router)
        }
        .modelContainer(for: DaySyncSchema.models)
    }
}
