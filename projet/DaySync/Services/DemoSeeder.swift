import Foundation
import SwiftData
import DaySyncCore

/// Inserts the deterministic demo dataset into the SwiftData store.
@MainActor
enum DemoSeeder {
    /// Deletes every persisted model, then saves.
    static func deleteAll(in context: ModelContext) throws {
        try context.delete(model: TaskItem.self)
        try context.delete(model: SleepEntry.self)
        try context.delete(model: FocusSession.self)
        try context.delete(model: DailyGoal.self)
        try context.save()
    }

    /// Replaces the whole store with the demo dataset.
    static func loadDemo(in context: ModelContext, now: Date = .now, calendar: Calendar = .current) throws {
        try deleteAll(in: context)
        let data = DemoData.make(reference: now, calendar: calendar)

        for task in data.tasks {
            context.insert(TaskItem(
                id: task.id, title: task.title, priority: task.priority, day: task.day,
                scheduledStart: task.scheduledStart, durationMinutes: task.durationMinutes,
                isDone: task.isDone, completedAt: task.completedAt))
        }

        for night in data.sleep {
            context.insert(SleepEntry(bedtime: night.bedtime, wakeTime: night.wakeTime, source: "demo"))
        }

        for session in data.sessions {
            context.insert(FocusSession(
                start: session.start, end: session.end, plannedMinutes: session.plannedMinutes,
                actualMinutes: session.actualMinutes, completed: session.completed,
                breaksTaken: session.breaksTaken, breaksSkipped: session.breaksSkipped))
        }

        var seenDays = Set<Date>()
        for task in data.tasks {
            let day = calendar.startOfDay(for: task.day)
            if seenDays.insert(day).inserted {
                context.insert(DailyGoal(day: day, targetTasks: data.goalTarget))
            }
        }

        try context.save()
    }
}
