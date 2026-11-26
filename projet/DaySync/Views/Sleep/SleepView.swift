import SwiftUI
import SwiftData
import DaySyncCore

struct SleepView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SleepEntry.wakeTime, order: .reverse) private var nights: [SleepEntry]
    @State private var showAddNight = false

    var body: some View {
        List {
            Section("Regularity (last 7 nights)") {
                regularityCard
            }

            if nights.isEmpty {
                ContentUnavailableView("No nights logged", systemImage: "bed.double",
                                       description: Text("Tap + to log last night."))
            } else {
                Section("Nights") {
                    ForEach(nights) { night in
                        nightRow(night)
                    }
                    .onDelete { offsets in
                        for index in offsets { modelContext.delete(nights[index]) }
                    }
                }
            }
        }
        .navigationTitle("Sleep")
        .toolbar {
            Button {
                showAddNight = true
            } label: {
                Label("Log a night", systemImage: "plus")
            }
        }
        .sheet(isPresented: $showAddNight) {
            SleepFormView()
        }
    }

    @ViewBuilder private var regularityCard: some View {
        if let result = SleepRegularity.evaluate(nights.map(\.record), calendar: .current) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(result.score)")
                        .font(.largeTitle.bold())
                    Text("/ 100")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(result.label)
                        .font(.headline)
                }
                LabeledContent("Average bedtime", value: SleepRegularity.clockString(minutesAfter18: result.averageBedtimeMinutesAfter18))
                LabeledContent("Average wake-up", value: Self.clock(minutesAfterMidnight: result.averageWakeMinutes))
                LabeledContent("Average sleep", value: String(format: "%.1f h", result.averageDurationHours))
            }
            .padding(.vertical, 4)
        } else {
            Text("Not enough data: log at least 3 nights to see your regularity score.")
                .foregroundStyle(.secondary)
        }
    }

    private func nightRow(_ night: SleepEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(night.wakeTime.formatted(.dateTime.weekday(.abbreviated).day().month()))
                .font(.headline)
            HStack {
                Text("\(night.bedtime.formatted(date: .omitted, time: .shortened)) → \(night.wakeTime.formatted(date: .omitted, time: .shortened))")
                Spacer()
                Text(String(format: "%.1f h", SleepMath.durationHours(night.record)))
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }

    private static func clock(minutesAfterMidnight: Double) -> String {
        let total = Int(minutesAfterMidnight.rounded()) % 1440
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

#Preview {
    NavigationStack { SleepView() }
        .modelContainer(for: [SleepEntry.self], inMemory: true)
}
