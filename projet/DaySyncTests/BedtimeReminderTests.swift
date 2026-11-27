import Foundation
import Testing
@testable import DaySync

/// Stand-in for the notification centre: answers the permission question and records what was scheduled.
final class FakeNotificationCenter: NotificationScheduling, @unchecked Sendable {
    var grants: Bool
    var denied = false
    var scheduled: [String: (hour: Int, minute: Int)] = [:]

    init(grants: Bool) { self.grants = grants }

    func requestPermission() async -> Bool { grants }
    func isPermissionDenied() async -> Bool { denied }
    func schedule(id: String, title: String, body: String, hour: Int, minute: Int) async throws {
        scheduled[id] = (hour, minute)
    }
    func cancel(id: String) { scheduled[id] = nil }
}

@MainActor
struct BedtimeReminderTests {
    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "BedtimeReminderTests-\(UUID().uuidString)")!
    }

    // Negative case (M5): permission refused → switch back off, visible message, nothing scheduled.
    @Test func deniedPermissionShowsMessageAndSchedulesNothing() async {
        let center = FakeNotificationCenter(grants: false)
        let reminder = BedtimeReminder(center: center, defaults: makeDefaults())
        await reminder.turnOn()
        #expect(reminder.isOn == false)
        #expect(reminder.errorMessage == "Notifications are disabled. Enable them in Settings to get reminders.")
        #expect(center.scheduled.isEmpty)
    }

    @Test func grantedPermissionSchedulesFifteenMinutesBeforeBedtime() async {
        let center = FakeNotificationCenter(grants: true)
        let reminder = BedtimeReminder(center: center, defaults: makeDefaults())
        await reminder.turnOn()
        #expect(reminder.isOn)
        #expect(reminder.errorMessage == nil)
        #expect(center.scheduled[BedtimeReminder.requestID]?.hour == 22)
        #expect(center.scheduled[BedtimeReminder.requestID]?.minute == 45)
    }

    @Test func turningOffCancelsTheNotification() async {
        let center = FakeNotificationCenter(grants: true)
        let reminder = BedtimeReminder(center: center, defaults: makeDefaults())
        await reminder.turnOn()
        reminder.turnOff()
        #expect(reminder.isOn == false)
        #expect(center.scheduled.isEmpty)
    }

    @Test func changingBedtimeReschedules() async {
        let center = FakeNotificationCenter(grants: true)
        let reminder = BedtimeReminder(center: center, defaults: makeDefaults())
        await reminder.turnOn()
        await reminder.setBedtime(minutes: 10)
        #expect(center.scheduled[BedtimeReminder.requestID]?.hour == 23)
        #expect(center.scheduled[BedtimeReminder.requestID]?.minute == 55)
    }

    @Test func permissionRevokedInSettingsTurnsTheSwitchOff() async {
        let center = FakeNotificationCenter(grants: true)
        let defaults = makeDefaults()
        await BedtimeReminder(center: center, defaults: defaults).turnOn()
        center.denied = true

        let reopened = BedtimeReminder(center: center, defaults: defaults)
        #expect(reopened.isOn, "the saved state says on")
        await reopened.refresh()
        #expect(reopened.isOn == false)
        #expect(reopened.errorMessage == BedtimeReminder.deniedMessage)
        #expect(center.scheduled.isEmpty)
    }
}
