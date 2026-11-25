import Foundation
import Testing
@testable import DaySyncCore

struct RecommendationEngineTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private var now: Date { date(2026, 11, 20, 12, 0) }

    private func recommend(tasks: [TaskSnapshot] = [], sessions: [FocusSnapshot] = [], sleep: [SleepRecord] = []) -> [Recommendation] {
        RecommendationEngine.recommend(RecommendationInput(tasks: tasks, sessions: sessions, sleep: sleep, now: now, calendar: calendar))
    }

    private func rule(_ id: String, in recs: [Recommendation]) -> Recommendation? {
        recs.first { $0.id == id }
    }

    // MARK: Fixtures

    private func session(day: Int, hour: Int, minutes: Int = 25, completed: Bool = true,
                         taken: Int = 0, skipped: Int = 0) -> FocusSnapshot {
        let start = date(2026, 11, day, hour, 0)
        return FocusSnapshot(start: start, end: start.addingTimeInterval(Double(minutes) * 60),
                             plannedMinutes: 25, actualMinutes: minutes, completed: completed,
                             breaksTaken: taken, breaksSkipped: skipped)
    }

    private func morningSessions(_ count: Int) -> [FocusSnapshot] {
        (0..<count).map { session(day: 19 - $0, hour: 9) }
    }

    /// Nights waking on 2026-11-(20 - i), each `hours` long, going to bed at `bedHour`:`bedMinute` the evening before.
    private func nights(_ count: Int, hours: Double, bedHour: Int = 23, bedMinute: Int = 0) -> [SleepRecord] {
        (0..<count).map { i in
            let bed = date(2026, 11, 19 - i, bedHour, bedMinute)
            return SleepRecord(bedtime: bed, wakeTime: bed.addingTimeInterval(hours * 3600))
        }
    }

    private func todayTask(_ priority: Priority, minutes: Int = 30, done: Bool = false) -> TaskSnapshot {
        TaskSnapshot(title: "t", priority: priority, day: date(2026, 11, 20), durationMinutes: minutes, isDone: done)
    }

    // MARK: R1 best period

    @Test func r1FiresForMorning() throws {
        let r1 = try #require(rule("R1", in: recommend(sessions: morningSessions(3))))
        #expect(r1.category == .work)
        #expect(r1.priority == 2)
        #expect(r1.title == "Plan deep work in the morning")
        #expect(r1.message.contains("06:00 and 12:00"))
        #expect(r1.reason.contains("100%"))
    }

    @Test func r1DoesNotFireWithTwoSessions() {
        #expect(rule("R1", in: recommend(sessions: morningSessions(2))) == nil)
    }

    // MARK: R2 short sleep

    @Test func r2FiresBelowSevenHours() throws {
        let r2 = try #require(rule("R2", in: recommend(sleep: nights(3, hours: 6 + 40.0 / 60))))
        #expect(r2.category == .rest)
        #expect(r2.priority == 1)
        #expect(r2.reason.contains("6 h 40"))
    }

    @Test func r2DoesNotFireAtExactlySevenHours() {
        #expect(rule("R2", in: recommend(sleep: nights(3, hours: 7))) == nil)
    }

    @Test func r2NeedsThreeNights() {
        #expect(rule("R2", in: recommend(sleep: nights(2, hours: 5))) == nil)
    }

    // MARK: R3 irregular sleep

    @Test func r3FiresWhenIrregular() throws {
        // Bedtimes 21:00, 01:00, 23:00 and wakes 05:00, 11:00, 07:00: far apart → score < 50.
        let sleep = [
            SleepRecord(bedtime: date(2026, 11, 17, 21, 0), wakeTime: date(2026, 11, 18, 5, 0)),
            SleepRecord(bedtime: date(2026, 11, 19, 1, 0), wakeTime: date(2026, 11, 19, 11, 0)),
            SleepRecord(bedtime: date(2026, 11, 19, 23, 0), wakeTime: date(2026, 11, 20, 7, 0)),
        ]
        let regularity = try #require(SleepRegularity.evaluate(sleep, calendar: calendar))
        let r3 = try #require(rule("R3", in: recommend(sleep: sleep)))
        #expect(r3.category == .rest)
        #expect(r3.priority == 1)
        #expect(r3.reason.contains("score \(regularity.score)/100"))
    }

    @Test func r3DoesNotFireWhenRegular() {
        #expect(rule("R3", in: recommend(sleep: nights(5, hours: 8))) == nil)
    }

    // MARK: R4 skipped breaks

    @Test func r4FiresWhenMostBreaksSkipped() throws {
        let sessions = [session(day: 18, hour: 15, taken: 1, skipped: 2), session(day: 19, hour: 15, taken: 0, skipped: 2)]
        let r4 = try #require(rule("R4", in: recommend(sessions: sessions)))
        #expect(r4.category == .breaks)
        #expect(r4.priority == 2)
        #expect(r4.reason.contains("4 of 5"))
    }

    @Test func r4DoesNotFireAtHalf() {
        let sessions = [session(day: 19, hour: 15, taken: 2, skipped: 2)]
        #expect(rule("R4", in: recommend(sessions: sessions)) == nil)
    }

    @Test func r4NeedsFourBreakOpportunities() {
        let sessions = [session(day: 19, hour: 15, taken: 0, skipped: 3)]
        #expect(rule("R4", in: recommend(sessions: sessions)) == nil)
    }

    // MARK: R5 overloaded day

    @Test func r5FiresWithFourHighPriorityTasks() throws {
        let tasks = (0..<4).map { _ in todayTask(.high) }
        let r5 = try #require(rule("R5", in: recommend(tasks: tasks)))
        #expect(r5.category == .work)
        #expect(r5.priority == 1)
        #expect(r5.reason.contains("4 high-priority tasks"))
    }

    @Test func r5FiresWhenOver480Minutes() {
        let tasks = [todayTask(.low, minutes: 300), todayTask(.low, minutes: 181)]
        #expect(rule("R5", in: recommend(tasks: tasks)) != nil)
    }

    @Test func r5DoesNotFireAtThreeHighAnd480Minutes() {
        let tasks = (0..<3).map { _ in todayTask(.high, minutes: 160) }
        #expect(rule("R5", in: recommend(tasks: tasks)) == nil)
    }

    @Test func r5IgnoresDoneTasksAndOtherDays() {
        var tasks = (0..<4).map { _ in todayTask(.high, done: true) }
        tasks += (0..<4).map { _ in TaskSnapshot(title: "t", priority: .high, day: date(2026, 11, 21), durationMinutes: 30) }
        #expect(rule("R5", in: recommend(tasks: tasks)) == nil)
    }

    // MARK: R6 late focus

    @Test func r6FiresWithThreeLateSessions() throws {
        // Usual bedtime 23:00; sessions ending at 22:25 on three recent days.
        let late = (0..<3).map { session(day: 19 - $0, hour: 22) }
        let r6 = try #require(rule("R6", in: recommend(sessions: late, sleep: nights(3, hours: 8))))
        #expect(r6.category == .rest)
        #expect(r6.priority == 2)
        #expect(r6.message.contains("22:00"))
        #expect(r6.reason.hasPrefix("3 focus sessions"))
    }

    @Test func r6DoesNotFireWithTwoLateSessions() {
        let late = (0..<2).map { session(day: 19 - $0, hour: 22) }
        #expect(rule("R6", in: recommend(sessions: late, sleep: nights(3, hours: 8))) == nil)
    }

    @Test func r6IgnoresSessionsOlderThanSevenDays() {
        let old = (0..<3).map { session(day: 10 - $0, hour: 22) }
        #expect(rule("R6", in: recommend(sessions: old, sleep: nights(3, hours: 8))) == nil)
    }

    // MARK: Fallback and sorting

    @Test func emptyInputGivesOnlyFallback() {
        let recs = recommend()
        #expect(recs.map(\.id) == ["R0"])
        #expect(recs.first?.priority == 3)
    }

    @Test func fallbackAbsentWhenARuleFires() {
        let ids = recommend(sessions: morningSessions(3)).map(\.id)
        #expect(ids.contains("R1"))
        #expect(!ids.contains("R0"))
    }

    @Test func sortedByPriorityThenId() {
        var sessions = morningSessions(3)
        sessions.append(session(day: 18, hour: 9, taken: 0, skipped: 4))
        let recs = recommend(sessions: sessions, sleep: nights(3, hours: 6))
        #expect(recs.map(\.id) == ["R2", "R1", "R4"])
    }
}
