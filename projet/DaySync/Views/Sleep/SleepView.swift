import SwiftUI
import SwiftData
import DaySyncCore

struct SleepView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SleepEntry.wakeTime, order: .reverse) private var nights: [SleepEntry]
    @State private var showAddNight = false
    @State private var editingNight: SleepEntry?
    @State private var importMessage: String?
    @State private var importError: String?
    @State private var isImporting = false
    private let healthSource = HealthSleepSources.make()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        List {
            Section("Regularity (last 7 nights)") {
                regularityCard
            }

            if healthSource.isAvailable {
                Section {
                    Button {
                        Task { await importFromHealth() }
                    } label: {
                        Text("Import from Apple Health")
                    }
                    .disabled(isImporting)
                    if let importMessage {
                        Text(importMessage)
                            .foregroundStyle(.secondary)
                    }
                    if let importError {
                        FormErrorView(message: importError)
                    }
                } footer: {
                    Text("Optional and read-only. Manual entry always works.")
                }
            }

            if nights.isEmpty {
                ContentUnavailableView("No nights logged", systemImage: "bed.double",
                                       description: Text("Tap + to log last night."))
            } else {
                Section("Nights") {
                    ForEach(nights) { night in
                        Button {
                            editingNight = night
                        } label: {
                            nightRow(night)
                                .contentShape(Rectangle())   // the whole row is tappable, including the empty middle
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Edit this night")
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
        .sheet(item: $editingNight) { night in
            SleepFormView(entry: night)
        }
    }

    @ViewBuilder private var regularityCard: some View {
        if let result = SleepRegularity.evaluate(nights.map(\.record), calendar: .current) {
            VStack(alignment: .leading, spacing: 8) {
                // Score and label side by side; stacked at accessibility text sizes so the label is not squeezed.
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                layout {
                    Text("\(result.score)")
                        .font(.largeTitle.bold())
                    + Text(" / 100")
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    Text(result.label)
                        .font(.headline)
                }
                LabeledContent("Average bedtime", value: SleepRegularity.clockString(minutesAfter18: result.averageBedtimeMinutesAfter18))
                LabeledContent("Average wake-up", value: Self.clock(minutesAfterMidnight: result.averageWakeMinutes))
                LabeledContent("Average sleep", value: String(format: "%.1f h", result.averageDurationHours))
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(nightAccessibilityLabel(night))
    }

    /// Read as a sentence instead of "11:20 PM right arrow 7:20 AM".
    private func nightAccessibilityLabel(_ night: SleepEntry) -> String {
        let date = night.wakeTime.formatted(.dateTime.weekday(.wide).day().month(.wide))
        let bed = night.bedtime.formatted(date: .omitted, time: .shortened)
        let wake = night.wakeTime.formatted(date: .omitted, time: .shortened)
        return "\(date): bedtime \(bed), wake-up \(wake), " + String(format: "%.1f hours", SleepMath.durationHours(night.record))
    }

    private func importFromHealth() async {
        isImporting = true
        defer { isImporting = false }
        do {
            let result = try await SleepImporter.importNights(from: healthSource, into: modelContext, existing: nights)
            importMessage = SleepImporter.message(for: result)
            importError = nil
        } catch {
            importMessage = nil
            importError = "Apple Health could not be read. You can add nights manually."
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
