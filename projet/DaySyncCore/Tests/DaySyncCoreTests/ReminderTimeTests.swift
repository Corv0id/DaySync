import Testing
@testable import DaySyncCore

struct ReminderTimeTests {
    @Test func fifteenMinutesBeforeAnEveningBedtime() {
        let time = ReminderTime.before(bedtimeMinutes: 23 * 60)
        #expect(time.hour == 22 && time.minute == 45)
    }

    @Test func wrapsBackPastMidnight() {
        let afterMidnight = ReminderTime.before(bedtimeMinutes: 10)
        #expect(afterMidnight.hour == 23 && afterMidnight.minute == 55)
        let atMidnight = ReminderTime.before(bedtimeMinutes: 0)
        #expect(atMidnight.hour == 23 && atMidnight.minute == 45)
    }

    @Test func customLeadTime() {
        let time = ReminderTime.before(bedtimeMinutes: 22 * 60 + 30, lead: 60)
        #expect(time.hour == 21 && time.minute == 30)
    }
}
