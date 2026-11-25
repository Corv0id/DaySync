import Foundation
import SwiftData
import DaySyncCore

@Model
final class FocusSession {
    var id: UUID = UUID()
    var start: Date
    var end: Date
    var plannedMinutes: Int
    var actualMinutes: Int
    var completed: Bool
    var breaksTaken: Int
    var breaksSkipped: Int
    /// Optional link to the TaskItem the user focused on.
    var taskID: UUID?

    init(start: Date, end: Date, plannedMinutes: Int, actualMinutes: Int, completed: Bool,
         breaksTaken: Int = 0, breaksSkipped: Int = 0, taskID: UUID? = nil) {
        self.start = start
        self.end = end
        self.plannedMinutes = plannedMinutes
        self.actualMinutes = actualMinutes
        self.completed = completed
        self.breaksTaken = breaksTaken
        self.breaksSkipped = breaksSkipped
        self.taskID = taskID
    }

    var snapshot: FocusSnapshot {
        FocusSnapshot(start: start, end: end, plannedMinutes: plannedMinutes, actualMinutes: actualMinutes,
                      completed: completed, breaksTaken: breaksTaken, breaksSkipped: breaksSkipped)
    }
}
