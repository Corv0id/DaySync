import Foundation
import Testing
@testable import DaySyncCore

struct SleepSampleGrouperTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: d, hour: h, minute: m))!
    }

    private func segment(_ d1: Int, _ h1: Int, _ m1: Int, _ d2: Int, _ h2: Int, _ m2: Int) -> DateInterval {
        DateInterval(start: date(d1, h1, m1), end: date(d2, h2, m2))
    }

    @Test func shortAwakeningsStayInOneNight() {
        let nights = SleepSampleGrouper.nights(from: [
            segment(21, 2, 20, 21, 6, 50),          // given out of order on purpose
            segment(20, 23, 10, 21, 2, 0),
        ])
        #expect(nights == [SleepRecord(bedtime: date(20, 23, 10), wakeTime: date(21, 6, 50))])
    }

    @Test func aGapOfAnHourOrMoreStartsANewNight() {
        let nights = SleepSampleGrouper.nights(from: [
            segment(20, 23, 0, 21, 7, 0),
            segment(21, 8, 0, 21, 8, 30),           // exactly 60 min later: separate (a nap)
            segment(21, 23, 30, 22, 7, 15),
        ])
        #expect(nights.count == 3)
        #expect(nights[2] == SleepRecord(bedtime: date(21, 23, 30), wakeTime: date(22, 7, 15)))
    }

    @Test func overlappingSegmentsKeepTheLatestEnd() {
        let nights = SleepSampleGrouper.nights(from: [
            segment(20, 23, 0, 21, 6, 0),
            segment(21, 1, 0, 21, 3, 0),            // inside the first one
        ])
        #expect(nights == [SleepRecord(bedtime: date(20, 23, 0), wakeTime: date(21, 6, 0))])
    }

    @Test func noSegmentsGiveNoNights() {
        #expect(SleepSampleGrouper.nights(from: []).isEmpty)
    }
}
