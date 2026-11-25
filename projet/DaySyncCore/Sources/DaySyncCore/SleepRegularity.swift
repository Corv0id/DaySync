import Foundation

public struct RegularityResult: Equatable, Sendable {
    public var score: Int
    public var label: String
    public var averageBedtimeMinutesAfter18: Double
    public var averageWakeMinutes: Double
    public var averageDurationHours: Double
    public var bedDeviationMinutes: Double

    public init(
        score: Int,
        label: String,
        averageBedtimeMinutesAfter18: Double,
        averageWakeMinutes: Double,
        averageDurationHours: Double,
        bedDeviationMinutes: Double
    ) {
        self.score = score
        self.label = label
        self.averageBedtimeMinutesAfter18 = averageBedtimeMinutesAfter18
        self.averageWakeMinutes = averageWakeMinutes
        self.averageDurationHours = averageDurationHours
        self.bedDeviationMinutes = bedDeviationMinutes
    }
}

public enum SleepRegularity {
    /// Minutes after 18:00, wrapping past midnight (23:30 → 330, 00:30 → 390).
    private static func bedMinutes(_ date: Date, calendar: Calendar) -> Double {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        let m = c.hour! * 60 + c.minute!
        return Double((m - 1080 + 1440) % 1440)
    }

    /// Minutes after midnight.
    private static func wakeMinutes(_ date: Date, calendar: Calendar) -> Double {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return Double(c.hour! * 60 + c.minute!)
    }

    private static func mean(_ values: [Double]) -> Double {
        values.reduce(0, +) / Double(values.count)
    }

    private static func meanAbsoluteDeviation(_ values: [Double]) -> Double {
        let m = mean(values)
        return values.map { abs($0 - m) }.reduce(0, +) / Double(values.count)
    }

    public static func evaluate(_ records: [SleepRecord], calendar: Calendar) -> RegularityResult? {
        let kept = records.sorted { $0.wakeTime < $1.wakeTime }.suffix(7)
        guard kept.count >= 3 else { return nil }

        let beds = kept.map { bedMinutes($0.bedtime, calendar: calendar) }
        let wakes = kept.map { wakeMinutes($0.wakeTime, calendar: calendar) }

        let madBed = meanAbsoluteDeviation(beds)
        let madWake = meanAbsoluteDeviation(wakes)
        let deviation = (madBed + madWake) / 2
        let score = max(0, 100 - Int((deviation * 100 / 90).rounded()))

        let label: String
        if score >= 80 { label = "Very regular" }
        else if score >= 50 { label = "Fairly regular" }
        else { label = "Irregular" }

        let durations = kept.map { SleepMath.durationHours($0) }

        return RegularityResult(
            score: score,
            label: label,
            averageBedtimeMinutesAfter18: mean(beds),
            averageWakeMinutes: mean(wakes),
            averageDurationHours: mean(durations),
            bedDeviationMinutes: madBed
        )
    }

    public static func clockString(minutesAfter18: Double) -> String {
        let total = (Int(minutesAfter18.rounded()) + 1080) % 1440
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
