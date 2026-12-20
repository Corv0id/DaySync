# DaySync

An offline iPhone app that brings four daily habits together: planning your tasks, sleeping on a regular schedule, focusing in timed blocks, and seeing how your week went.

No account, no network, no backend. Everything stays on your device.

<p align="center">
  <img src="captures/11-today-streak.png" width="200" alt="Today: tasks, daily goal and streak">
  <img src="captures/06-sleep-regularity.png" width="200" alt="Sleep: nights and regularity score">
  <img src="captures/03-focus-linked-task-paused.png" width="200" alt="Focus: timer linked to a task">
  <img src="captures/04-insights-weekly-stats.png" width="200" alt="Insights: weekly stats and recommendations">
</p>

## Features
- **Today:** tasks with a priority, an optional time slot and a duration, sorted for you. Set a daily goal and keep a streak going (days in a row with at least one task done). Swipe right to complete a task.
- **Sleep:** log your nights, or import them from Apple Health (read-only), and get a 0–100 regularity score. An optional daily reminder goes off 15 minutes before the bedtime you choose.
- **Focus:** a focus timer with 25/5, 50/10 or your own block lengths, and a longer break every fourth round. Start it from a task to link the session to it. It keeps counting even if you close the app.
- **Insights:** your week in numbers and daily bars, plus up to three recommendations. Each one comes with the numbers that triggered it.
- **Accessible:** full VoiceOver support, system text styles, and layouts that adapt to very large text sizes.

## Built with
- Swift 6, SwiftUI and SwiftData, plus Observation
- Swift Testing for unit tests, XCUITest for UI tests
- No third-party dependencies
- iOS 17+, iPhone

All the business logic (validation, sleep scoring, the timer's state machine, weekly stats, recommendations, streaks) lives in a small Swift package, `DaySyncCore`. It's pure Swift with no UI, so it's easy to test and runs its tests in milliseconds without a simulator. The app target is a thin SwiftUI layer on top.

```
projet/
├── DaySync.xcodeproj
├── DaySync/              SwiftUI app: App/, Models/, Services/, Views/
├── DaySyncTests/         app unit tests
├── DaySyncUITests/       UI tests
└── DaySyncCore/          Swift package with the business logic and its tests
docs/                     design notes: data model, core logic, recommendation rules, screens, test plan
```

## Getting started
You need a Mac with Xcode 16 or newer.

1. Clone the repo and open `projet/DaySync.xcodeproj`.
2. Choose the **DaySync** scheme and an iPhone simulator, then press **Run** (⌘R).

**On your own iPhone:** select it as the run destination, pick your Apple ID team under *Signing & Capabilities* (a free account works), turn on Developer Mode on the phone when asked, then Run.

### Try it with sample data
The app starts empty. To fill it with two weeks of made-up tasks, nights and focus sessions:
- tap **Load demo data** on the welcome screen, or
- go to **Insights → ⚙ → Load demo data** (the same screen has *Delete all data*), or
- launch with the `-seedDemoData` argument (already in the shared scheme, just tick it under *Edit Scheme → Run → Arguments*).

## Running tests
Run these from the repo root.

Business logic, no simulator needed:
```bash
swift test --package-path projet/DaySyncCore
```

App unit tests and UI tests (replace `iPhone 17` with any simulator you have installed; `xcrun simctl list devices available` lists them):
```bash
xcodebuild test -project projet/DaySync.xcodeproj -scheme DaySync \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```
The UI tests tap through the whole app: adding, completing and editing tasks, logging nights, running the timer across a relaunch, validation errors, the Health import with fictional data, rotation, and Apple's accessibility audit. They take about 10 minutes. Add `-only-testing:DaySyncTests` to run only the unit tests.

All test data uses fixed dates and a UTC calendar, so the results are the same on any machine.

## Known limitations
- iPhone only: no iPad layout, widgets or sync between devices.
- The Apple Health import has only been tested with fictional data in the simulator.
- Recommendations come from simple, explainable rules, not machine learning.
- There's no notification when a focus block ends. The timer is still correct when you come back.
- If you refuse notifications once, iOS won't ask again. Turn them on in *Settings → DaySync → Notifications*.

## License

MIT, see [LICENSE](LICENSE).
