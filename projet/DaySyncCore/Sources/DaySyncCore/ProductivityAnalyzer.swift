import Foundation

public enum DayPeriod: String, CaseIterable, Sendable {
    case morning, afternoon, evening, night

    /// Period from the local hour: 6-12 morning, 12-18 afternoon, 18-24 evening, 0-6 night.
    public static func of(_ date: Date, calendar: Calendar) -> DayPeriod {
        switch calendar.component(.hour, from: date) {
        case 6..<12: return .morning
        case 12..<18: return .afternoon
        case 18..<24: return .evening
        default: return .night
        }
    }
}

public struct PeriodScore: Equatable, Sendable {
    public var period: DayPeriod
    public var score: Double
    public var share: Double

    public init(period: DayPeriod, score: Double, share: Double) {
        self.period = period
        self.score = score
        self.share = share
    }
}

public enum ProductivityAnalyzer {
    /// True when d falls in the last 14 days, inclusive of both ends.
    private static func inWindow(_ d: Date, now: Date, calendar: Calendar) -> Bool {
        let start = calendar.date(byAdding: .day, value: -14, to: now)!
        return start <= d && d <= now
    }

    public static func periodScores(tasks: [TaskSnapshot], sessions: [FocusSnapshot], now: Date, calendar: Calendar) -> [PeriodScore] {
        let completedSessions = sessions.filter { $0.completed && inWindow($0.start, now: now, calendar: calendar) }
        let completedTasks = tasks.filter { $0.completedAt.map { inWindow($0, now: now, calendar: calendar) } ?? false }

        let raw = DayPeriod.allCases.map { period -> (period: DayPeriod, score: Double) in
            let focus = completedSessions
                .filter { DayPeriod.of($0.start, calendar: calendar) == period }
                .reduce(0) { $0 + $1.actualMinutes }
            let done = completedTasks
                .filter { DayPeriod.of($0.completedAt!, calendar: calendar) == period }
                .count
            return (period, Double(focus) + 15 * Double(done))
        }

        let total = raw.reduce(0) { $0 + $1.score }

        // Stable sort by score descending; ties keep allCases order.
        let ordered = raw.enumerated().sorted { a, b in
            a.element.score != b.element.score ? a.element.score > b.element.score : a.offset < b.offset
        }

        return ordered.map {
            PeriodScore(period: $0.element.period, score: $0.element.score, share: total == 0 ? 0 : $0.element.score / total)
        }
    }

    public static func bestPeriod(tasks: [TaskSnapshot], sessions: [FocusSnapshot], now: Date, calendar: Calendar) -> DayPeriod? {
        let completedCount = sessions.filter { $0.completed && inWindow($0.start, now: now, calendar: calendar) }.count
        guard completedCount >= 3 else { return nil }

        guard let first = periodScores(tasks: tasks, sessions: sessions, now: now, calendar: calendar).first,
              first.share >= 0.35 else { return nil }
        return first.period
    }
}
