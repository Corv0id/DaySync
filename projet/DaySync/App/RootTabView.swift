import SwiftUI

struct RootTabView: View {
    @Environment(AppRouter.self) private var router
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
                ContentUnavailableView("Focus", systemImage: "timer", description: Text("The focus timer comes next."))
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
    }
}

#Preview {
    RootTabView()
        .environment(AppRouter())
}
