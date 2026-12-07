# DaySync

DaySync is a native iPhone app for students and professionals. It brings four daily habits together in one offline app:

1. **Plan tasks**: create, edit, complete and delete tasks with a priority, an optional time slot and a duration; set a daily goal; see your streak (days in a row with at least one task done).
2. **Track sleep**: log, edit and delete nights (bedtime and wake time) and get a 0-100 regularity score.
3. **Focus timer**: 25 min focus / 5 min break / 15 min long break by default, or 50 / 10, or a custom length (focus 5-120 min, break 1-30 min); pause, resume, skip break and reset. The timer and its length survive closing the app.
4. **Insights**: weekly statistics and the top 3 rule-based recommendations, each with the reason behind it.

Optional extras, never required: a daily **bedtime reminder** (local notification, works without permission too) and a read-only **Apple Health sleep import** (manual entry stays the default). The app also has a first-launch welcome screen, swipe actions, VoiceOver labels and layouts for very large text.

There is no account, no network and no backend; all data stays on the device.

## Screenshots
<p align="center">
  <img src="captures/11-today-streak.png" width="200" alt="Today: tasks, daily goal and streak">
  <img src="captures/06-sleep-regularity.png" width="200" alt="Sleep: nights and regularity score">
  <img src="captures/03-focus-linked-task-paused.png" width="200" alt="Focus: timer linked to a task">
  <img src="captures/04-insights-weekly-stats.png" width="200" alt="Insights: weekly stats and recommendations">
</p>

## Technology and versions
| Item | Version |
|---|---|
| Language | Swift 6 |
| UI | SwiftUI |
| Persistence | SwiftData (on-disk store) + `UserDefaults` (running timer as JSON) |
| Tests | Swift Testing (`import Testing`) |
| Minimum iOS | 17.0, iPhone only (portrait and landscape) |
| Built and tested with | Xcode 27.2 (iOS 27.2 SDK) on macOS 26, iPhone 17 simulator (iOS 27.2) |
| Third-party dependencies | None |

## Project layout
```
projet/
├── DaySync.xcodeproj         Xcode project, shared scheme "DaySync"
├── DaySync/                  App target
│   ├── App/                  entry point (DaySyncApp), AppRouter, RootTabView
│   ├── Models/               SwiftData @Model classes (TaskItem, SleepEntry, FocusSession, DailyGoal)
│   ├── Services/             DemoSeeder, FocusTimerStore, BedtimeReminder, HealthSleepImport
│   ├── Views/                Today/, Sleep/, Focus/, Insights/, Settings/, Onboarding/, Shared/
│   └── Assets.xcassets       app icon, launch logo and colour
├── DaySyncTests/             App unit tests (TC6 persistence, timer store, demo seeder, reminder, Health import)
├── DaySyncUITests/           UI tests that drive the app through the demo path (XCUITest)
└── DaySyncCore/              Swift package: pure business logic + tests (no UI, no SwiftData)
```

## Prerequisites
- A Mac with **Xcode 27.2** or newer (Xcode 16+ should work; the project uses folder-synchronised groups).
- For running the app: an **iOS 17+ simulator runtime** (Xcode → Settings → Components, or `xcodebuild -downloadPlatform iOS`), or a real iPhone on iOS 17+.
- No accounts, keys or network access are needed.

All commands below are run from the folder that contains `projet/` (the repository root).

## 1. Run the business-logic tests (no simulator needed)
```bash
swift test --package-path projet/DaySyncCore
```
Expected: `Test run with 108 tests in 14 suites passed` (includes TC1-TC5).

## 2. Build the app (no simulator needed)
```bash
xcodebuild build-for-testing -project projet/DaySync.xcodeproj -scheme DaySync \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO -quiet
```
Compiles the app and its test target for a generic iPhone. No output and exit code 0 means success.

## 3. Run the app tests (simulator)
List the installed simulators and pick an iPhone name:
```bash
xcrun simctl list devices available | grep iPhone
```
Then run (replace `iPhone 17` with a name from the list):
```bash
xcodebuild test -project projet/DaySync.xcodeproj -scheme DaySync \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```
Expected: `** TEST SUCCEEDED **`, 41 tests: 18 unit tests (including TC6) and 23 UI tests that tap through the app (about 10 minutes; the simulator window opens). To run only the unit tests, add `-only-testing:DaySyncTests`.

## 4. Run the app
1. `open projet/DaySync.xcodeproj`
2. Choose the **DaySync** scheme and an iPhone simulator in the toolbar, then press **Run** (⌘R).

On a real iPhone: connect it, select it as the run destination, set your Apple ID team under *Signing & Capabilities* (free account works), enable Developer Mode on the phone when asked, then Run. A real iPhone does not need the simulator runtime download.

