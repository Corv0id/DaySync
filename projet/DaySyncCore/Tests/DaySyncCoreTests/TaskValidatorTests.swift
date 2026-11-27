import Foundation
import Testing
@testable import DaySyncCore

struct TaskValidatorTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private var day: Date { date(2026, 11, 20) }

    private func draft(_ title: String, duration: Int = 30) -> TaskDraft {
        TaskDraft(title: title, priority: .medium, day: day, durationMinutes: duration)
    }

    @Test func emptyTitleIsRejected() throws {
        #expect(throws: ValidationError.emptyTitle) {
            try TaskValidator.validate(draft("   ", duration: 30), existingTitlesSameDay: [])
        }
        #expect(ValidationError.emptyTitle.message == "Title can't be empty.")
    }

    @Test func titleOfOnlyTabsAndNewlinesIsRejected() throws {
        #expect(throws: ValidationError.emptyTitle) {
            try TaskValidator.validate(draft("\t\n  \n", duration: 30), existingTitlesSameDay: [])
        }
    }

    @Test func validDraftIsTrimmed() throws {
        let result = try TaskValidator.validate(draft("  Revise algorithms  "), existingTitlesSameDay: [])
        #expect(result.title == "Revise algorithms")
        #expect(result.priority == .medium)
        #expect(result.day == day)
        #expect(result.durationMinutes == 30)
    }

    @Test func titleOf80CharsIsAccepted() throws {
        let title = String(repeating: "a", count: TaskValidator.maxTitleLength)
        let result = try TaskValidator.validate(draft(title), existingTitlesSameDay: [])
        #expect(result.title == title)
    }

    @Test func titleOf81CharsIsRejected() throws {
        let title = String(repeating: "a", count: TaskValidator.maxTitleLength + 1)
        #expect(throws: ValidationError.titleTooLong(max: TaskValidator.maxTitleLength)) {
            try TaskValidator.validate(draft(title), existingTitlesSameDay: [])
        }
    }

    @Test func durationBoundaries() throws {
        #expect(throws: ValidationError.durationOutOfRange(min: 5, max: 480)) {
            try TaskValidator.validate(draft("Work", duration: 4), existingTitlesSameDay: [])
        }
        #expect(throws: ValidationError.durationOutOfRange(min: 5, max: 480)) {
            try TaskValidator.validate(draft("Work", duration: 481), existingTitlesSameDay: [])
        }
        #expect(try TaskValidator.validate(draft("Work", duration: 5), existingTitlesSameDay: []).durationMinutes == 5)
        #expect(try TaskValidator.validate(draft("Work", duration: 480), existingTitlesSameDay: []).durationMinutes == 480)
    }

    @Test func duplicateTitleIsCaseAndSpaceInsensitive() throws {
        #expect(throws: ValidationError.duplicateTitle) {
            try TaskValidator.validate(draft(" gym "), existingTitlesSameDay: ["Gym"])
        }
        let result = try TaskValidator.validate(draft("Gym session"), existingTitlesSameDay: ["Gym"])
        #expect(result.title == "Gym session")
    }

    @Test func emptyTitleIsCheckedBeforeDuration() throws {
        #expect(throws: ValidationError.emptyTitle) {
            try TaskValidator.validate(draft("", duration: 0), existingTitlesSameDay: [])
        }
    }

    @Test func goalRange() throws {
        #expect(throws: ValidationError.goalOutOfRange(min: 1, max: 20)) {
            try TaskValidator.validateGoal(0)
        }
        #expect(throws: ValidationError.goalOutOfRange(min: 1, max: 20)) {
            try TaskValidator.validateGoal(21)
        }
        #expect(try TaskValidator.validateGoal(1) == 1)
        #expect(try TaskValidator.validateGoal(20) == 20)
    }
}
