import SwiftUI
import SwiftData

/// Shown once, on the first launch: what each tab does, and a choice between demo data and an empty start.
struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    let onFinish: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Welcome to DaySync")
                    .font(.largeTitle.bold())
                Label("Today: plan tasks with a priority, a time slot and a daily goal, and keep your streak going.", systemImage: "checklist")
                Label("Sleep: log your nights and see how regular they are.", systemImage: "bed.double")
                Label("Focus: focus blocks with breaks (25 minutes or your own length), even if you close the app.", systemImage: "timer")
                Label("Insights: your week and tips based on your own data.", systemImage: "chart.bar")
                Text("Everything stays on this iPhone. No account needed.")
                    .foregroundStyle(.secondary)

                Button {
                    try? DemoSeeder.loadDemo(in: modelContext)
                    onFinish()
                } label: {
                    Text("Load demo data").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    onFinish()
                } label: {
                    Text("Start empty").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(24)
        }
        .interactiveDismissDisabled()
    }
}

#Preview {
    OnboardingView(onFinish: {})
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
