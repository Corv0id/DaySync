import Foundation
import Testing
@testable import DaySyncCore

struct SleepRegularityTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func record(bed: Date, wake: Date) -> SleepRecord {
        SleepRecord(bedtime: bed, wakeTime: wake)
    }

    @Test func crossMidnightScore() throws {
        let records = [
            record(bed: date(2026, 11, 17, 23, 0), wake: date(2026, 11, 18, 7, 0)),
            record(bed: date(2026, 11, 18, 23, 30), wake: date(2026, 11, 19, 7, 0)),
            record(bed: date(2026, 11, 20, 0, 0), wake: date(2026, 11, 20, 7, 30)),
        ]
        let result = SleepRegularity.evaluate(records, calendar: calendar)
        #expect(result != nil)
        #expect(result?.score == 81)
        #expect(result?.label == "Very regular")
        #expect(SleepRegularity.clockString(minutesAfter18: result!.averageBedtimeMinutesAfter18) == "23:30")
    }

    @Test func fewerThanThreeRecordsGivesNil() throws {
        let records = [
            record(bed: date(2026, 11, 17, 23, 0), wake: date(2026, 11, 18, 7, 0)),
            record(bed: date(2026, 11, 18, 23, 30), wake: date(2026, 11, 19, 7, 0)),
        ]
        #expect(SleepRegularity.evaluate(records, calendar: calendar) == nil)
    }

    @Test func onlyLastSevenRecordsAreUsed() throws {
        // Oldest (by wakeTime) is very irregular; the 7 newest are identical.
        let irregular = record(bed: date(2026, 11, 10, 16, 0), wake: date(2026, 11, 11, 2, 0))
        let regular = (0..<7).map { i in
            record(bed: date(2026, 11, 11 + i, 23, 0), wake: date(2026, 11, 12 + i, 7, 0))
        }
        let records = [irregular] + regular
        let result = SleepRegularity.evaluate(records, calendar: calendar)
        #expect(result?.score == 100)
    }

    @Test func veryIrregularIsLabelledIrregular() throws {
        // Large deviations push the score below 50.
        let records = [
            record(bed: date(2026, 11, 17, 23, 0), wake: date(2026, 11, 18, 6, 0)),
            record(bed: date(2026, 11, 18, 1, 0), wake: date(2026, 11, 18, 11, 0)),
            record(bed: date(2026, 11, 20, 0, 30), wake: date(2026, 11, 20, 14, 0)),
        ]
        let result = SleepRegularity.evaluate(records, calendar: calendar)
        #expect(result != nil)
        #expect(result?.label == "Irregular")
        #expect((result?.score ?? -1) >= 0)
    }

    @Test func clockStringWrapsMidnight() throws {
        #expect(SleepRegularity.clockString(minutesAfter18: 330) == "23:30")
        #expect(SleepRegularity.clockString(minutesAfter18: 390) == "00:30")
        #expect(SleepRegularity.clockString(minutesAfter18: 0) == "18:00")
    }
}
