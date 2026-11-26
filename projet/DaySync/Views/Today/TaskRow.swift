import SwiftUI
import DaySyncCore

/// A single task row: a leading done-toggle button plus the title and a caption
/// line carrying the priority (colour + label), duration, and time slot.
struct TaskRow: View {
    let task: TaskItem
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "Mark not done" : "Mark done")

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.body)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)

                HStack(spacing: 8) {
                    Text(priorityLabel)
                        .foregroundStyle(priorityColor)
                    Text("\(task.durationMinutes) min")
                        .foregroundStyle(.secondary)
                    if let start = task.scheduledStart {
                        Text(start.formatted(date: .omitted, time: .shortened))
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.caption)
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

    private var priorityColor: Color {
        switch task.priority {
        case .high: .red
        case .medium: .orange
        case .low: .blue
        }
    }
}
