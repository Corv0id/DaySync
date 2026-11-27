import SwiftUI
import SwiftData
import DaySyncCore

/// Logs a new night or edits a saved one. All checks are done by SleepValidator; errors keep the sheet open (M5).
struct SleepFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var nights: [SleepEntry]

    @State private var bedtime: Date
    @State private var wakeTime: Date
    @State private var errorMessage: String?
    /// nil = add mode; otherwise the night being edited.
    private let entry: SleepEntry?

    init(entry: SleepEntry? = nil, now: Date = .now) {
        self.entry = entry
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        _bedtime = State(initialValue: calendar.date(bySettingHour: 23, minute: 0, second: 0, of: yesterday) ?? yesterday)
        // Before 07:00 the default would be in the future and always rejected, so use the current time instead.
        let sevenAM = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: today) ?? today
        _wakeTime = State(initialValue: min(sevenAM, now))
        if let entry {
            _bedtime = State(initialValue: entry.bedtime)
            _wakeTime = State(initialValue: entry.wakeTime)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Bedtime", selection: $bedtime)
                    DatePicker("Wake-up", selection: $wakeTime)
                } footer: {
                    Text("A wake-up time earlier than the bedtime counts as the next morning.")
                }
                if let errorMessage {
                    Section {
                        FormErrorView(message: errorMessage)
                    }
                }
            }
            .navigationTitle(entry == nil ? "Log a night" : "Edit night")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
    }

    private func save() {
        let calendar = Calendar.current
        // When editing, the night's own wake day is not a duplicate of itself.
        let existingWakeDays = nights.filter { $0.id != entry?.id }.map { calendar.startOfDay(for: $0.wakeTime) }
        do {
            let record = try SleepValidator.validate(bedtime: bedtime, wakeTime: wakeTime, now: .now,
                                                     existingWakeDays: existingWakeDays, calendar: calendar)
            if let entry {
                entry.bedtime = record.bedtime
                entry.wakeTime = record.wakeTime
            } else {
                modelContext.insert(SleepEntry(bedtime: record.bedtime, wakeTime: record.wakeTime))
            }
            dismiss()
        } catch let error as ValidationError {
            errorMessage = error.message
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    SleepFormView()
        .modelContainer(for: [SleepEntry.self], inMemory: true)
}
