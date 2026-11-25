import Foundation

public enum RecommendationCategory: String, Sendable {
    case work, breaks, rest
}

public struct Recommendation: Equatable, Sendable, Identifiable {
    /// Rule id, e.g. "R1".
    public var id: String
    public var category: RecommendationCategory
    /// 1 (high) ... 3 (low).
    public var priority: Int
    public var title: String
    public var message: String
    /// The numbers behind the advice, shown on the detail screen.
    public var reason: String

    public init(id: String, category: RecommendationCategory, priority: Int, title: String, message: String, reason: String) {
        self.id = id
        self.category = category
        self.priority = priority
        self.title = title
        self.message = message
        self.reason = reason
    }
}

public struct RecommendationInput: Sendable {
    public var tasks: [TaskSnapshot]
    public var sessions: [FocusSnapshot]
    public var sleep: [SleepRecord]
    public var now: Date
    public var calendar: Calendar

    public init(tasks: [TaskSnapshot], sessions: [FocusSnapshot], sleep: [SleepRecord], now: Date, calendar: Calendar) {
        self.tasks = tasks
        self.sessions = sessions
        self.sleep = sleep
        self.now = now
        self.calendar = calendar
    }
}

public enum RecommendationEngine {
    /// Runs every rule; adds R0 when none fired; sorted by priority, then id.
    public static func recommend(_ input: RecommendationInput) -> [Recommendation] {
        let fired = [r1, r2, r3, r4, r5, r6].compactMap { rule in rule(input) }
        let result = fired.isEmpty ? [r0()] : fired
        return result.sorted { ($0.priority, $0.id) < ($1.priority, $1.id) }
    }

    // MARK: Rules

    private static func r1(_ input: RecommendationInput) -> Recommendation? {
        guard let best = ProductivityAnalyzer.bestPeriod(tasks: input.tasks, sessions: input.sessions,
                                                         now: input.now, calendar: input.calendar),
              let score = ProductivityAnalyzer.periodScores(tasks: input.tasks, sessions: input.sessions,
                                                            now: input.now, calendar: input.calendar).first
        else { return nil }
        let (start, end) = hours(of: best)
        let percent = Int((score.share * 100).rounded())
        return Recommendation(
            id: "R1", category: .work, priority: 2,
            title: "Plan deep work in the \(best.rawValue)",
            message: "Put your high-priority tasks between \(start) and \(end).",
            reason: "\(best.rawValue.capitalized) holds \(percent)% of your productive time in the last 14 days (focus minutes + 15 per completed task).")
    }

    private static func r2(_ input: RecommendationInput) -> Recommendation? {
        let lastNights = input.sleep.sorted { $0.wakeTime < $1.wakeTime }.suffix(7)
        guard lastNights.count >= 3 else { return nil }
        let average = lastNights.map(SleepMath.durationHours).reduce(0, +) / Double(lastNights.count)
        guard average < 7.0 else { return nil }
        return Recommendation(
            id: "R2", category: .rest, priority: 1,
            title: "Sleep a bit more",
            message: "Aim for 7-9 h: try going to bed 20 min earlier.",
            reason: "Your average sleep is \(hoursText(average)) over the last \(lastNights.count) nights.")
    }

    private static func r3(_ input: RecommendationInput) -> Recommendation? {
        guard let regularity = SleepRegularity.evaluate(input.sleep, calendar: input.calendar),
              regularity.score < 50 else { return nil }
        let bedtime = SleepRegularity.clockString(minutesAfter18: regularity.averageBedtimeMinutesAfter18)
        return Recommendation(
            id: "R3", category: .rest, priority: 1,
            title: "Fix your bedtime",
            message: "Choose a fixed bedtime around \(bedtime), your average.",
            reason: "Your bedtime varies by about \(Int(regularity.bedDeviationMinutes.rounded())) min (regularity score \(regularity.score)/100).")
    }

    private static func r4(_ input: RecommendationInput) -> Recommendation? {
        let recent = input.sessions.filter { isWithin(days: 14, $0.start, input) }
        let skipped = recent.reduce(0) { $0 + $1.breaksSkipped }
        let total = recent.reduce(0) { $0 + $1.breaksTaken } + skipped
        guard total >= 4, Double(skipped) / Double(total) > 0.5 else { return nil }
        return Recommendation(
            id: "R4", category: .breaks, priority: 2,
            title: "Take your breaks",
            message: "Short breaks keep focus sessions effective.",
            reason: "You skipped \(skipped) of \(total) breaks in the last 14 days.")
    }

    private static func r5(_ input: RecommendationInput) -> Recommendation? {
        let leftToday = input.tasks.filter { input.calendar.isDate($0.day, inSameDayAs: input.now) && !$0.isDone }
        let highCount = leftToday.filter { $0.priority == .high }.count
        let minutes = leftToday.reduce(0) { $0 + $1.durationMinutes }
        guard highCount > 3 || minutes > 480 else { return nil }
        return Recommendation(
            id: "R5", category: .work, priority: 1,
            title: "Lighten today",
            message: "Move one task to tomorrow or lower its priority.",
            reason: "You have \(highCount) high-priority tasks and \(minutes) planned minutes left today.")
    }

    private static func r6(_ input: RecommendationInput) -> Recommendation? {
        guard let regularity = SleepRegularity.evaluate(input.sleep, calendar: input.calendar) else { return nil }
        let bedtime = regularity.averageBedtimeMinutesAfter18
        let lateCount = input.sessions.filter { session in
            isWithin(days: 7, session.start, input)
                && abs(minutesAfter18(session.end, calendar: input.calendar) - bedtime) <= 60
        }.count
        guard lateCount >= 3 else { return nil }
        return Recommendation(
            id: "R6", category: .rest, priority: 2,
            title: "Stop focusing before bed",
            message: "Finish deep work by \(SleepRegularity.clockString(minutesAfter18: bedtime - 60)).",
            reason: "\(lateCount) focus sessions ended within an hour of your usual bedtime (\(SleepRegularity.clockString(minutesAfter18: bedtime))) in the last 7 days.")
    }

    private static func r0() -> Recommendation {
        Recommendation(
            id: "R0", category: .work, priority: 3,
            title: "Keep logging",
            message: "Log a few more tasks, focus sessions and nights to get personalised advice.",
            reason: "Not enough data yet for a personalised tip.")
    }

    // MARK: Helpers

    private static func isWithin(days: Int, _ date: Date, _ input: RecommendationInput) -> Bool {
        let start = input.calendar.date(byAdding: .day, value: -days, to: input.now)!
        return start <= date && date <= input.now
    }

    /// Same scale as bedtimes in SleepRegularity: 23:30 → 330, 00:30 → 390.
    private static func minutesAfter18(_ date: Date, calendar: Calendar) -> Double {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return Double((c.hour! * 60 + c.minute! - 1080 + 1440) % 1440)
    }

    private static func hours(of period: DayPeriod) -> (String, String) {
        switch period {
        case .morning: ("06:00", "12:00")
        case .afternoon: ("12:00", "18:00")
        case .evening: ("18:00", "00:00")
        case .night: ("00:00", "06:00")
        }
    }

    /// 6.67 → "6 h 40".
    private static func hoursText(_ hours: Double) -> String {
        let totalMinutes = Int((hours * 60).rounded())
        return String(format: "%d h %02d", totalMinutes / 60, totalMinutes % 60)
    }
}
