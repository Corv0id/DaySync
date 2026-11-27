import Foundation

public enum SleepSampleGrouper {
    /// Gaps shorter than this (waking briefly at night) stay inside the same night.
    public static let maxGap: TimeInterval = 60 * 60

    /// Turns "asleep" segments (as Apple Health stores them) into nights:
    /// sort by start, merge a segment into the current night when the gap is under `maxGap`,
    /// then each night runs from its first start to its last end.
    public static func nights(from segments: [DateInterval]) -> [SleepRecord] {
        var nights: [DateInterval] = []
        for segment in segments.sorted(by: { $0.start < $1.start }) {
            if let last = nights.last, segment.start.timeIntervalSince(last.end) < maxGap {
                nights[nights.count - 1] = DateInterval(start: last.start, end: max(last.end, segment.end))
            } else {
                nights.append(segment)
            }
        }
        return nights.map { SleepRecord(bedtime: $0.start, wakeTime: $0.end) }
    }
}
