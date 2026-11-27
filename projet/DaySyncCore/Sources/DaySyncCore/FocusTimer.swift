import Foundation

public struct FocusConfig: Codable, Equatable, Sendable {
    public var focus: TimeInterval = 25 * 60
    public var shortBreak: TimeInterval = 5 * 60
    public var longBreak: TimeInterval = 15 * 60
    public var longBreakEvery: Int = 4

    public init(focus: TimeInterval = 25 * 60, shortBreak: TimeInterval = 5 * 60,
                longBreak: TimeInterval = 15 * 60, longBreakEvery: Int = 4) {
        self.focus = focus
        self.shortBreak = shortBreak
        self.longBreak = longBreak
        self.longBreakEvery = longBreakEvery
    }

    public static let standard = FocusConfig()
    public static let demo = FocusConfig(focus: 60, shortBreak: 20, longBreak: 40, longBreakEvery: 4)
    /// A longer preset: 50 minutes of focus, 10 minute breaks, 30 minute long break.
    public static let deepWork = FocusConfig(focus: 50 * 60, shortBreak: 10 * 60, longBreak: 30 * 60)

    public static let focusMinutesRange = 5...120
    public static let breakMinutesRange = 1...30

    /// A user-chosen length. The long break is three short breaks, every 4th block.
    /// Checks the focus length first, like TaskValidator checks the title first.
    public static func custom(focusMinutes: Int, breakMinutes: Int) throws -> FocusConfig {
        guard focusMinutesRange.contains(focusMinutes) else {
            throw ValidationError.focusLengthOutOfRange(min: focusMinutesRange.lowerBound, max: focusMinutesRange.upperBound)
        }
        guard breakMinutesRange.contains(breakMinutes) else {
            throw ValidationError.breakLengthOutOfRange(min: breakMinutesRange.lowerBound, max: breakMinutesRange.upperBound)
        }
        return FocusConfig(focus: TimeInterval(focusMinutes * 60), shortBreak: TimeInterval(breakMinutes * 60),
                           longBreak: TimeInterval(breakMinutes * 3 * 60))
    }
}

public enum FocusPhase: String, Codable, Sendable { case focus, shortBreak, longBreak }

public enum FocusTimerState: Codable, Equatable, Sendable {
    case idle
    case running(phase: FocusPhase, endsAt: Date)
    case paused(phase: FocusPhase, remaining: TimeInterval)
}

public enum FocusEvent: Sendable { case start, pause, resume, skipBreak, reset, tick }

public struct CompletedFocus: Equatable, Sendable {
    public var start: Date
    public var end: Date
    public var plannedMinutes: Int
    public var actualMinutes: Int
    public var completed: Bool

    public init(start: Date, end: Date, plannedMinutes: Int, actualMinutes: Int, completed: Bool) {
        self.start = start
        self.end = end
        self.plannedMinutes = plannedMinutes
        self.actualMinutes = actualMinutes
        self.completed = completed
    }
}

public struct FocusTimer: Codable, Equatable, Sendable {
    public var config: FocusConfig
    public private(set) var state: FocusTimerState = .idle
    public private(set) var completedFocusBlocks: Int = 0
    public private(set) var breaksTaken: Int = 0
    public private(set) var breaksSkipped: Int = 0
    public private(set) var currentBlockStart: Date?

    public init(config: FocusConfig = .standard) {
        self.config = config
    }

    public mutating func handle(_ event: FocusEvent, now: Date) -> CompletedFocus? {
        switch (state, event) {
        case (.idle, .start):
            state = .running(phase: .focus, endsAt: now.addingTimeInterval(config.focus))
            currentBlockStart = now
            return nil

        case let (.running(phase, endsAt), .pause):
            state = .paused(phase: phase, remaining: max(0, endsAt.timeIntervalSince(now)))
            return nil

        case let (.paused(phase, remaining), .resume):
            state = .running(phase: phase, endsAt: now.addingTimeInterval(remaining))
            return nil

        case let (.running(.focus, endsAt), .tick) where now >= endsAt:
            completedFocusBlocks += 1
            let isLong = completedFocusBlocks % config.longBreakEvery == 0
            let length = isLong ? config.longBreak : config.shortBreak
            let start = currentBlockStart ?? endsAt.addingTimeInterval(-config.focus)
            currentBlockStart = nil
            state = .running(phase: isLong ? .longBreak : .shortBreak, endsAt: endsAt.addingTimeInterval(length))
            return CompletedFocus(start: start, end: endsAt,
                                   plannedMinutes: Int(config.focus / 60),
                                   actualMinutes: Int(config.focus / 60),
                                   completed: true)

        case let (.running(.shortBreak, endsAt), .tick) where now >= endsAt:
            state = .idle
            breaksTaken += 1
            return nil

        case let (.running(.longBreak, endsAt), .tick) where now >= endsAt:
            state = .idle
            breaksTaken += 1
            return nil

        case (.running(.shortBreak, _), .skipBreak), (.running(.longBreak, _), .skipBreak),
             (.paused(.shortBreak, _), .skipBreak), (.paused(.longBreak, _), .skipBreak):
            state = .idle
            breaksSkipped += 1
            return nil

        case (.running(.focus, _), .reset), (.paused(.focus, _), .reset):
            // Time paused does not count: remaining does not drop while paused.
            let elapsed = config.focus - remaining(now: now)
            let start = currentBlockStart ?? now
            state = .idle
            currentBlockStart = nil
            guard elapsed >= 60 else { return nil }
            return CompletedFocus(start: start, end: now,
                                   plannedMinutes: Int(config.focus / 60),
                                   actualMinutes: Int(elapsed / 60),
                                   completed: false)

        case (.running(.shortBreak, _), .reset), (.running(.longBreak, _), .reset),
             (.paused(.shortBreak, _), .reset), (.paused(.longBreak, _), .reset):
            state = .idle
            return nil

        default:
            return nil
        }
    }

    public func remaining(now: Date) -> TimeInterval {
        switch state {
        case .idle: return 0
        case let .running(_, endsAt): return max(0, endsAt.timeIntervalSince(now))
        case let .paused(_, remaining): return remaining
        }
    }
}
