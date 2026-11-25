import Foundation

public enum TaskOrdering {
    /// Not-done first; then priority high→low; then scheduledStart ascending (nil last); then title A→Z.
    public static func sorted(_ tasks: [TaskSnapshot]) -> [TaskSnapshot] {
        tasks.sorted { a, b in
            if a.isDone != b.isDone { return !a.isDone }
            if a.priority != b.priority { return a.priority > b.priority }
            // scheduledStart ascending, nil last; equal or both-nil falls through to title.
            if let sa = a.scheduledStart, let sb = b.scheduledStart {
                if sa != sb { return sa < sb }
            } else if a.scheduledStart == nil, b.scheduledStart != nil {
                return false
            } else if a.scheduledStart != nil, b.scheduledStart == nil {
                return true
            }
            return a.title.localizedStandardCompare(b.title) == .orderedAscending
        }
    }

    /// done / target clamped to 0...1; target <= 0 → 0.
    public static func goalProgress(doneCount: Int, target: Int) -> Double {
        guard target > 0 else { return 0 }
        return min(1, max(0, Double(doneCount) / Double(target)))
    }
}
