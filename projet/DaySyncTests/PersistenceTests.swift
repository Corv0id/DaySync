import Foundation
import SwiftData
import Testing
import DaySyncCore
@testable import DaySync

/// TC6: data written to the on-disk store is still there after the container is released and reopened,
/// which is what happens when the app is fully closed and launched again (M7).
@MainActor
struct PersistenceTests {
    @Test func taskSurvivesContainerReload() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let storeURL = folder.appendingPathComponent("TC6.store")
        let day = Date(timeIntervalSince1970: 1_763_596_800)

        do {
            let container = try makeContainer(at: storeURL)
            let context = ModelContext(container)
            context.insert(TaskItem(title: "Persist me", priority: .high, day: day, durationMinutes: 30))
            try context.save()
        }

        let reopened = try makeContainer(at: storeURL)
        let tasks = try ModelContext(reopened).fetch(FetchDescriptor<TaskItem>())
        #expect(tasks.count == 1)
        #expect(tasks.first?.title == "Persist me")
        #expect(tasks.first?.priority == .high)
    }

    private func makeContainer(at url: URL) throws -> ModelContainer {
        let schema = Schema(DaySyncSchema.models)
        return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
    }
}
