import Foundation
import Testing
@testable import DaySyncCore

struct SleepValidatorTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    @Test func tooShortSleepIsRejected() throws {
        let bed = date(2026, 11, 20, 23, 30)
        let wake = date(2026, 11, 21, 0, 0)
        let now = date(2026, 11, 21, 9, 0)
        #expect(throws: ValidationError.sleepTooShort(minHours: 1)) {
            try SleepValidator.validate(bedtime: bed, wakeTime: wake, now: now, existingWakeDays: [], calendar: calendar)
        }
    }

    @Test func validNightIsAccepted() throws {
        let bed = date(2026, 11, 20, 23, 0)
        let wake = date(2026, 11, 21, 7, 0)
        let now = date(2026, 11, 21, 9, 0)
        let record = try SleepValidator.validate(bedtime: bed, wakeTime: wake, now: now, existingWakeDays: [], calendar: calendar)
        #expect(record == SleepRecord(bedtime: bed, wakeTime: wake))
        #expect(SleepMath.durationHours(record) == 8)
    }

    @Test func sleepLimitsAreInclusive() throws {
        let now = date(2026, 11, 22, 12, 0)
        let oneHour = try SleepValidator.validate(bedtime: date(2026, 11, 21, 6, 0), wakeTime: date(2026, 11, 21, 7, 0),
                                                  now: now, existingWakeDays: [], calendar: calendar)
        #expect(SleepMath.durationHours(oneHour) == 1)
        let sixteenHours = try SleepValidator.validate(bedtime: date(2026, 11, 21, 18, 0), wakeTime: date(2026, 11, 22, 10, 0),
                                                       now: now, existingWakeDays: [], calendar: calendar)
        #expect(SleepMath.durationHours(sixteenHours) == 16)
    }

    @Test func wakeExactlyNowIsAccepted() throws {
        let wake = date(2026, 11, 21, 7, 0)
        let record = try SleepValidator.validate(bedtime: date(2026, 11, 20, 23, 0), wakeTime: wake, now: wake,
                                                 existingWakeDays: [], calendar: calendar)
        #expect(record.wakeTime == wake)
    }

    @Test func wakeInFutureIsRejected() throws {
        let bed = date(2026, 11, 20, 23, 0)
        let wake = date(2026, 11, 21, 7, 0)
        let now = date(2026, 11, 21, 5, 0)
        #expect(throws: ValidationError.sleepInFuture) {
            try SleepValidator.validate(bedtime: bed, wakeTime: wake, now: now, existingWakeDays: [], calendar: calendar)
        }
    }

    @Test func tooLongSleepIsRejected() throws {
        let bed = date(2026, 11, 20, 15, 0)
        let wake = date(2026, 11, 21, 8, 0)
        let now = date(2026, 11, 21, 12, 0)
        #expect(throws: ValidationError.sleepTooLong(maxHours: 16)) {
            try SleepValidator.validate(bedtime: bed, wakeTime: wake, now: now, existingWakeDays: [], calendar: calendar)
        }
    }

    @Test func duplicateNightIsRejected() throws {
        let bed = date(2026, 11, 20, 23, 0)
        let wake = date(2026, 11, 21, 7, 0)
        let now = date(2026, 11, 21, 9, 0)
        let existing = [calendar.startOfDay(for: wake)]
        #expect(throws: ValidationError.duplicateNight) {
            try SleepValidator.validate(bedtime: bed, wakeTime: wake, now: now, existingWakeDays: existing, calendar: calendar)
        }
    }

    @Test func midnightIsNormalized() throws {
        let bed = date(2026, 11, 20, 23, 0)
        let wake = date(2026, 11, 20, 7, 0)
        let normalized = SleepMath.normalizedRecord(bedtime: bed, wakeTime: wake, calendar: calendar)
        #expect(normalized.wakeTime == date(2026, 11, 21, 7, 0))
        #expect(SleepMath.durationHours(normalized) == 8)
    }

    @Test func normalWakeIsUnchanged() throws {
        let bed = date(2026, 11, 20, 23, 0)
        let wake = date(2026, 11, 21, 7, 0)
        let normalized = SleepMath.normalizedRecord(bedtime: bed, wakeTime: wake, calendar: calendar)
        #expect(normalized.wakeTime == wake)
    }
}
