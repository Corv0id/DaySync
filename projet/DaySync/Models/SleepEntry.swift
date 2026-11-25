import Foundation
import SwiftData
import DaySyncCore

@Model
final class SleepEntry {
    var id: UUID = UUID()
    var bedtime: Date
    var wakeTime: Date
    /// "manual", "healthkit" or "demo".
    var source: String = "manual"
    var createdAt: Date = Date()

    init(bedtime: Date, wakeTime: Date, source: String = "manual") {
        self.bedtime = bedtime
        self.wakeTime = wakeTime
        self.source = source
    }

    var record: SleepRecord {
        SleepRecord(bedtime: bedtime, wakeTime: wakeTime)
    }
}