Optional, on an Apple Silicon Mac without a simulator: after adding an Apple ID team as above, choose **My Mac (Designed for iPad)** as the destination and Run; the iPhone app then runs in a Mac window.

## Demo dataset
The app starts empty. To load fictitious demo data (14 days of tasks, nights and focus sessions, generated by `DemoData.make`, with no randomness and no personal data):
- **First launch:** the welcome screen offers **Load demo data** or **Start empty**.
- **In the app:** Insights tab → gear icon (⚙) → **Load demo data**. *Delete all data* (with confirmation) empties the app again.
- **Automatically at launch:** the shared scheme already lists the launch argument `-seedDemoData`, unticked. Tick it in Xcode → Product → Scheme → Edit Scheme → Run → Arguments. Loading replaces any existing data.

The demo data is built so that Insights recommends **"Plan deep work in the morning"** and flags skipped breaks.

## Testable paths (demo path)
1. **Launch** → the app opens on **Today** with the demo tasks and the daily goal progress.
2. **Plan**: tap **+**, add "Prepare the weekly review" (High, 30 min) → it appears at the top. Tick a task → the goal progress updates. Tap a task → its detail screen.
3. **Sleep**: Sleep tab → regularity card → **+** → bedtime 23:30, wake 07:15 → the list and the score update.
4. **Focus**: from a task detail, **Focus on this task** → the Focus tab shows the task title → Start, Pause, Resume. (Debug builds have a *demo speed* switch: 1 min focus, 20 s breaks.)
5. **Insights**: weekly numbers and 7 daily bars → tap a recommendation → its reason with the numbers.
6. **Extras**: Today shows the streak (the demo has 3 days in a row, best 4; tick a task to make it 4); Focus → *Length* → 50 / 10 or *Custom length…* (focus 0 → red *"Focus length must be between 5 and 120 minutes."*); swipe a task right to tick it; tap a night to edit it; Settings (⚙) → *Remind me before bed* (if notifications are refused, a red message explains how to enable them); Sleep → *Import from Apple Health* (needs a real iPhone with sleep data; in the simulator, launch with `-mockHealthData` to import fictional nights).
7. **Errors**: empty task title → red *"Title can't be empty."*, the form stays open; sleep of 30 min → *"Sleep must last at least 1 hour."*; same title twice on a day → *"A task with this title already exists on this day."*
8. **State**: start the timer, rotate, switch tabs, close the app from the app switcher, relaunch → tasks and the timer's remaining time are intact.

## Tests (TC1-TC6)
| ID | Kind | Test | Expected |
|---|---|---|---|
| TC1 | Negative | `TaskValidatorTests.emptyTitleIsRejected` | title "   " is rejected with "Title can't be empty." |
| TC2 | Negative | `SleepValidatorTests.tooShortSleepIsRejected` | 23:30 → 00:00 is rejected (under 1 h) |
| TC3 | Business rule | `SleepRegularityTests.crossMidnightScore` | bedtimes 23:00 / 23:30 / 00:00 → score 81, "Very regular" |
| TC4 | Business rule | `DemoDataTests.demoDataRecommendsMorning` | demo data → morning recommendation and skipped-breaks tip, no irregular-sleep tip |
| TC5 | State | `FocusTimerTests.snapshotRestoreKeepsRemainingTime` | paused timer saved as JSON and restored keeps its 15 min remaining |
| TC6 | State / persistence | `PersistenceTests.taskSurvivesContainerReload` (app) | a saved task is still there after the store is closed and reopened |

TC1-TC5 run with command 1, TC6 with command 3.

Command 3 also runs `DemoPathUITests` (23 UI tests): validation errors (empty and duplicate title, goal 0, duplicate night, focus length 0, break 31, refused notifications), custom focus length kept after a relaunch, the streak growing from 3 to 4, adding, ticking, swiping, editing and deleting tasks, logging and editing nights, task detail → focus hand-off, pausing the timer then closing and relaunching the app, the recommendation detail, empty states after deleting all data, the Health import with fictional data, the welcome screen, rotation, VoiceOver labels and Apple's accessibility audit. All test data is fixed (UTC calendar, fixed dates, fictional Health data), so results are the same on any machine. The core package also has 102 extra tests (every validation rule, timer transition and recommendation rule, custom focus lengths, streaks, sleep grouping, reminder time).

## Limitations
- iPhone only; no iPad layout, no widgets, no sync between devices.
- The Apple Health import was tested only with fictional data in the simulator; reading real Health data needs a real iPhone and was not verified. Recommendations are fixed rules, not machine learning.
- After the notification permission is refused once, iOS does not ask again: enable it in iOS Settings → DaySync → Notifications (or delete and reinstall the app).
- The focus timer counts down while the app is closed (it stores the end time), but there is no notification when a focus block ends (only the optional bedtime reminder).
- The selected tab resets to Today after the app is fully closed (by design; saved data and the timer are kept).
