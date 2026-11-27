import Foundation
import SwiftData
import Testing
@testable import DaySync

/// Loading the demo twice must replace the data, not duplicate it, and "Delete all data" must empty every model.
@MainActor
struct DemoSeederTests {
    private let now = Date(timeIntervalSince1970: 1_763_640_000)

    private func makeContext() throws -> ModelContext {
        let schema = Schema(DaySyncSchema.models)
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func counts(_ context: ModelContext) throws -> [Int] {
        [try context.fetchCount(FetchDescriptor<TaskItem>()),
         try context.fetchCount(FetchDescriptor<SleepEntry>()),
         try context.fetchCount(FetchDescriptor<FocusSession>()),
         try context.fetchCount(FetchDescriptor<DailyGoal>())]
    }

    @Test func loadingTwiceReplacesInsteadOfDuplicating() throws {
        let context = try makeContext()
        try DemoSeeder.loadDemo(in: context, now: now)
        let first = try counts(context)
        try DemoSeeder.loadDemo(in: context, now: now)
        #expect(try counts(context) == first)
        #expect(first[0] > 0 && first[1] > 0 && first[2] > 0 && first[3] > 0)
    }

    @Test func deleteAllEmptiesEveryModel() throws {
        let context = try makeContext()
        try DemoSeeder.loadDemo(in: context, now: now)
        try DemoSeeder.deleteAll(in: context)
        #expect(try counts(context) == [0, 0, 0, 0])
    }
}
