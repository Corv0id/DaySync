import Foundation
import Observation
import UserNotifications
import DaySyncCore

/// The few notification calls the reminder needs. The real app uses `UNUserNotificationCenter`;
/// tests pass a fake, so the denied path can be tested without a system permission prompt.
protocol NotificationScheduling: Sendable {
    func requestPermission() async -> Bool
    func isPermissionDenied() async -> Bool
    func schedule(id: String, title: String, body: String, hour: Int, minute: Int) async throws
    func cancel(id: String)
}

/// Optional daily notification 15 minutes before the chosen bedtime. The app works the same without it.
@MainActor
@Observable
final class BedtimeReminder {
    static let requestID = "bedtime.reminder"
    static let deniedMessage = "Notifications are disabled. Enable them in Settings to get reminders."
    private static let onKey = "bedtimeReminder.on"
    private static let minutesKey = "bedtimeReminder.minutes"

    private(set) var isOn: Bool
    /// Bedtime in minutes after midnight (default 23:00).
    private(set) var bedtimeMinutes: Int
    /// Red when permission is refused, otherwise a confirmation.
    private(set) var errorMessage: String?
    private(set) var statusMessage: String?

    private let center: NotificationScheduling
    private let defaults: UserDefaults

    init(center: NotificationScheduling = SystemNotificationCenter(), defaults: UserDefaults = .standard) {
        self.center = center
        self.defaults = defaults
        isOn = defaults.bool(forKey: Self.onKey)
        bedtimeMinutes = defaults.object(forKey: Self.minutesKey) as? Int ?? 23 * 60
    }

    func turnOn() async {
        guard await center.requestPermission() else {
            showDenied()
            return
        }
        do {
            try await scheduleReminder()
            isOn = true
            errorMessage = nil
        } catch {
            isOn = false
            errorMessage = error.localizedDescription
        }
        save()
    }

    func turnOff() {
        center.cancel(id: Self.requestID)
        isOn = false
        statusMessage = nil
        errorMessage = nil
        save()
    }

    func setBedtime(minutes: Int) async {
        bedtimeMinutes = minutes
        save()
        if isOn { try? await scheduleReminder() }
    }

    /// If the user turned notifications off in iOS Settings, the switch must not claim the reminder is on.
    func refresh() async {
        if isOn, await center.isPermissionDenied() {
            center.cancel(id: Self.requestID)
            showDenied()
        }
    }

    private func scheduleReminder() async throws {
        let time = ReminderTime.before(bedtimeMinutes: bedtimeMinutes)
        try await center.schedule(id: Self.requestID, title: "Bedtime in 15 min",
                                  body: "Keep your sleep regular.", hour: time.hour, minute: time.minute)
        statusMessage = String(format: "You will be reminded at %02d:%02d every day.", time.hour, time.minute)
    }

    private func showDenied() {
        isOn = false
        statusMessage = nil
        errorMessage = Self.deniedMessage
        save()
    }

    private func save() {
        defaults.set(isOn, forKey: Self.onKey)
        defaults.set(bedtimeMinutes, forKey: Self.minutesKey)
    }
}

/// The real notification centre behind the protocol.
struct SystemNotificationCenter: NotificationScheduling {
    func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func isPermissionDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    func schedule(id: String, title: String, body: String, hour: Int, minute: Int) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        try await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
