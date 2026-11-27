import Foundation

public struct WeeklySummary: Equatable, Sendable {
    public var weekStart: Date
    public var tasksPlanned: Int
    public var tasksCompleted: Int
    public var completionRate: Double
    public var focusMinutes: Int
    public var focusMinutesByDay: [Int]
    public var averageSleepHours: Double?
    public var regularity: RegularityResult?

    public init(weekStart: Date, tasksPlanned: Int, tasksCompleted: Int, completionRate: Double,
                focusMinutes: Int, focusMinutesByDay: [Int], averageSleepHours: Double?, regularity: RegularityResult?) {
        self.weekStart = weekStart
        self.tasksPlanned = tasksPlanned
        self.tasksCompleted = tasksCompleted
        self.completionRate = completionRate
        self.focusMinutes = focusMinutes
        self.focusMinutesByDay = focusMinutesByDay
        self.averageSleepHours = averageSleepHours
        self.regularity = regularity
    }
}

public enum WeeklyStats {
    /// Position of `date` in a Monday-first week: Monday = 0 ... Sunday = 6 (Calendar's weekday is Sunday = 1).
    public static func dayIndex(of date: Date, calendar: Calendar) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    /// Week = Monday 00:00 ... next Monday 00:00 containing `reference`.
    public static func compute(tasks: [TaskSnapshot], sessions: [FocusSnapshot], sleep: [SleepRecord],
                               reference: Date, calendar: Calendar) -> WeeklySummary {
        var mondayCalendar = calendar
        mondayCalendar.firstWeekday = 2
        let interval = mondayCalendar.dateInterval(of: .weekOfYear, for: reference)!
        let weekStart = interval.start

        // Inclusive of start, exclusive of end.
        func inWeek(_ d: Date) -> Bool { weekStart <= d && d < interval.end }

        let weekTasks = tasks.filter { inWeek($0.day) }
        let tasksPlanned = weekTasks.count
        let tasksCompleted = weekTasks.filter(\.isDone).count
        let completionRate = tasksPlanned == 0 ? 0 : Double(tasksCompleted) / Double(tasksPlanned)

        let weekSessions = sessions.filter { inWeek($0.start) }
        let focusMinutes = weekSessions.reduce(0) { $0 + $1.actualMinutes }

        var focusMinutesByDay = Array(repeating: 0, count: 7)
        for s in weekSessions {
            let day = mondayCalendar.startOfDay(for: s.start)
            let i = mondayCalendar.dateComponents([.day], from: weekStart, to: day).day!
            if (0..<7).contains(i) { focusMinutesByDay[i] += s.actualMinutes }
        }

        let weekSleep = sleep.filter { inWeek($0.wakeTime) }
        let averageSleepHours: Double? = weekSleep.isEmpty
            ? nil
            : weekSleep.map(SleepMath.durationHours).reduce(0, +) / Double(weekSleep.count)
        let regularity = SleepRegularity.evaluate(weekSleep, calendar: calendar)

        return WeeklySummary(weekStart: weekStart, tasksPlanned: tasksPlanned, tasksCompleted: tasksCompleted,
                             completionRate: completionRate, focusMinutes: focusMinutes,
                             focusMinutesByDay: focusMinutesByDay, averageSleepHours: averageSleepHours,
                             regularity: regularity)
    }
}
