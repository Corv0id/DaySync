import SwiftData

/// The one list of persisted models, shared by the app container and the persistence test.
enum DaySyncSchema {
    static let models: [any PersistentModel.Type] = [TaskItem.self, SleepEntry.self, FocusSession.self, DailyGoal.self]
}
