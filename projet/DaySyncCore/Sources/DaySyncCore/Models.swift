import Foundation

public enum Priority: Int, Codable, CaseIterable, Comparable, Sendable {
    case low = 0, medium = 1, high = 2

    public static func < (a: Priority, b: Priority) -> Bool { a.rawValue < b.rawValue }
}

/// User input from the task form, before validation.
public struct TaskDraft: Equatable, Sendable {
    public var title: String
    public var priority: Priority
    public var day: Date
    public var scheduledStart: Date?
    public var durationMinutes: Int

    public init(title: String, priority: Priority, day: Date, scheduledStart: Date? = nil, durationMinutes: Int) {
        self.title = title
        self.priority = priority
        self.day = day
        self.scheduledStart = scheduledStart
        self.durationMinutes = durationMinutes
    }
}

public struct TaskSnapshot: Equatable, Sendable, Identifiable {
    public var id: UUID
    public var title: String
    public var priority: Priority
    public var day: Date
    public var scheduledStart: Date?
    public var durationMinutes: Int
    public var isDone: Bool
    public var completedAt: Date?

    public init(id: UUID = UUID(), title: String, priority: Priority, day: Date, scheduledStart: Date? = nil,
                durationMinutes: Int, isDone: Bool = false, completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.priority = priority
        self.day = day
        self.scheduledStart = scheduledStart
        self.durationMinutes = durationMinutes
        self.isDone = isDone
        self.completedAt = completedAt
    }
}

public struct SleepRecord: Equatable, Sendable {
    public var bedtime: Date
    /// Strictly after bedtime; may fall on the next calendar day.
    public var wakeTime: Date

    public init(bedtime: Date, wakeTime: Date) {
        self.bedtime = bedtime
        self.wakeTime = wakeTime
    }
}

public struct FocusSnapshot: Equatable, Sendable {
    public var start: Date
    public var end: Date
    public var plannedMinutes: Int
    public var actualMinutes: Int
    /// false means the session was reset before its end.
    public var completed: Bool
    public var breaksTaken: Int
    public var breaksSkipped: Int

    public init(start: Date, end: Date, plannedMinutes: Int, actualMinutes: Int, completed: Bool,
                breaksTaken: Int = 0, breaksSkipped: Int = 0) {
        self.start = start
        self.end = end
        self.plannedMinutes = plannedMinutes
        self.actualMinutes = actualMinutes
        self.completed = completed
        self.breaksTaken = breaksTaken
        self.breaksSkipped = breaksSkipped
    }
}

public enum ValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong(max: Int)
    case duplicateTitle
    case durationOutOfRange(min: Int, max: Int)
    case sleepTooShort(minHours: Int)
    case sleepTooLong(maxHours: Int)
    case sleepInFuture
    case duplicateNight
    case goalOutOfRange(min: Int, max: Int)
    case focusLengthOutOfRange(min: Int, max: Int)
    case breakLengthOutOfRange(min: Int, max: Int)

    /// The text shown under the form field. Views never build error text themselves.
    public var message: String {
        switch self {
        case .emptyTitle:
            "Title can't be empty."
        case .titleTooLong(let max):
            "Title must be \(max) characters or fewer."
        case .duplicateTitle:
            "A task with this title already exists on this day."
        case .durationOutOfRange(let min, let max):
            "Duration must be between \(min) and \(max) minutes."
        case .sleepTooShort(let minHours):
            "Sleep must last at least \(minHours) hour."
        case .sleepTooLong(let maxHours):
            "Sleep can't last more than \(maxHours) hours."
        case .sleepInFuture:
            "Wake-up time can't be in the future."
        case .duplicateNight:
            "A night ending on this day is already recorded."
        case .goalOutOfRange(let min, let max):
            "Daily goal must be between \(min) and \(max) tasks."
        case .focusLengthOutOfRange(let min, let max):
            "Focus length must be between \(min) and \(max) minutes."
        case .breakLengthOutOfRange(let min, let max):
            "Break length must be between \(min) and \(max) minutes."
        }
    }
}
