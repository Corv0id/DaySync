import SwiftUI
import SwiftData
import DaySyncCore

/// Editor for the single daily goal of a day. The 1...20 rule is enforced by the core
/// validator (free numeric input on purpose); on failure the red message is shown and the
/// sheet stays open, on success we upsert and dismiss.
struct GoalEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var goals: [DailyGoal]

    @State private var target: Int
    @State private var errorMessage: String?

    let day: Date

    init(day: Date) {
        self.day = day
        _target = State(initialValue: 3)
        _errorMessage = State(initialValue: nil)
    }

    private var existing: DailyGoal? {
        goals.first { Calendar.current.isDate($0.day, inSameDayAs: day) }
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Tasks to complete", value: $target, format: .number)
                    .keyboardType(.numberPad)

                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }

                Text("Between 1 and 20")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Daily goal")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear {
                if let existing {
                    target = existing.targetTasks
                }
            }
        }
    }

    private func save() {
        do {
            let valid = try TaskValidator.validateGoal(target)
            if let existing {
                existing.targetTasks = valid
            } else {
                modelContext.insert(DailyGoal(day: Calendar.current.startOfDay(for: day), targetTasks: valid))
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
    GoalEditorView(day: .now)
        .modelContainer(for: [TaskItem.self, DailyGoal.self], inMemory: true)
}
