# Data model

## Why two layers
- **`DaySyncCore` (Swift package, Foundation only):** plain `struct`/`enum` value types plus all business logic. It has **no SwiftData and no SwiftUI**, so `swift test` runs fast on macOS and worker tasks never need the simulator. It also avoids depending on SwiftData macros outside an Xcode app target.
- **App target (`DaySync`):** SwiftData `@Model` classes, which are the persisted source of truth. Each model has a `snapshot` property that converts it to the matching core value type before calling core logic. Views never put business rules inline.

This is the closest alternative to "SwiftData in the package": persistence stays in the app, and logic stays testable with `swift test`. Persistence itself is tested by TC6 (`xcodebuild test`, on-disk `ModelContainer`).

## Core value types (`projet/DaySyncCore/Sources/DaySyncCore/Models.swift`)
```swift
public enum Priority: Int, Codable, CaseIterable, Comparable, Sendable {
    case low = 0, medium = 1, high = 2
    public static func < (a: Priority, b: Priority) -> Bool { a.rawValue < b.rawValue }
}

public struct TaskDraft: Equatable, Sendable {           // user input before validation
    public var title: String
    public var priority: Priority
    public var day: Date                                  // any time on the target day
    public var scheduledStart: Date?                      // optional time slot
    public var durationMinutes: Int                       // 5...480
}

public struct TaskSnapshot: Equatable, Sendable, Identifiable {
    public var id: UUID
    public var title: String
    public var priority: Priority
    public var day: Date
    public var scheduledStart: Date?
    public var durationMinutes: Int
    public var isDone: Bool
    public var completedAt: Date?
}

public struct SleepRecord: Equatable, Sendable {
    public var bedtime: Date
    public var wakeTime: Date                             // strictly after bedtime (may be next calendar day)
}

public struct FocusSnapshot: Equatable, Sendable {
    public var start: Date
    public var end: Date
    public var plannedMinutes: Int
    public var actualMinutes: Int
    public var completed: Bool                            // false = abandoned/reset early
    public var breaksTaken: Int
    public var breaksSkipped: Int
}

public enum ValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong(max: Int)                           // max 80 chars
    case duplicateTitle                                   // same title (case/space-insensitive) on the same day
    case durationOutOfRange(min: Int, max: Int)           // 5...480
    case sleepTooShort(minHours: Int)                     // < 1 h
    case sleepTooLong(maxHours: Int)                      // > 16 h
    case sleepInFuture
    case duplicateNight                                   // a record already exists for that wake-up day
    case goalOutOfRange(min: Int, max: Int)               // daily goal 1...20 tasks
}
```
`ValidationError` has a `public var message: String`, the user-facing English text shown under the field (for example "Title can't be empty."). The views show it; they never build error text themselves.

## SwiftData models (`projet/DaySync/Models/`)
All dates are stored as absolute `Date` values. The "day" fields are normalised with `Calendar.current.startOfDay(for:)`.

```swift
@Model final class TaskItem {
    var id: UUID = UUID()
    var title: String
    var priorityRaw: Int                  // Priority.rawValue
    var day: Date                         // startOfDay
    var scheduledStart: Date?
    var durationMinutes: Int
    var isDone: Bool = false
    var completedAt: Date?
    var createdAt: Date = Date()
    var priority: Priority { get { Priority(rawValue: priorityRaw) ?? .medium } set { priorityRaw = newValue.rawValue } }
    var snapshot: TaskSnapshot { ... }
}

@Model final class SleepEntry {
    var id: UUID = UUID()
    var bedtime: Date
    var wakeTime: Date
    var source: String = "manual"         // "manual" | "healthkit" | "demo"
    var createdAt: Date = Date()
    var record: SleepRecord { SleepRecord(bedtime: bedtime, wakeTime: wakeTime) }
}

@Model final class FocusSession {
    var id: UUID = UUID()
    var start: Date
    var end: Date
    var plannedMinutes: Int
    var actualMinutes: Int
    var completed: Bool
    var breaksTaken: Int
    var breaksSkipped: Int
    var taskID: UUID?                     // optional link to the TaskItem focused on
    var snapshot: FocusSnapshot { ... }
}

@Model final class DailyGoal {
    @Attribute(.unique) var day: Date     // startOfDay
    var targetTasks: Int                  // 1...20
}
```

### Stats are computed, not stored
Weekly statistics and recommendations are **derived** each time the Insights tab appears (`WeeklyStats.compute`, `RecommendationEngine.recommend`) from the four models above. Storing them would duplicate data that could go stale. It is cheap at this scale (a few hundred rows at most).

```swift
public struct WeeklySummary: Equatable, Sendable {
    public var weekStart: Date
    public var tasksPlanned: Int
    public var tasksCompleted: Int
    public var completionRate: Double          // 0...1, 0 when nothing planned
    public var focusMinutes: Int               // completed + partial sessions
    public var focusMinutesByDay: [Int]        // 7 values, Monday first
    public var averageSleepHours: Double?      // nil when no records
    public var regularity: RegularityResult?   // nil when < 3 records
}
```

## Non-persisted state
| State | Where | Survives |
|---|---|---|
| Running focus timer | `FocusTimer` (core struct) encoded as JSON in `UserDefaults` key `focusTimer.snapshot` | navigation, rotation, background, **full close** (the snapshot stores `endsAt`, so remaining time is recomputed on relaunch) |
| Selected tab, task to focus on | `AppRouter` (`@Observable`), injected into the environment | navigation, rotation; resets on full close (by design) |
| Form fields in Add sheets | `@State` in the sheet | rotation; discarded on cancel or close (by design) |
| Selected day in Today tab | `@SceneStorage("today.selectedDay")` | rotation, background; resets to today on close |

## Demo dataset
`DemoData.make(reference: Date, calendar: Calendar) -> DemoDataset` (core, deterministic) produces 14 days of fictitious data:
- ~30 tasks (e.g. "Revise algorithms", "Gym", "Write report section 2"), with ~70% done and completions mostly 08:00-12:00.
- 14 sleep records: bedtimes 23:00-00:40 and wake 07:00-08:10 (regularity ≈ 70, "Fairly regular"), average ≈ 7.4 h, with 2 short nights.
- ~20 focus sessions: most completed in the morning, a few abandoned in the evening, and some breaks skipped.

It is loaded with the "Load demo data" action in Settings, or with launch argument `-seedDemoData` (UI tests/screenshots). There is no private data.
