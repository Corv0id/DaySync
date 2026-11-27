import Foundation
import Testing
@testable import DaySyncCore

struct StreaksTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: d))!
    }

    private func done(_ d: Int, isDone: Bool = true) -> TaskSnapshot {
        TaskSnapshot(title: "Task \(d)", priority: .medium, day: day(d), durationMinutes: 30, isDone: isDone)
    }

    private func streak(_ tasks: [TaskSnapshot], today: Int) -> StreakResult {
        Streaks.compute(tasks: tasks, today: calendar.date(byAdding: .hour, value: 15, to: day(today))!, calendar: calendar)
    }

    @Test func noTasksGiveNoStreak() {
        #expect(streak([], today: 20) == StreakResult(current: 0, best: 0, doneToday: false))
    }

    @Test func consecutiveDaysEndingTodayCount() {
        let result = streak([done(18), done(19), done(20)], today: 20)
        #expect(result == StreakResult(current: 3, best: 3, doneToday: true))
    }

    @Test func todayWithoutACompletedTaskDoesNotBreakTheStreak() {
        let result = streak([done(18), done(19), done(20, isDone: false)], today: 20)
        #expect(result == StreakResult(current: 2, best: 2, doneToday: false))
    }

    @Test func aMissedDayBreaksTheStreakButKeepsTheBest() {
        // 14-17 is a run of 4, 18 is missing, 19-20 is the current run of 2.
        let result = streak([done(14), done(15), done(16), done(17), done(19), done(20)], today: 20)
        #expect(result == StreakResult(current: 2, best: 4, doneToday: true))
    }

    @Test func lastCompletionBeforeYesterdayMeansNoCurrentStreak() {
        let result = streak([done(15), done(16)], today: 20)
        #expect(result == StreakResult(current: 0, best: 2, doneToday: false))
    }

    @Test func severalTasksOnOneDayCountOnce() {
        let result = streak([done(19), done(19), done(20), done(20), done(20)], today: 20)
        #expect(result.current == 2)
    }

    @Test func tasksInTheFutureAreIgnored() {
        let result = streak([done(20), done(21), done(22)], today: 20)
        #expect(result == StreakResult(current: 1, best: 1, doneToday: true))
    }

    @Test func notDoneTasksNeverCount() {
        #expect(streak([done(19, isDone: false), done(20, isDone: false)], today: 20).best == 0)
    }

    @Test func streakCrossesTheMonthBoundary() {
        let dec = { (d: Int) in TaskSnapshot(title: "Dec", priority: .low, day: calendar.date(from: DateComponents(year: 2026, month: 12, day: d))!, durationMinutes: 30, isDone: true) }
        let nov30 = TaskSnapshot(title: "Nov", priority: .low, day: day(30), durationMinutes: 30, isDone: true)
        let result = Streaks.compute(tasks: [nov30, dec(1), dec(2)], today: calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 9))!, calendar: calendar)
        #expect(result.current == 3)
    }
}
