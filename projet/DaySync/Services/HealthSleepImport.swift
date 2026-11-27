import Foundation
import HealthKit
import SwiftData
import DaySyncCore

/// Where imported sleep comes from. The real app reads Apple Health; tests and simulator demos use fictional data.
protocol HealthSleepSource: Sendable {
    var isAvailable: Bool { get }
    func requestAccess() async throws
    /// "Asleep" segments between the two dates (in bed and awake segments are left out).
    func asleepSegments(from start: Date, to end: Date) async throws -> [DateInterval]
}

enum HealthSleepSources {
    /// `-mockHealthData` (UI tests, simulator demo) swaps Apple Health for fictional nights.
    static func make() -> HealthSleepSource {
        ProcessInfo.processInfo.arguments.contains("-mockHealthData") ? MockHealthSleepSource() : HealthKitSleepSource()
    }
}

/// Read-only access to Apple Health sleep data. Needs a real iPhone with sleep data to return anything useful.
struct HealthKitSleepSource: HealthSleepSource {
    private let store = HKHealthStore()
    private let sleepType = HKCategoryType(.sleepAnalysis)

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async throws {
        try await store.requestAuthorization(toShare: [], read: [sleepType])
    }

    func asleepSegments(from start: Date, to end: Date) async throws -> [DateInterval] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: sleepType, predicate: predicate)],
                                            sortDescriptors: [SortDescriptor(\.startDate)])
        let asleepValues = HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue)
        return try await query.result(for: store)
            .filter { asleepValues.contains($0.value) }
            .map { DateInterval(start: $0.startDate, end: $0.endDate) }
    }
}

/// Fictional nights for the 3 days before today, split in two segments each, plus one short nap.
struct MockHealthSleepSource: HealthSleepSource {
    var isAvailable: Bool { true }

    func requestAccess() async throws {}

    func asleepSegments(from start: Date, to end: Date) async throws -> [DateInterval] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: end)
        func at(_ day: Date, _ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }
        var segments: [DateInterval] = []
        for daysAgo in 1...3 {
            let wakeDay = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            let evening = calendar.date(byAdding: .day, value: -1, to: wakeDay) ?? wakeDay
            segments.append(DateInterval(start: at(evening, 23, 10), end: at(wakeDay, 2, 0)))
            segments.append(DateInterval(start: at(wakeDay, 2, 20), end: at(wakeDay, 6, 50)))
        }
        let napDay = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        segments.append(DateInterval(start: at(napDay, 14, 0), end: at(napDay, 14, 30)))
        return segments
    }
}

@MainActor
enum SleepImporter {
    struct Result: Equatable {
        var imported: Int
        var skipped: Int
    }

    /// Reads the last 14 days, groups segments into nights, and saves each night that passes the same
    /// checks as manual entry (SleepValidator); too short, future and already-saved nights are skipped.
    static func importNights(from source: HealthSleepSource, into context: ModelContext, existing: [SleepEntry],
                             now: Date = .now, calendar: Calendar = .current) async throws -> Result {
        try await source.requestAccess()
        let start = calendar.date(byAdding: .day, value: -14, to: now) ?? now
        let segments = try await source.asleepSegments(from: start, to: now)

        var wakeDays = existing.map { calendar.startOfDay(for: $0.wakeTime) }
        var result = Result(imported: 0, skipped: 0)
        for night in SleepSampleGrouper.nights(from: segments) {
            do {
                let record = try SleepValidator.validate(bedtime: night.bedtime, wakeTime: night.wakeTime, now: now,
                                                         existingWakeDays: wakeDays, calendar: calendar)
                context.insert(SleepEntry(bedtime: record.bedtime, wakeTime: record.wakeTime, source: "healthkit"))
                wakeDays.append(calendar.startOfDay(for: record.wakeTime))
                result.imported += 1
            } catch {
                result.skipped += 1
            }
        }
        return result
    }

    static func message(for result: Result) -> String {
        if result.imported == 0 && result.skipped == 0 {
            // HealthKit never says whether reading was refused, so "nothing found" covers both cases.
            return "No sleep data found in Apple Health. You can add nights manually."
        }
        let nights = result.imported == 1 ? "night" : "nights"
        return "Imported \(result.imported) \(nights) (\(result.skipped) skipped)."
    }
}
