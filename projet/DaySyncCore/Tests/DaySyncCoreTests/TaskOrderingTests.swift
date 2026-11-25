import Foundation
import Testing
@testable import DaySyncCore

struct TaskOrderingTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private var day: Date { date(2026, 11, 20) }

    private func task(_ title: String, priority: Priority = .medium, scheduledStart: Date? = nil,
                      isDone: Bool = false) -> TaskSnapshot {
        TaskSnapshot(title: title, priority: priority, day: day, scheduledStart: scheduledStart,
                     durationMinutes: 30, isDone: isDone)
    }

    @Test func notDoneComesFirst() {
        let doneHigh = task("A", priority: .high, isDone: true)
        let notDoneLow = task("B", priority: .low)
        let result = TaskOrdering.sorted([doneHigh, notDoneLow])
        #expect(result.map(\.title) == ["B", "A"])
    }

    @Test func higherPriorityFirst() {
        let low = task("a", priority: .low)
        let medium = task("b", priority: .medium)
        let high = task("c", priority: .high)
        let result = TaskOrdering.sorted([low, medium, high])
        #expect(result.map(\.priority) == [.high, .medium, .low])
    }

    @Test func earlierSlotFirstAndNilLast() {
        let ten = task("x", scheduledStart: date(2026, 11, 20, 10))
        let eight = task("y", scheduledStart: date(2026, 11, 20, 8))
        let nilSlot = task("z", scheduledStart: nil)
        let result = TaskOrdering.sorted([ten, eight, nilSlot])
        #expect(result.map(\.title) == ["y", "x", "z"])
    }

    @Test func titleBreaksRemainingTies() {
        let apple = task("apple")
        let banana = task("Banana")
        let cherry = task("cherry")
        let result = TaskOrdering.sorted([cherry, banana, apple])
        #expect(result.map(\.title) == ["apple", "Banana", "cherry"])
    }

    @Test func goalProgressClamps() {
        #expect(TaskOrdering.goalProgress(doneCount: 2, target: 4) == 0.5)
        #expect(TaskOrdering.goalProgress(doneCount: 5, target: 4) == 1)
        #expect(TaskOrdering.goalProgress(doneCount: 0, target: 4) == 0)
        #expect(TaskOrdering.goalProgress(doneCount: 3, target: 0) == 0)
        #expect(TaskOrdering.goalProgress(doneCount: -1, target: 4) == 0)
    }
}
