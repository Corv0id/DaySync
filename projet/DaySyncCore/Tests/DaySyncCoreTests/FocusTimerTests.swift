import Foundation
import Testing
@testable import DaySyncCore

struct FocusTimerTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private var t0: Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: 9, minute: 0))!
    }

    /// t0 shifted by the given number of seconds.
    private func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    @Test func snapshotRestoreKeepsRemainingTime() throws {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.pause, now: at(10 * 60))

        let data = try JSONEncoder().encode(timer)
        var restored = try JSONDecoder().decode(FocusTimer.self, from: data)

        _ = restored.handle(.resume, now: at(60 * 60))
        #expect(restored.state == .running(phase: .focus, endsAt: at(60 * 60 + 15 * 60)))
        #expect(restored.remaining(now: at(60 * 60)) == 15 * 60)
    }

    @Test func startFromIdle() {
        var timer = FocusTimer()
        let result = timer.handle(.start, now: t0)
        #expect(result == nil)
        #expect(timer.state == .running(phase: .focus, endsAt: at(25 * 60)))
        #expect(timer.currentBlockStart == t0)
    }

    @Test func pauseWhileRunning() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.pause, now: at(10 * 60))
        #expect(timer.state == .paused(phase: .focus, remaining: 15 * 60))
    }

    @Test func resumeWhilePaused() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.pause, now: at(10 * 60))
        _ = timer.handle(.resume, now: at(60 * 60))
        #expect(timer.state == .running(phase: .focus, endsAt: at(60 * 60 + 15 * 60)))
    }

    @Test func focusTickEndsInShortBreak() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        let result = timer.handle(.tick, now: at(25 * 60))
        #expect(timer.state == .running(phase: .shortBreak, endsAt: at(30 * 60)))
        #expect(timer.completedFocusBlocks == 1)
        #expect(result == CompletedFocus(start: t0, end: at(25 * 60),
                                         plannedMinutes: 25, actualMinutes: 25, completed: true))
    }

    @Test func breakTickEndsInIdle() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.tick, now: at(25 * 60))
        _ = timer.handle(.tick, now: at(30 * 60))
        #expect(timer.state == .idle)
        #expect(timer.breaksTaken == 1)
    }

    @Test func skipBreakFromRunning() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.tick, now: at(25 * 60))
        _ = timer.handle(.skipBreak, now: at(26 * 60))
        #expect(timer.state == .idle)
        #expect(timer.breaksSkipped == 1)
    }

    @Test func skipBreakFromPaused() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.tick, now: at(25 * 60))
        _ = timer.handle(.pause, now: at(26 * 60))
        _ = timer.handle(.skipBreak, now: at(27 * 60))
        #expect(timer.state == .idle)
        #expect(timer.breaksSkipped == 1)
    }

    @Test func resetDuringFocusAfterTenMinutes() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        let result = timer.handle(.reset, now: at(10 * 60))
        #expect(timer.state == .idle)
        #expect(result == CompletedFocus(start: t0, end: at(10 * 60),
                                         plannedMinutes: 25, actualMinutes: 10, completed: false))
    }

    @Test func resetDuringFocusAfterThirtySecondsReturnsNil() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        let result = timer.handle(.reset, now: at(30))
        #expect(timer.state == .idle)
        #expect(result == nil)
    }

    @Test func resetDuringBreak() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.tick, now: at(25 * 60))
        let result = timer.handle(.reset, now: at(26 * 60))
        #expect(timer.state == .idle)
        #expect(result == nil)
    }

    @Test func longBreakAfterFourBlocks() {
        var timer = FocusTimer()
        var now = t0
        var phases: [FocusPhase] = []
        for _ in 0..<4 {
            _ = timer.handle(.start, now: now)
            now = now.addingTimeInterval(25 * 60)
            _ = timer.handle(.tick, now: now)
            guard case let .running(phase, endsAt) = timer.state else {
                Issue.record("expected a running break")
                return
            }
            phases.append(phase)
            now = endsAt
            _ = timer.handle(.tick, now: now)
        }
        #expect(phases == [.shortBreak, .shortBreak, .shortBreak, .longBreak])
    }

    @Test func pausedTimeDoesNotCount() {
        var timer = FocusTimer()
        _ = timer.handle(.start, now: t0)
        _ = timer.handle(.pause, now: at(5 * 60))
        _ = timer.handle(.resume, now: at(20 * 60))
        let result = timer.handle(.reset, now: at(23 * 60))
        #expect(result == CompletedFocus(start: t0, end: at(23 * 60),
                                         plannedMinutes: 25, actualMinutes: 8, completed: false))
    }

    @Test func ignoredEventsChangeNothing() {
        var timer = FocusTimer()
        for event: FocusEvent in [.pause, .resume, .skipBreak, .reset, .tick] {
            #expect(timer.handle(event, now: t0) == nil)
        }
        #expect(timer.state == .idle)

        _ = timer.handle(.start, now: t0)
        let running = timer.state
        #expect(timer.handle(.start, now: at(100)) == nil)
        #expect(timer.handle(.skipBreak, now: at(100)) == nil)
        #expect(timer.handle(.tick, now: at(100)) == nil)
        #expect(timer.state == running)
    }

    @Test func remainingIsZeroWhenIdle() {
        let timer = FocusTimer()
        #expect(timer.remaining(now: t0) == 0)
    }

    @Test func demoConfigHasFocus60() {
        #expect(FocusConfig.demo.focus == 60)
    }
}

