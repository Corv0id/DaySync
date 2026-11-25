# Test plan (M8)

Framework: **Swift Testing** (`import Testing`, `@Test`, `#expect`, `#expect(throws:)`). Fixtures use a fixed UTC Gregorian calendar and fixed dates (for example 2026-11-20). There is no `Date()` in tests, so results are reproducible on any machine.

## The 6 documented tests (official list for README and report)
| ID | Kind | Test (file → function) | Data | Expected |
|---|---|---|---|---|
| TC1 | **Negative** | `TaskValidatorTests.emptyTitleIsRejected` | title `"   "`, duration 30 | throws `.emptyTitle`; message "Title can't be empty." |
| TC2 | **Negative** | `SleepValidatorTests.tooShortSleepIsRejected` | bed 2026-11-20 23:30, wake 2026-11-21 00:00, now 2026-11-21 09:00 | throws `.sleepTooShort(minHours: 1)` |
| TC3 | Business rule | `SleepRegularityTests.crossMidnightScore` | bedtimes 23:00, 23:30, 00:00; wakes 07:00, 07:00, 07:30 | score 81, label "Very regular", average bedtime "23:30" |
| TC4 | Business rule | `RecommendationEngineTests.demoDataRecommendsMorning` | `DemoData.make(reference: 2026-11-20 12:00 UTC)` | includes R1 with "morning"; includes R4; no R3 |
| TC5 | **State** | `FocusTimerTests.snapshotRestoreKeepsRemainingTime` | start at t0, pause at t0+10 min, encode JSON, decode, resume at t0+60 min | state running(focus); remaining = 15 min at resume |
| TC6 | **State / persistence** (app) | `DaySyncTests/PersistenceTests.taskSurvivesContainerReload` | on-disk store in a temp dir: insert TaskItem "Persist me", save, release container, create a new container on the same URL, fetch | 1 task titled "Persist me" (simulates full app close) |

TC1-TC5: `swift test --package-path projet/DaySyncCore`. TC6: `xcodebuild test` (command in TASKS.md architecture notes).

## Extra automated tests (written with each core task, not counted in the 6)
Duplicate title, title too long, duration out of range, goal out of range, sleep in future, sleep too long, duplicate night, cross-midnight normalization, task ordering, goal progress clamping, every FocusTimer transition (including ignored events), WeeklyStats on a fixed week, period scores, each rule R0-R6 firing or not.

## Manual documented scenarios (report part 3, with screenshots)
| ID | Scenario | Expected |
|---|---|---|
| MS1 | Demo path steps 1-5 (screens.md) on simulator and real iPhone | each action has a visible effect |
| MS2 | Empty task title in the form | red message, sheet stays open, no crash |
| MS3 | M7 state: timer running → rotate → tab switch → kill → relaunch | data present, timer remaining correct |
| MS4 | Navigation: Today → TaskDetail → Focus with task context → back | task title shown on Focus; back returns to the list |

The report records for each: environment (Xcode version, simulator model, iOS version, device), expected vs observed, and fixed bugs.
