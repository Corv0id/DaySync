import Foundation

public enum TaskValidator {
    public static let maxTitleLength = 80
    public static let durationRange = 5...480
    public static let goalRange = 1...20

    /// Returns a cleaned draft (title trimmed) or throws the first ValidationError found.
    public static func validate(_ draft: TaskDraft, existingTitlesSameDay: [String]) throws -> TaskDraft {
        let trimmed = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            throw ValidationError.emptyTitle
        }
        if trimmed.count > maxTitleLength {
            throw ValidationError.titleTooLong(max: maxTitleLength)
        }
        if !durationRange.contains(draft.durationMinutes) {
            throw ValidationError.durationOutOfRange(min: durationRange.lowerBound, max: durationRange.upperBound)
        }
        let normalized = trimmed.lowercased()
        let existing = Set(existingTitlesSameDay.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        if existing.contains(normalized) {
            throw ValidationError.duplicateTitle
        }
        return TaskDraft(title: trimmed, priority: draft.priority, day: draft.day,
                         scheduledStart: draft.scheduledStart, durationMinutes: draft.durationMinutes)
    }

    public static func validateGoal(_ targetTasks: Int) throws -> Int {
        guard goalRange.contains(targetTasks) else {
            throw ValidationError.goalOutOfRange(min: goalRange.lowerBound, max: goalRange.upperBound)
        }
        return targetTasks
    }
}
