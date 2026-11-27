import SwiftUI
import SwiftData

struct RootTabView: View {
    @Environment(AppRouter.self) private var router
    @Environment(FocusTimerStore.self) private var focusStore
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("onboarding.seen") private var onboardingSeen = false

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            NavigationStack {
                TodayView()
            }
            .tabItem { Label("Today", systemImage: "checklist") }
            .tag(AppTab.today)

            NavigationStack {
                SleepView()
            }
            .tabItem { Label("Sleep", systemImage: "bed.double") }
            .tag(AppTab.sleep)

            NavigationStack {
                FocusView()
            }
            .tabItem { Label("Focus", systemImage: "timer") }
            .tag(AppTab.focus)

            NavigationStack {
                InsightsView()
            }
            .tabItem { Label("Insights", systemImage: "chart.bar") }
            .tag(AppTab.insights)
        }
        // Phase ends must be applied even when the Focus tab is not visible, so the loop lives here.
        .task {
            while !Task.isCancelled {
                focusStore.catchUp(in: modelContext)
                try? await Task.sleep(for: .seconds(1))
            }
        }
        .sheet(isPresented: Binding(get: { !onboardingSeen }, set: { if !$0 { onboardingSeen = true } })) {
            OnboardingView { onboardingSeen = true }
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
