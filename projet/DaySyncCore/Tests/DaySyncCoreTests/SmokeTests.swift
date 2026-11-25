import Testing
@testable import DaySyncCore

struct SmokeTests {
    @Test func priorityIsOrderedLowToHigh() {
        #expect(Priority.low < Priority.medium)
        #expect(Priority.medium < Priority.high)
        #expect(Priority.allCases.max() == .high)
    }

    @Test func emptyTitleMessageIsUserFacing() {
        #expect(ValidationError.emptyTitle.message == "Title can't be empty.")
        #expect(ValidationError.goalOutOfRange(min: 1, max: 20).message == "Daily goal must be between 1 and 20 tasks.")
    }
}
