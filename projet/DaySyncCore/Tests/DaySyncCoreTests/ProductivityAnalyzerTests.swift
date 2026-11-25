import Foundation
import Testing
@testable import DaySyncCore

struct ProductivityAnalyzerTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private var now: Date { date(2026, 11, 20, 12, 0) }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func session(_ d: Date, _ minutes: Int, completed: Bool = true) -> FocusSnapshot {
        FocusSnapshot(start: d, end: d, plannedMinutes: minutes, actualMinutes: minutes, completed: completed)
    }

    private func task(_ d: Date) -> TaskSnapshot {
        TaskSnapshot(title: "t", priority: .medium, day: d, durationMinutes: 30, completedAt: d)
    }

    private func score(_ period: DayPeriod, _ scores: [PeriodScore]) -> Double? {
        scores.first { $0.period == period }?.score
    }

    @Test func scoreCombinesFocusAndTasks() {
        let sessions = [session(date(2026, 11, 20, 8, 0), 25), session(date(2026, 11, 19, 9, 0), 25)]
        let tasks = [task(date(2026, 11, 20, 9, 0))]
        let scores = ProductivityAnalyzer.periodScores(tasks: tasks, sessions: sessions, now: now, calendar: calendar)
        #expect(score(.morning, scores) == 65) // 2*25 focus + 15*1 task
    }

    @Test func abandonedSessionsDoNotCount() {
        let sessions = [session(date(2026, 11, 20, 8, 0), 40, completed: false)]
        let scores = ProductivityAnalyzer.periodScores(tasks: [], sessions: sessions, now: now, calendar: calendar)
        #expect(score(.morning, scores) == 0)
    }

    @Test func oldDataIsIgnored() {
        // 2026-11-01 is 19 days before now, outside the 14-day window.
        let sessions = [session(date(2026, 11, 1, 8, 0), 30)]
        let tasks = [task(date(2026, 11, 1, 9, 0))]
        let scores = ProductivityAnalyzer.periodScores(tasks: tasks, sessions: sessions, now: now, calendar: calendar)
        #expect(scores.allSatisfy { $0.score == 0 })
    }

    @Test func periodBoundaries() {
        #expect(DayPeriod.of(date(2026, 11, 20, 5, 59), calendar: calendar) == .night)
        #expect(DayPeriod.of(date(2026, 11, 20, 6, 0), calendar: calendar) == .morning)
        #expect(DayPeriod.of(date(2026, 11, 20, 12, 0), calendar: calendar) == .afternoon)
        #expect(DayPeriod.of(date(2026, 11, 20, 18, 0), calendar: calendar) == .evening)
    }

    @Test func sharesSumToOneAndAreSorted() {
        let sessions = [
            session(date(2026, 11, 19, 8, 0), 100),   // morning
            session(date(2026, 11, 19, 14, 0), 50),   // afternoon
            session(date(2026, 11, 19, 20, 0), 25),   // evening
            session(date(2026, 11, 19, 2, 0), 10),    // night
        ]
        let scores = ProductivityAnalyzer.periodScores(tasks: [], sessions: sessions, now: now, calendar: calendar)
        let shares = scores.map(\.share)
        #expect(abs(shares.reduce(0, +) - 1) < 0.0001)
        let scoresList = scores.map(\.score)
        #expect(scoresList == scoresList.sorted(by: >))
    }

    @Test func bestPeriodNeedsThreeCompletedSessions() {
        let two = [session(date(2026, 11, 18, 8, 0), 30), session(date(2026, 11, 19, 8, 0), 30)]
        #expect(ProductivityAnalyzer.bestPeriod(tasks: [], sessions: two, now: now, calendar: calendar) == nil)

        let three = two + [session(date(2026, 11, 20, 8, 0), 30)]
        #expect(ProductivityAnalyzer.bestPeriod(tasks: [], sessions: three, now: now, calendar: calendar) == .morning)
    }

    @Test func bestPeriodNeedsShareAtLeast35Percent() {
        // Four equal periods: best share is 0.25, below the 0.35 threshold.
        let sessions = [
            session(date(2026, 11, 18, 8, 0), 30),
            session(date(2026, 11, 18, 14, 0), 30),
            session(date(2026, 11, 18, 20, 0), 30),
            session(date(2026, 11, 18, 2, 0), 30),
        ]
        #expect(ProductivityAnalyzer.bestPeriod(tasks: [], sessions: sessions, now: now, calendar: calendar) == nil)
    }

    @Test func emptyInputGivesNoBestPeriod() {
        #expect(ProductivityAnalyzer.bestPeriod(tasks: [], sessions: [], now: now, calendar: calendar) == nil)
        let scores = ProductivityAnalyzer.periodScores(tasks: [], sessions: [], now: now, calendar: calendar)
        #expect(scores.count == 4)
        #expect(scores.allSatisfy { $0.share == 0 })
    }
}
