import Foundation

public enum SleepMath {
    /// If wakeTime <= bedtime, wake is assumed to be the next day: add 1 day to wakeTime.
    public static func normalizedRecord(bedtime: Date, wakeTime: Date, calendar: Calendar) -> SleepRecord {
        let wake: Date
        if wakeTime <= bedtime, let next = calendar.date(byAdding: .day, value: 1, to: wakeTime) {
            wake = next
        } else {
            wake = wakeTime
        }
        return SleepRecord(bedtime: bedtime, wakeTime: wake)
    }

    /// (wakeTime - bedtime) in hours.
    public static func durationHours(_ r: SleepRecord) -> Double {
        r.wakeTime.timeIntervalSince(r.bedtime) / 3600
    }
}

public enum SleepValidator {
    /// existingWakeDays: startOfDay of wakeTime for already-saved records.
    public static func validate(bedtime: Date, wakeTime: Date, now: Date,
                                existingWakeDays: [Date], calendar: Calendar) throws -> SleepRecord {
        let record = SleepMath.normalizedRecord(bedtime: bedtime, wakeTime: wakeTime, calendar: calendar)
        if record.wakeTime > now {
            throw ValidationError.sleepInFuture
        }
        let hours = SleepMath.durationHours(record)
        if hours < 1 {
            throw ValidationError.sleepTooShort(minHours: 1)
        }
        if hours > 16 {
            throw ValidationError.sleepTooLong(maxHours: 16)
        }
        if existingWakeDays.contains(calendar.startOfDay(for: record.wakeTime)) {
            throw ValidationError.duplicateNight
        }
        return record
    }
}
