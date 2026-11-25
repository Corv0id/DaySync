import Foundation
import Testing
import DaySyncCore
@testable import DaySync

struct ModelSnapshotTests {
    @Test func taskSnapshotCopiesEveryField() {
        let day = Date(timeIntervalSince1970: 1_763_596_800)
        let item = TaskItem(title: "Revise algorithms", priority: .high, day: day, durationMinutes: 45)
        item.isDone = true
        let snapshot = item.snapshot
        #expect(snapshot.id == item.id)
        #expect(snapshot.title == "Revise algorithms")
        #expect(snapshot.priority == .high)
        #expect(snapshot.durationMinutes == 45)
        #expect(snapshot.isDone)
    }

    @Test func unknownPriorityFallsBackToMedium() {
        let item = TaskItem(title: "Gym", priority: .low, day: .now, durationMinutes: 30)
        item.priorityRaw = 99
        #expect(item.priority == .medium)
    }
}
