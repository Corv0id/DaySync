import Foundation
import SwiftData

@Model
final class DailyGoal {
    /// Start of the day; one goal per day.
    @Attribute(.unique) var day: Date
    /// Number of tasks to complete, 1...20 (checked by TaskValidator.validateGoal).
    var targetTasks: Int

    init(day: Date, targetTasks: Int) {
        self.day = day
        self.targetTasks = targetTasks
    }
}
