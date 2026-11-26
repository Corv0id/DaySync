# Screens, navigation, state, demo path

## Navigation structure
```
DaySyncApp (ModelContainer: TaskItem, SleepEntry, FocusSession, DailyGoal; AppRouter in environment)
└── RootTabView  (TabView, selection = router.selectedTab)
    ├── Today    NavigationStack
    │   ├── TodayView ── list of tasks for selected day, goal progress header, "+" toolbar
    │   │   ├── sheet: TaskFormView (add)                 ← M5 validation messages
    │   │   ├── sheet: GoalEditorView                      ← daily goal (1...20)
    │   │   └── push:  TaskDetailView(task)                ← M2 data passed: selected TaskItem
    │   │              ├── sheet: TaskFormView (edit, prefilled)
    │   │              └── button "Focus on this task" → router.focusTaskID = task.id; router.selectedTab = .focus   ← M2 context passed across tabs
    ├── Sleep    NavigationStack
    │   ├── SleepView ── regularity card (score, label, avg bed/wake/duration), list of nights, swipe delete
    │   │   └── sheet: SleepFormView (bedtime + wake DatePickers)   ← M5 validation messages
    ├── Focus    NavigationStack
    │   └── FocusView ── phase, big remaining time, Start/Pause/Resume/Skip break/Reset, linked task title, today's focus minutes
    └── Insights NavigationStack
        ├── InsightsView ── weekly summary (tasks done/planned, completion %, focus min, 7 bars, avg sleep, regularity), top-3 recommendations
        │   ├── push: RecommendationDetailView(recommendation)   ← M2 data passed: Recommendation (title, message, reason)
        │   └── toolbar gear → sheet: SettingsView (Load demo data, Delete all data with confirm, optional toggles)
```
- **M2:** 4 tabs and 4 detail or sheet screens, each with distinct content and role. Data exchanges: TodayView → TaskDetailView (task), TaskDetailView → FocusView (task id via `AppRouter`), InsightsView → RecommendationDetailView (recommendation).
- **`AppRouter`** (`projet/DaySync/App/AppRouter.swift`): `@Observable final class AppRouter { var selectedTab: AppTab = .today; var focusTaskID: UUID? }`, with `enum AppTab: Hashable { case today, sleep, focus, insights }`.

## Screen rules (for UI tasks)
- Views stay thin: they read via `@Query` or `@Environment(\.modelContext)`, call core functions with `.snapshot` values, and show results. **No business rule inside a view body.**
- Validation: the form calls the core validator in `do/catch`. On error it shows `error.message` in red text under the form and keeps the sheet open. On success it inserts or updates and dismisses.
- Empty states: each list shows a `ContentUnavailableView` with a hint (for example "No tasks today. Tap + to add one.").
- Readability (M6): system text styles only (`.body`, `.headline`, `.largeTitle` for the timer), no fixed font sizes, buttons with `.borderedProminent` or `.bordered`, minimum 44pt targets, standard colours (light and dark mode friendly). Priorities use colour **and** a text label.
- Orientation: iPhone portrait and landscape. Layout must not clip in landscape (use `ScrollView`/`List`).

## State matrix (M7): what survives what
| Data | Navigation / back | Tab switch | Rotation | Background → foreground | Full close (swipe kill) → relaunch |
|---|---|---|---|---|---|
| Tasks, sleep entries, focus sessions, goals (SwiftData, on disk) | ✅ | ✅ | ✅ | ✅ | ✅ **(TC6)** |
| Running focus timer (FocusTimer JSON in UserDefaults) | ✅ | ✅ | ✅ | ✅ (remaining time recomputed) | ✅ **(TC5 + manual)** |
| Selected tab and focus task link (AppRouter) | ✅ | n/a | ✅ | ✅ | ❌ resets to Today (by design) |
| Unsaved form text (@State in sheet) | n/a | n/a | ✅ | ✅ | ❌ discarded (by design, nothing was saved) |
| Today's selected day (@SceneStorage) | ✅ | ✅ | ✅ | ✅ | ❌ resets to today |

Manual check M7-manual (documented in test-plan.md): add a task, start the timer, rotate, switch tabs, background, kill the app, relaunch. The task is still there and the timer shows the correct remaining time.

## Demo path (oral defense, about 5 min, seeded data, no private data)
Before the oral: fresh install → Insights → ⚙ → **Load demo data**.
1. **Launch**: the app opens on Today with the seeded tasks and goal progress (M1, M6).
2. **Action 1, planning**: add "Prepare oral defense" (high priority, 30 min) → it appears sorted at the top. Mark one task done → goal progress updates. Open its detail (M2 data passing).
3. **Action 2, sleep**: Sleep tab → regularity card (score and label) → add last night 23:30 → 07:15 → list and score update.
4. **Action 3, focus**: from TaskDetail tap "Focus on this task" → Focus tab shows the task title (M2 cross-view context) → Start → Pause → Resume. (For the demo, the debug-only "demo speed" toggle shortens focus to 1 min and breaks to 20 s, so the break and the logged session are visible.)
5. **Action 4, stats + recommendations**: Insights → weekly numbers and bars → tap the "Plan deep work in the morning" recommendation → detail shows the reason with numbers.
6. **Negative cases (M5)**: (a) add a task with an empty title → red "Title can't be empty.", sheet stays open; (b) add sleep with wake = bed + 30 min → "Sleep must last at least 1 hour."; (c) duplicate task title → "A task with this title already exists on this day."
7. **State test (M7)**: timer running → rotate → switch tab → kill the app → relaunch: data and timer are intact.
8. **Navigation**: back from the detail screens and switch tabs; the selection is kept.
9. **Questions**: open Xcode at the 3 prepared passages (docs/oral-prep.md).
