import SwiftUI
import SwiftData
import DaySyncCore

struct InsightsView: View {
    @Query private var tasks: [TaskItem]
    @Query private var sessions: [FocusSession]
    @Query private var nights: [SleepEntry]
    @State private var showSettings = false

    var body: some View {
        // Both results come from the core package; the view only formats them.
        let now = Date.now
        let taskSnapshots = tasks.map(\.snapshot)
        let sessionSnapshots = sessions.map(\.snapshot)
        let records = nights.map(\.record)
        let summary = WeeklyStats.compute(tasks: taskSnapshots, sessions: sessionSnapshots, sleep: records,
                                          reference: now, calendar: .current)
        let recommendations = RecommendationEngine.recommend(
            RecommendationInput(tasks: taskSnapshots, sessions: sessionSnapshots, sleep: records,
                                now: now, calendar: .current))

        List {
            Section("This week") {
                LabeledContent("Tasks done", value: "\(summary.tasksCompleted) of \(summary.tasksPlanned)")
                LabeledContent("Completion", value: summary.completionRate.formatted(.percent.precision(.fractionLength(0))))
                LabeledContent("Focus time", value: "\(summary.focusMinutes) min")
                LabeledContent("Average sleep (this week)", value: summary.averageSleepHours.map { String(format: "%.1f h", $0) } ?? "No nights yet")
                // This week's nights only; the Sleep tab scores the last 7 nights, so the two numbers can differ.
                LabeledContent("Sleep regularity (this week)", value: summary.regularity.map { "\($0.score)/100 · \($0.label)" } ?? "Needs 3 nights this week")
            }

            Section("Focus minutes per day") {
                WeeklyBarsView(minutesByDay: summary.focusMinutesByDay)
            }

            Section("Recommendations") {
                ForEach(recommendations.prefix(3)) { recommendation in
                    NavigationLink {
                        RecommendationDetailView(recommendation: recommendation)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(recommendation.title)
                                .font(.headline)
                            Text(recommendation.message)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Insights")
        .toolbar {
            Button {
                showSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}

#Preview {
    NavigationStack { InsightsView() }
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
