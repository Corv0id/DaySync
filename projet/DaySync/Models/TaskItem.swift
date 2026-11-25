import Foundation
import SwiftData
import DaySyncCore

@Model
final class TaskItem {
    var id: UUID = UUID()
    var title: String
    var priorityRaw: Int
    /// Start of the day the task is planned for.
    var day: Date
    var scheduledStart: Date?
    var durationMinutes: Int
    var isDone: Bool = false
    var completedAt: Date?
    var createdAt: Date = Date()

    init(id: UUID = UUID(), title: String, priority: Priority, day: Date, scheduledStart: Date? = nil,
         durationMinutes: Int, isDone: Bool = false, completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.priorityRaw = priority.rawValue
        self.day = day
        self.scheduledStart = scheduledStart
        self.durationMinutes = durationMinutes
        self.isDone = isDone
        self.completedAt = completedAt
    }

    var priority: Priority {
        get { Priority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    var snapshot: TaskSnapshot {
        TaskSnapshot(id: id, title: title, priority: priority, day: day, scheduledStart: scheduledStart,
                     durationMinutes: durationMinutes, isDone: isDone, completedAt: completedAt)
    }
}
