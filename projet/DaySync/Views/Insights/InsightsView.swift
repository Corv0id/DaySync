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
            Section {
                LabeledContent("Tasks done", value: "\(summary.tasksCompleted) of \(summary.tasksPlanned)")
                LabeledContent("Completion", value: summary.completionRate.formatted(.percent.precision(.fractionLength(0))))
                LabeledContent("Focus time", value: "\(summary.focusMinutes) min")
                LabeledContent("Average sleep", value: summary.averageSleepHours.map { String(format: "%.1f h", $0) } ?? "No nights yet")
                // Two lines: the long value would otherwise squeeze the label at large text sizes.
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sleep regularity")
                    Text(summary.regularity.map { "\($0.score)/100 · \($0.label)" } ?? "Needs 3 nights")
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            } header: {
                Text("This week · \(weekRange(from: summary.weekStart))")
            } footer: {
                // Explains why this score can differ from the Sleep tab (e.g. 74 here, 79 there).
                Text("Sleep figures use this week's nights only. The Sleep tab scores your last 7 nights.")
            }

            Section("Focus minutes per day") {
                WeeklyBarsView(minutesByDay: summary.focusMinutesByDay,
                               todayIndex: WeeklyStats.dayIndex(of: now, calendar: .current))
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

/// "23 Nov – 29 Nov": Monday to Sunday of the shown week.
private func weekRange(from weekStart: Date) -> String {
    let sunday = Calendar.current.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
    let style = Date.FormatStyle.dateTime.day().month(.abbreviated)
    return "\(weekStart.formatted(style)) – \(sunday.formatted(style))"
}

#Preview {
    NavigationStack { InsightsView() }
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
