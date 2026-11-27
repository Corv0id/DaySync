import Foundation

public enum ReminderTime {
    /// The clock time `lead` minutes before a bedtime given in minutes after midnight,
    /// wrapping past midnight (bedtime 00:10 → reminder 23:55 the evening before).
    public static func before(bedtimeMinutes: Int, lead: Int = 15) -> (hour: Int, minute: Int) {
        let total = ((bedtimeMinutes - lead) % 1440 + 1440) % 1440
        return (total / 60, total % 60)
    }
}
