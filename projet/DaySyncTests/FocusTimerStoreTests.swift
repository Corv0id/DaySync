import Foundation
import SwiftData
import Testing
import DaySyncCore
@testable import DaySync

/// The timer store must restore a running timer after a relaunch and log what finished while the app was closed.
@MainActor
struct FocusTimerStoreTests {
    private let t0 = Date(timeIntervalSince1970: 1_763_632_800)

    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "FocusTimerStoreTests-\(UUID().uuidString)")!
    }

    private func makeContext() throws -> ModelContext {
        let schema = Schema(DaySyncSchema.models)
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    @Test func runningTimerIsRestoredByANewStore() throws {
        let defaults = makeDefaults()
        let context = try makeContext()
        let taskID = UUID()
        FocusTimerStore(defaults: defaults).start(taskID: taskID, now: t0, in: context)

        let relaunched = FocusTimerStore(defaults: defaults)
        #expect(relaunched.phase == .focus)
        #expect(relaunched.timer.remaining(now: t0.addingTimeInterval(10 * 60)) == 15 * 60)
        #expect(relaunched.linkedTaskID == taskID)
    }

    @Test func chosenLengthSurvivesARelaunchAndIsIgnoredWhileRunning() throws {
        let defaults = makeDefaults()
        let context = try makeContext()
        let store = FocusTimerStore(defaults: defaults)
        store.setConfig(try FocusConfig.custom(focusMinutes: 40, breakMinutes: 8))
        #expect(FocusTimerStore(defaults: defaults).timer.config.focus == 40 * 60, "saved with the timer JSON")

        store.start(taskID: nil, now: t0, in: context)
        store.setConfig(.deepWork)
        #expect(store.timer.config.focus == 40 * 60, "a running block keeps its length")
        #expect(store.timer.remaining(now: t0) == 40 * 60)
    }

    @Test func catchUpLogsTheBlockAndItsBreakOnce() throws {
        let defaults = makeDefaults()
        let context = try makeContext()
        let store = FocusTimerStore(defaults: defaults)
        store.start(taskID: nil, now: t0, in: context)

        store.catchUp(now: t0.addingTimeInterval(40 * 60), in: context)
        store.catchUp(now: t0.addingTimeInterval(41 * 60), in: context)

        let sessions = try context.fetch(FetchDescriptor<FocusSession>())
        #expect(store.isIdle)
        #expect(sessions.count == 1)
        #expect(sessions.first?.completed == true)
        #expect(sessions.first?.actualMinutes == 25)
        #expect(sessions.first?.breaksTaken == 1)
    }
}