struct FocusConfigCustomTests {
    @Test func customLengthsBuildTheConfig() throws {
        let config = try FocusConfig.custom(focusMinutes: 40, breakMinutes: 8)
        #expect(config.focus == 40 * 60)
        #expect(config.shortBreak == 8 * 60)
        #expect(config.longBreak == 24 * 60)
        #expect(config.longBreakEvery == 4)
    }

    @Test func limitsAreInclusive() throws {
        _ = try FocusConfig.custom(focusMinutes: 5, breakMinutes: 1)
        _ = try FocusConfig.custom(focusMinutes: 120, breakMinutes: 30)
    }

    @Test func focusLengthOutOfRangeIsRejected() {
        for minutes in [0, 4, 121] {
            #expect(throws: ValidationError.focusLengthOutOfRange(min: 5, max: 120)) {
                try FocusConfig.custom(focusMinutes: minutes, breakMinutes: 5)
            }
        }
        #expect(ValidationError.focusLengthOutOfRange(min: 5, max: 120).message == "Focus length must be between 5 and 120 minutes.")
    }

    @Test func breakLengthOutOfRangeIsRejected() {
        for minutes in [0, 31] {
            #expect(throws: ValidationError.breakLengthOutOfRange(min: 1, max: 30)) {
                try FocusConfig.custom(focusMinutes: 25, breakMinutes: minutes)
            }
        }
        #expect(ValidationError.breakLengthOutOfRange(min: 1, max: 30).message == "Break length must be between 1 and 30 minutes.")
    }

    @Test func focusLengthIsCheckedBeforeBreakLength() {
        #expect(throws: ValidationError.focusLengthOutOfRange(min: 5, max: 120)) {
            try FocusConfig.custom(focusMinutes: 0, breakMinutes: 0)
        }
    }

    @Test func aCustomTimerRunsForTheChosenLength() throws {
        var timer = FocusTimer(config: try FocusConfig.custom(focusMinutes: 40, breakMinutes: 8))
        let t0 = Date(timeIntervalSince1970: 1_763_632_800)
        _ = timer.handle(.start, now: t0)
        #expect(timer.remaining(now: t0) == 40 * 60)
        let finished = timer.handle(.tick, now: t0.addingTimeInterval(40 * 60))
        #expect(finished?.plannedMinutes == 40)
        #expect(timer.remaining(now: t0.addingTimeInterval(40 * 60)) == 8 * 60)
    }
}
