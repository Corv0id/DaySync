import SwiftUI
import SwiftData

struct RootTabView: View {
    @Environment(AppRouter.self) private var router
    @Environment(FocusTimerStore.self) private var focusStore
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            NavigationStack {
                ContentUnavailableView("Today", systemImage: "checklist", description: Text("Task planning comes next."))
            }
            .tabItem { Label("Today", systemImage: "checklist") }
            .tag(AppTab.today)

            NavigationStack {
                ContentUnavailableView("Sleep", systemImage: "bed.double", description: Text("Sleep tracking comes next."))
            }
            .tabItem { Label("Sleep", systemImage: "bed.double") }
            .tag(AppTab.sleep)

            NavigationStack {
                FocusView()
            }
            .tabItem { Label("Focus", systemImage: "timer") }
            .tag(AppTab.focus)

            NavigationStack {
                ContentUnavailableView("Insights", systemImage: "chart.bar", description: Text("Weekly stats come next."))
                    .toolbar {
                        Button {
                            showSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
            }
            .tabItem { Label("Insights", systemImage: "chart.bar") }
            .tag(AppTab.insights)
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
        // Phase ends must be applied even when the Focus tab is not visible, so the loop lives here.
        .task {
            while !Task.isCancelled {
                focusStore.catchUp(in: modelContext)
                try? await Task.sleep(for: .seconds(1))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { focusStore.catchUp(in: modelContext) }
        }
    }
}

#Preview {
    RootTabView()
        .environment(AppRouter())
        .environment(FocusTimerStore(defaults: UserDefaults(suiteName: "preview")!))
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
