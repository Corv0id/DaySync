import SwiftUI
import SwiftData
import DaySyncCore

/// Add/edit form for a single task. Validation lives in the core (`TaskValidator`);
/// on failure the red message is shown and the sheet stays open, on success we persist
/// and dismiss.
struct TaskFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allTasks: [TaskItem]

    @State private var title: String
    @State private var priority: Priority
    @State private var hasTimeSlot: Bool
    @State private var startTime: Date
    @State private var durationMinutes: Int
    @State private var errorMessage: String?

    private let task: TaskItem?
    private let day: Date

    init(task: TaskItem? = nil, day: Date) {
        self.task = task
        self.day = day

        let defaultStart = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
        _title = State(initialValue: task?.title ?? "")
        _priority = State(initialValue: task?.priority ?? .medium)
        _hasTimeSlot = State(initialValue: task?.scheduledStart != nil)
        _startTime = State(initialValue: task?.scheduledStart ?? defaultStart)
        _durationMinutes = State(initialValue: task?.durationMinutes ?? 30)
        _errorMessage = State(initialValue: nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)

                Picker("Priority", selection: $priority) {
                    Text("Low").tag(Priority.low)
                    Text("Medium").tag(Priority.medium)
                    Text("High").tag(Priority.high)
                }
                .pickerStyle(.segmented)

                Toggle("Time slot", isOn: $hasTimeSlot)
                if hasTimeSlot {
                    DatePicker("Start", selection: $startTime, displayedComponents: .hourAndMinute)
                }

                Stepper("Duration: \(durationMinutes) min", value: $durationMinutes,
                        in: TaskValidator.durationRange, step: 5)

                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(task == nil ? "New task" : "Edit task")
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
        let targetDay = task?.day ?? Calendar.current.startOfDay(for: day)
        let existing = allTasks
            .filter { Calendar.current.isDate($0.day, inSameDayAs: targetDay) && $0.id != task?.id }
            .map(\.title)

        let draft = TaskDraft(title: title, priority: priority, day: targetDay,
                              scheduledStart: hasTimeSlot ? startTime : nil,
                              durationMinutes: durationMinutes)

        do {
            let valid = try TaskValidator.validate(draft, existingTitlesSameDay: existing)
            if let task {
                task.title = valid.title
                task.priority = valid.priority
                task.scheduledStart = valid.scheduledStart
                task.durationMinutes = valid.durationMinutes
            } else {
                modelContext.insert(TaskItem(title: valid.title, priority: valid.priority,
                                              day: targetDay, scheduledStart: valid.scheduledStart,
                                              durationMinutes: valid.durationMinutes))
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
    TaskFormView(day: .now)
        .modelContainer(for: [TaskItem.self, DailyGoal.self], inMemory: true)
}
