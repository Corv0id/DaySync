import SwiftUI
import SwiftData
import DaySyncCore

/// Detail screen for a single task: read-only field rows, a "Focus on this task"
/// handoff, edit, and delete.
struct TaskDetailView: View {
    let task: TaskItem

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router

    @State private var showEdit = false
    @State private var confirmDelete = false

    var body: some View {
        List {
            Section {
                LabeledContent("Priority", value: priorityLabel)
                LabeledContent("Day", value: task.day.formatted(date: .abbreviated, time: .omitted))
                LabeledContent("Time slot", value: timeSlotLabel)
                LabeledContent("Duration", value: "\(task.durationMinutes) min")
                LabeledContent("Status", value: statusLabel)
            }

            Section {
                Button {
                    router.focusTaskID = task.id
                    router.selectedTab = .focus
                } label: {
                    Label("Focus on this task", systemImage: "timer")
                }
                .buttonStyle(.borderedProminent)
                .disabled(task.isDone)
            }

            Section {
                Button("Delete task", role: .destructive) {
                    confirmDelete = true
                }
            }
        }
        .navigationTitle(task.title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showEdit = true
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            TaskFormView(task: task, day: task.day)
        }
        .confirmationDialog("Delete this task?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                dismiss()
                modelContext.delete(task)
            }
        }
    }

    private var priorityLabel: String {
        switch task.priority {
        case .high: "High"
        case .medium: "Medium"
        case .low: "Low"
        }
    }

    private var timeSlotLabel: String {
        task.scheduledStart?.formatted(date: .omitted, time: .shortened) ?? "None"
    }

    private var statusLabel: String {
        if let completedAt = task.completedAt {
            return "Done at \(completedAt.formatted(date: .omitted, time: .shortened))"
        }
        return "Not done"
    }
}
