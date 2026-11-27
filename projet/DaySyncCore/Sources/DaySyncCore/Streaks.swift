import Foundation

public struct StreakResult: Equatable, Sendable {
    /// Days in a row ending today (or yesterday while today has no completed task yet).
    public var current: Int
    /// The longest run of days in a row, ever.
    public var best: Int
    /// True when a task was already completed today.
    public var doneToday: Bool

    public init(current: Int, best: Int, doneToday: Bool) {
        self.current = current
        self.best = best
        self.doneToday = doneToday
    }
}

public enum Streaks {
    /// A day counts when at least one task planned for that day is done. Days after today are ignored.
    /// Today without a completed task does not break the streak yet: the day is not over.
    public static func compute(tasks: [TaskSnapshot], today: Date, calendar: Calendar) -> StreakResult {
        let todayStart = calendar.startOfDay(for: today)
        let days = Set(tasks.filter(\.isDone).map { calendar.startOfDay(for: $0.day) }.filter { $0 <= todayStart })

        func previous(_ day: Date) -> Date { calendar.date(byAdding: .day, value: -1, to: day)! }

        var best = 0
        for day in days where !days.contains(previous(day)) {   // the first day of each run
            var length = 1
            var next = calendar.date(byAdding: .day, value: 1, to: day)!
            while days.contains(next) {
                length += 1
                next = calendar.date(byAdding: .day, value: 1, to: next)!
            }
            best = max(best, length)
        }

        let doneToday = days.contains(todayStart)
        var cursor = doneToday ? todayStart : previous(todayStart)
        var current = 0
        while days.contains(cursor) {
            current += 1
            cursor = previous(cursor)
        }
        return StreakResult(current: current, best: best, doneToday: doneToday)
    }
}
