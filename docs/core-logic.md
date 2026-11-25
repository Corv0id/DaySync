# Core logic specs (DaySyncCore)

Exact behaviour for each business rule. Worker task files copy the relevant section verbatim. All functions are pure: they take `now: Date` and `calendar: Calendar` as parameters (never `Date()` inside), so tests are deterministic. Tests use `Calendar(identifier: .gregorian)` with `TimeZone(identifier: "UTC")!`.

## TaskValidator (`TaskValidator.swift`)
```swift
public enum TaskValidator {
    /// Returns a cleaned draft (title trimmed) or throws the first ValidationError found.
    public static func validate(_ draft: TaskDraft, existingTitlesSameDay: [String]) throws -> TaskDraft
    public static func validateGoal(_ targetTasks: Int) throws -> Int
}
```
Checks, in this order:
1. Trimmed title empty → `.emptyTitle`.
2. Title longer than 80 characters → `.titleTooLong(max: 80)`.
3. Duration outside 5...480 → `.durationOutOfRange(min: 5, max: 480)`.
4. Trimmed, lowercased title equal to any trimmed, lowercased existing title → `.duplicateTitle`. (When editing, the caller excludes the task's own title.)

`validateGoal`: outside 1...20 → `.goalOutOfRange(min: 1, max: 20)`.

## TaskOrdering and goal progress (`TaskOrdering.swift`)
```swift
public enum TaskOrdering {
    /// Not-done first; then priority high→low; then scheduledStart ascending (nil last); then title A→Z.
    public static func sorted(_ tasks: [TaskSnapshot]) -> [TaskSnapshot]
    /// done / target clamped to 0...1; target <= 0 → 0.
    public static func goalProgress(doneCount: Int, target: Int) -> Double
}
```

## SleepValidator and SleepMath (`Sleep.swift`)
```swift
public enum SleepMath {
    /// If wake <= bed on the clock, assume wake is the next day. Returns hours as Double.
    public static func normalizedRecord(bedtime: Date, wakeTime: Date, calendar: Calendar) -> SleepRecord
    public static func durationHours(_ r: SleepRecord) -> Double
}
public enum SleepValidator {
    /// existingWakeDays: startOfDay of wakeTime for already-saved records.
    public static func validate(bedtime: Date, wakeTime: Date, now: Date,
                                existingWakeDays: [Date], calendar: Calendar) throws -> SleepRecord
}
```
`validate` first normalizes the record, then checks in this order: wake > now → `.sleepInFuture`; duration < 1 h → `.sleepTooShort(minHours: 1)`; duration > 16 h → `.sleepTooLong(maxHours: 16)`; startOfDay(wake) already in `existingWakeDays` → `.duplicateNight`.

## SleepRegularity (`SleepRegularity.swift`)
Algorithm in recommendation-logic.md, Step 1.
```swift
public struct RegularityResult: Equatable, Sendable {
    public var score: Int; public var label: String
    public var averageBedtimeMinutesAfter18: Double; public var averageWakeMinutes: Double
    public var averageDurationHours: Double; public var bedDeviationMinutes: Double
}
public enum SleepRegularity {
    public static func evaluate(_ records: [SleepRecord], calendar: Calendar) -> RegularityResult?  // uses last 7 by wakeTime
    public static func clockString(minutesAfter18: Double) -> String   // 330 → "23:30"
}
```

## FocusTimer state machine (`FocusTimer.swift`)
```swift
public struct FocusConfig: Codable, Equatable, Sendable {
    public var focus: TimeInterval = 25 * 60
    public var shortBreak: TimeInterval = 5 * 60
    public var longBreak: TimeInterval = 15 * 60
    public var longBreakEvery: Int = 4
    public static let standard = FocusConfig()
    public static let demo = FocusConfig(focus: 60, shortBreak: 20, longBreak: 40, longBreakEvery: 4)  // demo-speed toggle
}
```

```swift
public enum FocusPhase: String, Codable, Sendable { case focus, shortBreak, longBreak }
public enum FocusTimerState: Codable, Equatable, Sendable {
    case idle
    case running(phase: FocusPhase, endsAt: Date)
    case paused(phase: FocusPhase, remaining: TimeInterval)
}
public enum FocusEvent: Sendable { case start, pause, resume, skipBreak, reset, tick }
public struct FocusTimer: Codable, Equatable, Sendable {
    public var config: FocusConfig
    public private(set) var state: FocusTimerState = .idle
    public private(set) var completedFocusBlocks: Int = 0
    public private(set) var breaksTaken: Int = 0
    public private(set) var breaksSkipped: Int = 0
    public private(set) var currentBlockStart: Date?
    /// Applies an event; returns a CompletedFocus when a focus block ends (naturally or by reset after ≥1 min).
    public mutating func handle(_ event: FocusEvent, now: Date) -> CompletedFocus?
    public func remaining(now: Date) -> TimeInterval        // 0 when idle
}
public struct CompletedFocus: Equatable, Sendable { public var start: Date; public var end: Date; public var plannedMinutes: Int; public var actualMinutes: Int; public var completed: Bool }
```

| From | Event | To | Side effects |
|---|---|---|---|
| idle | start | running(focus, now + config.focus) | currentBlockStart = now |
| running(p) | pause | paused(p, endsAt − now) | none |
| paused(p, r) | resume | running(p, now + r) | none |
| running(focus) | tick, now ≥ endsAt | running(shortBreak or longBreak, endsAt + config break length) | completedFocusBlocks += 1; returns CompletedFocus(completed: true, actualMinutes = Int(config.focus / 60)) |
| running(break) | tick, now ≥ endsAt | idle | breaksTaken += 1 |
| running(break) or paused(break) | skipBreak | idle | breaksSkipped += 1 |
| running(focus) or paused(focus) | reset | idle | if elapsed ≥ 1 min returns CompletedFocus(completed: false, actual = elapsed minutes, rounded down) |
| running(break) or paused(break) | reset | idle | none |
| any other combination | any | unchanged | returns nil (ignored, never crashes) |

Long break when `completedFocusBlocks % config.longBreakEvery == 0` after incrementing. Elapsed focus time while paused does not count: track `focusAccumulated` internally.

**Persistence (M7):** the struct is `Codable`. The app saves it as JSON to `UserDefaults` after every event and on `scenePhase == .background`, then restores it on launch. Because `running` stores an absolute `endsAt`, the remaining time after a full close is correct. One `tick` on restore handles a phase that ended while the app was closed.

## WeeklyStats (`WeeklyStats.swift`)
```swift
public enum WeeklyStats {
    /// Week = Monday 00:00 ... next Monday 00:00 containing `reference`.
    public static func compute(tasks: [TaskSnapshot], sessions: [FocusSnapshot], sleep: [SleepRecord],
                               reference: Date, calendar: Calendar) -> WeeklySummary
}
```
- `tasksPlanned` counts tasks whose `day` is in the week, and `tasksCompleted` those that are also `isDone`.
- `focusMinutes` is the sum of `actualMinutes` of sessions starting in the week. `focusMinutesByDay` has index 0 = Monday.
- `averageSleepHours` is the mean of durations of records whose wake time is in the week.
- `regularity = SleepRegularity.evaluate(records in week)`.

## ProductivityAnalyzer and RecommendationEngine
See recommendation-logic.md. Signatures:
```swift
public enum DayPeriod: String, CaseIterable, Sendable { case morning, afternoon, evening, night }
public struct PeriodScore: Equatable, Sendable { public var period: DayPeriod; public var score: Double; public var share: Double }
public enum ProductivityAnalyzer {
    public static func periodScores(tasks: [TaskSnapshot], sessions: [FocusSnapshot], now: Date, calendar: Calendar) -> [PeriodScore]
    public static func bestPeriod(tasks: [TaskSnapshot], sessions: [FocusSnapshot], now: Date, calendar: Calendar) -> DayPeriod?
}
public struct RecommendationInput: Sendable { public var tasks: [TaskSnapshot]; public var sessions: [FocusSnapshot]; public var sleep: [SleepRecord]; public var now: Date; public var calendar: Calendar }
public enum RecommendationEngine {
    public static func recommend(_ input: RecommendationInput) -> [Recommendation]   // sorted by priority, then id
}
```

## DemoData (`DemoData.swift`)
```swift
public struct DemoDataset: Sendable { public var tasks: [TaskSnapshot]; public var sleep: [SleepRecord]; public var sessions: [FocusSnapshot]; public var goalTarget: Int }
public enum DemoData { public static func make(reference: Date, calendar: Calendar) -> DemoDataset }
```
Deterministic: no randomness, everything derived from day offsets. Content is described in data-model.md. It must trigger R1 (morning) and R4, and must **not** trigger R3.
