import Foundation
import SwiftData
import Testing
@testable import DaySync

/// Health import with fictional data only: no HealthKit, no permission prompt, no real device.
@MainActor
struct SleepImporterTests {
    private let now = Date(timeIntervalSince1970: 1_763_640_000)

    private struct EmptySource: HealthSleepSource {
        var isAvailable: Bool { true }
        func requestAccess() async throws {}
        func asleepSegments(from start: Date, to end: Date) async throws -> [DateInterval] { [] }
    }

    private struct FailingSource: HealthSleepSource {
        struct AccessError: Error {}
        var isAvailable: Bool { true }
        func requestAccess() async throws { throw AccessError() }
        func asleepSegments(from start: Date, to end: Date) async throws -> [DateInterval] { [] }
    }

    private func makeContext() throws -> ModelContext {
        let schema = Schema(DaySyncSchema.models)
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    @Test func importsValidNightsAndSkipsTheNap() async throws {
        let context = try makeContext()
        let result = try await SleepImporter.importNights(from: MockHealthSleepSource(), into: context, existing: [], now: now)
        #expect(result == SleepImporter.Result(imported: 3, skipped: 1))
        let saved = try context.fetch(FetchDescriptor<SleepEntry>())
        #expect(saved.count == 3)
        #expect(saved.allSatisfy { $0.source == "healthkit" })
    }

    @Test func importingAgainSkipsNightsAlreadySaved() async throws {
        let context = try makeContext()
        _ = try await SleepImporter.importNights(from: MockHealthSleepSource(), into: context, existing: [], now: now)
        let existing = try context.fetch(FetchDescriptor<SleepEntry>())
        let second = try await SleepImporter.importNights(from: MockHealthSleepSource(), into: context, existing: existing, now: now)
        #expect(second == SleepImporter.Result(imported: 0, skipped: 4))
        #expect(try context.fetchCount(FetchDescriptor<SleepEntry>()) == 3)
    }

    @Test func noDataGivesTheManualEntryHint() async throws {
        let context = try makeContext()
        let result = try await SleepImporter.importNights(from: EmptySource(), into: context, existing: [], now: now)
        #expect(SleepImporter.message(for: result) == "No sleep data found in Apple Health. You can add nights manually.")
    }

    @Test func accessErrorSavesNothing() async throws {
        let context = try makeContext()
        await #expect(throws: FailingSource.AccessError.self) {
            try await SleepImporter.importNights(from: FailingSource(), into: context, existing: [], now: now)
        }
        #expect(try context.fetchCount(FetchDescriptor<SleepEntry>()) == 0)
    }

    @Test func messageCountsNights() {
        #expect(SleepImporter.message(for: .init(imported: 1, skipped: 0)) == "Imported 1 night (0 skipped).")
        #expect(SleepImporter.message(for: .init(imported: 3, skipped: 1)) == "Imported 3 nights (1 skipped).")
    }
}
