# Recommendation logic (intelligence layer)

A simple, **explainable, rule-based** method that runs entirely on the device. There is no ML and no server. Every recommendation carries the number that triggered it, so the user (and the examiner) can see *why*.

## Inputs (last 14 days unless stated)
- Completed tasks: `completedAt`, `priority`.
- Focus sessions: `start`, `actualMinutes`, `completed`, `breaksTaken`, `breaksSkipped`.
- Sleep records: `bedtime`, `wakeTime`.
- Today's plan: today's not-done tasks, their `priority` and `durationMinutes`.

## Step 1: sleep regularity (`SleepRegularity.evaluate`)
1. Use the last 7 records. With fewer than 3 the result is `nil`, and the UI shows "Not enough data".
2. Convert each **bedtime** to minutes after 18:00 (so 23:30 → 330 and 00:30 → 390). This avoids the midnight wrap. Convert each **wake time** to minutes after midnight.
3. For each series, compute the mean and the **mean absolute deviation** (MAD): the average distance from the mean, in minutes. It is easier to explain than a standard deviation.
4. `deviation = (madBed + madWake) / 2`; `score = max(0, 100 − round(deviation × 100 / 90))`, so an average deviation of 90 min or more gives 0.
5. Label: ≥ 80 "Very regular", 50-79 "Fairly regular", < 50 "Irregular".
6. Output `RegularityResult { score, label, averageBedtime (minutes after 18:00), averageWake, averageDurationHours, bedDeviationMinutes }`.

Worked example: bedtimes 23:00, 23:30, 00:00 → 300, 330, 360, mean 330, MAD 20. Wakes 07:00, 07:00, 07:30 → mean 430, MAD 13.3. Deviation 16.7 → score 100 − 19 = **81, "Very regular"**.

## Step 2: productive periods (`ProductivityAnalyzer.periodScores`)
Four fixed periods: **Morning 06-12, Afternoon 12-18, Evening 18-24, Night 00-06** (based on local start hour).

For each period:
`score = completedFocusMinutes + 15 × tasksCompleted`
- `completedFocusMinutes` counts only the `actualMinutes` of sessions with `completed == true` that started in the period.
- `tasksCompleted` counts tasks whose `completedAt` falls in the period. Each task is worth 15 min-equivalents.

Output: `[PeriodScore { period, score, share }]` sorted by score descending, where `share = score / total`. The **best period** is the first one, if at least 3 completed sessions exist and its share is ≥ 0.35. Otherwise there is no best period (not enough signal).

## Step 3: rules (`RecommendationEngine.recommend`)
Each rule is a small function returning `Recommendation?`. The engine runs them all, sorts by `priority` (1 = most important), and the UI shows the top 3.

```swift
public enum RecommendationCategory: String, Sendable { case work, breaks, rest }
public struct Recommendation: Equatable, Sendable, Identifiable {
    public var id: String          // rule id, e.g. "R1"
    public var category: RecommendationCategory
    public var priority: Int       // 1 (high) ... 3 (low)
    public var title: String
    public var message: String
    public var reason: String      // the data behind it, shown in RecommendationDetailView
}
```

| Rule | Category | Condition | Priority |
|---|---|---|---|
| R1 Best period | work | a best period exists | 2 |
| R2 Short sleep | rest | average sleep (last 7) < 7.0 h | 1 |
| R3 Irregular sleep | rest | regularity score < 50 | 1 |
| R4 Skipped breaks | breaks | breaksSkipped / (taken + skipped) > 0.5, with at least 4 break opportunities | 2 |
| R5 Overloaded day | work | today's not-done high-priority tasks > 3, **or** today's remaining planned minutes > 480 | 1 |
| R6 Late focus | rest | ≥ 3 focus sessions in the last 7 days ending within 60 min of the average bedtime | 2 |
| R0 Fallback | work | no other rule fired | 3 |

### Example outputs (on `DemoData`)
- **R1** "Plan deep work in the morning". *Morning holds 58% of your productive time (420 focus min, 12 tasks in 14 days). Put your high-priority tasks between 06:00 and 12:00.*
- **R2** "Sleep a bit more". *Your average sleep is 6 h 40 over the last 7 nights. Aim for 7-9 h: try going to bed 20 min earlier.*
- **R3** "Fix your bedtime". *Your bedtime varies by about 55 min. Choose a fixed bedtime around 23:40, your average.*
- **R4** "Take your breaks". *You skipped 6 of 10 breaks. Short breaks keep focus sessions effective.*
- **R5** "Lighten today". *You have 4 high-priority tasks left today. Move one to tomorrow or lower its priority.*
- **R6** "Stop focusing before bed". *3 sessions ended less than an hour before your usual bedtime. Finish deep work by 22:40.*
- **R0** "Keep logging". *Log a few more tasks, focus sessions and nights to get personalised advice.*

## Why this design
- **Explainable:** each output has a `reason` string with the exact numbers, which makes Q8 easy to answer.
- **Testable:** pure functions with injected `now` and `calendar`, plus fixed fixtures, give reproducible results (M8).
- **Cheap and offline**, with no permissions needed.
