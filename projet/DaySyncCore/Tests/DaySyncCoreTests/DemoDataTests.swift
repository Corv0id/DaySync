import Foundation
import Testing
@testable import DaySyncCore

struct DemoDataTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private var reference: Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: 12, minute: 0))!
    }

    private var demo: DemoDataset { DemoData.make(reference: reference, calendar: calendar) }

    @Test func demoDataRecommendsMorning() {
        let input = RecommendationInput(tasks: demo.tasks, sessions: demo.sessions, sleep: demo.sleep,
                                        now: reference, calendar: calendar)
        let recs = RecommendationEngine.recommend(input)
        let r1 = recs.first { $0.id == "R1" }
        #expect(r1?.title.contains("morning") == true)
        #expect(recs.contains { $0.id == "R4" })
        #expect(!recs.contains { $0.id == "R3" })
    }

    @Test func sizesAndGoal() {
        #expect(demo.tasks.count == 28)
        #expect(demo.sleep.count == 14)
        #expect(demo.sessions.count == 17)
        #expect(demo.goalTarget == 3)

        let today = calendar.startOfDay(for: reference)
        let past = demo.tasks.filter { $0.day < today }
        let doneShare = Double(past.filter(\.isDone).count) / Double(past.count)
        #expect(doneShare >= 0.5 && doneShare <= 0.8)
        #expect(demo.tasks.filter { $0.day == today }.allSatisfy { !$0.isDone })
    }

    @Test func isDeterministic() {
        #expect(DemoData.make(reference: reference, calendar: calendar) == DemoData.make(reference: reference, calendar: calendar))
    }

    @Test func sleepIsFairlyRegularAndValid() throws {
        #expect(SleepRegularity.evaluate(demo.sleep, calendar: calendar)?.label == "Fairly regular")

        var wakeDays: [Date] = []
        for night in demo.sleep {
            let record = try SleepValidator.validate(bedtime: night.bedtime, wakeTime: night.wakeTime, now: reference,
                                                     existingWakeDays: wakeDays, calendar: calendar)
            #expect(record == night)
            wakeDays.append(calendar.startOfDay(for: night.wakeTime))
        }
    }

    @Test func sleepAndFocusAreBeforeToday() {
        let today = calendar.startOfDay(for: reference)
        #expect(demo.sessions.allSatisfy { $0.end < today })
        #expect(demo.sleep.allSatisfy { $0.wakeTime < today })
    }

    @Test func nothingInTheFuture() {
        #expect(demo.tasks.compactMap(\.completedAt).allSatisfy { $0 <= reference })
        #expect(demo.sessions.allSatisfy { $0.end <= reference })
        #expect(demo.sleep.allSatisfy { $0.wakeTime <= reference })
    }

    @Test func titlesAreUniquePerDay() {
        let byDay = Dictionary(grouping: demo.tasks, by: \.day)
        #expect(byDay.values.allSatisfy { Set($0.map(\.title)).count == $0.count })
    }
}
