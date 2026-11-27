import Foundation
import Testing
@testable import DaySyncCore

struct WeeklyStatsTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func task(_ d: Date, done: Bool = false) -> TaskSnapshot {
        TaskSnapshot(title: "t", priority: .medium, day: d, durationMinutes: 30, isDone: done)
    }

    private func session(_ d: Date, _ minutes: Int, completed: Bool = true) -> FocusSnapshot {
        FocusSnapshot(start: d, end: d, plannedMinutes: minutes, actualMinutes: minutes, completed: completed)
    }

    private func record(bed: Date, wake: Date) -> SleepRecord {
        SleepRecord(bedtime: bed, wakeTime: wake)
    }

    @Test func dayIndexIsMondayFirst() {
        #expect(WeeklyStats.dayIndex(of: date(2026, 11, 16), calendar: calendar) == 0)   // Monday
        #expect(WeeklyStats.dayIndex(of: date(2026, 11, 20), calendar: calendar) == 4)   // Friday
        #expect(WeeklyStats.dayIndex(of: date(2026, 11, 22, 23, 0), calendar: calendar) == 6)  // Sunday
    }

    @Test func weekStartsOnMonday() {
        let friday = WeeklyStats.compute(tasks: [], sessions: [], sleep: [],
                                         reference: date(2026, 11, 20, 12, 0), calendar: calendar)
        #expect(friday.weekStart == date(2026, 11, 16))

        let sunday = WeeklyStats.compute(tasks: [], sessions: [], sleep: [],
                                        reference: date(2026, 11, 22, 23, 0), calendar: calendar)
        #expect(sunday.weekStart == date(2026, 11, 16))

        let monday = WeeklyStats.compute(tasks: [], sessions: [], sleep: [],
                                        reference: date(2026, 11, 16), calendar: calendar)
        #expect(monday.weekStart == date(2026, 11, 16))
    }

    @Test func fixedWeekFixture() {
        let reference = date(2026, 11, 20, 12, 0)
        let tasks = [
            task(date(2026, 11, 16), done: true),
            task(date(2026, 11, 17), done: true),
            task(date(2026, 11, 18), done: true),
            task(date(2026, 11, 19)),
            task(date(2026, 11, 23)), // next Monday, excluded
        ]
        let sessions = [
            session(date(2026, 11, 16, 9, 0), 25),    // Monday
            session(date(2026, 11, 16, 14, 0), 25),   // Monday
            session(date(2026, 11, 18, 9, 0), 10, completed: false), // Wednesday
            session(date(2026, 11, 22, 9, 0), 50),    // Sunday
            session(date(2026, 11, 15, 9, 0), 1),     // previous Sunday, excluded
        ]
        let summary = WeeklyStats.compute(tasks: tasks, sessions: sessions, sleep: [],
                                          reference: reference, calendar: calendar)
        #expect(summary.tasksPlanned == 4)
        #expect(summary.tasksCompleted == 3)
        #expect(summary.completionRate == 0.75)
        #expect(summary.focusMinutes == 110)
        #expect(summary.focusMinutesByDay == [50, 0, 10, 0, 0, 0, 50])
    }

    @Test func sleepAverageAndRegularity() {
        let reference = date(2026, 11, 20, 12, 0)
        let sleep = [
            record(bed: date(2026, 11, 16, 23, 0), wake: date(2026, 11, 17, 7, 0)),  // 8h
            record(bed: date(2026, 11, 17, 23, 0), wake: date(2026, 11, 18, 6, 0)),  // 7h
            record(bed: date(2026, 11, 18, 23, 0), wake: date(2026, 11, 19, 5, 0)),  // 6h
            record(bed: date(2026, 11, 14, 23, 0), wake: date(2026, 11, 15, 7, 0)),  // wake on 2026-11-15, excluded
        ]
        let summary = WeeklyStats.compute(tasks: [], sessions: [], sleep: sleep,
                                          reference: reference, calendar: calendar)
        #expect(abs(summary.averageSleepHours! - 7) < 0.001)
        #expect(summary.regularity != nil)
    }

    @Test func emptyWeek() {
        let reference = date(2026, 11, 20, 12, 0)
        let summary = WeeklyStats.compute(tasks: [], sessions: [], sleep: [],
                                          reference: reference, calendar: calendar)
        #expect(summary.tasksPlanned == 0)
        #expect(summary.completionRate == 0)
        #expect(summary.focusMinutes == 0)
        #expect(summary.focusMinutesByDay == [0, 0, 0, 0, 0, 0, 0])
        #expect(summary.averageSleepHours == nil)
        #expect(summary.regularity == nil)
    }
}
