import Foundation

public struct DemoDataset: Equatable, Sendable {
    public var tasks: [TaskSnapshot]
    public var sleep: [SleepRecord]
    public var sessions: [FocusSnapshot]
    public var goalTarget: Int

    public init(tasks: [TaskSnapshot], sleep: [SleepRecord], sessions: [FocusSnapshot], goalTarget: Int) {
        self.tasks = tasks
        self.sleep = sleep
        self.sessions = sessions
        self.goalTarget = goalTarget
    }
}

/// 14 days of fictitious data for the demo. Deterministic: everything comes from the day offset `d`
/// (0 = the reference day, 13 = thirteen days before), so tests and screenshots are reproducible.
public enum DemoData {
    static let titles = ["Revise algorithms", "Gym", "Write report section 2", "Read chapter 4",
                         "Team meeting", "Prepare slides", "Grocery shopping", "Practice Swift"]

    public static func make(reference: Date, calendar: Calendar) -> DemoDataset {
        let today = calendar.startOfDay(for: reference)
        func dayStart(_ d: Int) -> Date {
            calendar.date(byAdding: .day, value: -d, to: today)!
        }
        func at(_ d: Int, _ hour: Int, _ minute: Int) -> Date {
            calendar.date(byAdding: .minute, value: hour * 60 + minute, to: dayStart(d))!
        }

        var tasks: [TaskSnapshot] = []
        var sleep: [SleepRecord] = []
        var sessions: [FocusSnapshot] = []

        for d in 0..<14 {
            for j in 0..<2 {
                let n = d * 2 + j
                // About 70% done, never today's tasks, so the demo starts with work left.
                let isDone = d >= 1 && n % 10 < 7
                // Mostly completed in the morning, every 5th in the afternoon.
                let completedAt = isDone ? (n % 5 == 0 ? at(d, 15, 0) : at(d, 8 + n % 4, 0)) : nil
                tasks.append(TaskSnapshot(
                    id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n))!,
                    title: titles[n % titles.count],
                    priority: Priority(rawValue: (d + j) % 3)!,
                    day: dayStart(d),
                    scheduledStart: at(d, 9 + 2 * j, 0),
                    durationMinutes: 30 + 15 * j,
                    isDone: isDone,
                    completedAt: completedAt))
            }
        }

        // Sleep and focus only happen before today, so nothing is in the future whenever the demo is loaded.
        for d in 1...14 {
            // Bedtimes 23:00-00:00 the evening before, wakes 07:00-07:40; two short nights (bed at 01:00).
            let wake = at(d, 7, 20 * (d % 3))
            let bedtime = (d == 3 || d == 9) ? at(d, 1, 0) : at(d + 1, 23, 20 * (d % 4))
            sleep.append(SleepRecord(bedtime: bedtime, wakeTime: wake))
        }

        for d in 1..<14 {
            // A completed morning session every day; breaks mostly skipped.
            let morning = at(d, 9, 0)
            let takesBreak = d % 3 == 0
            sessions.append(FocusSnapshot(
                start: morning, end: morning.addingTimeInterval(25 * 60),
                plannedMinutes: 25, actualMinutes: 25, completed: true,
                breaksTaken: takesBreak ? 1 : 0, breaksSkipped: takesBreak ? 0 : 1))

            // Every third day an evening session abandoned after 10 minutes.
            if d % 3 == 0 {
                let evening = at(d, 20, 0)
                sessions.append(FocusSnapshot(
                    start: evening, end: evening.addingTimeInterval(10 * 60),
                    plannedMinutes: 25, actualMinutes: 10, completed: false))
            }
        }

        return DemoDataset(tasks: tasks, sleep: sleep, sessions: sessions, goalTarget: 3)
    }
}
