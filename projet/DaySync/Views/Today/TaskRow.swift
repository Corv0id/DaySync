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
            .accessibilityValue(task.title)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.body)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)

                // One Text, so large Dynamic Type wraps it like a sentence instead of splitting words.
                // The coloured flag carries the colour; the words stay in the readable secondary colour.
                (Text(Image(systemName: "flag.fill")).foregroundStyle(priorityColor)
                    + Text(" " + priorityLabel + detailsLabel).foregroundStyle(.secondary))
                    .font(.caption)
                    .accessibilityLabel("\(priorityLabel) priority" + detailsLabel.replacingOccurrences(of: " · ", with: ", "))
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

    private var detailsLabel: String {
        var details = " · \(task.durationMinutes) min"
        if let start = task.scheduledStart {
            details += " · " + start.formatted(date: .omitted, time: .shortened)
        }
        return details
    }

    private var priorityColor: Color {
        switch task.priority {
        case .high: .red
        case .medium: .orange
        case .low: .blue
        }
    }
}
