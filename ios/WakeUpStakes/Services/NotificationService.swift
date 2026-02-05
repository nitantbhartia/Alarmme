import Foundation
import UserNotifications
import UIKit

class NotificationService: NSObject, ObservableObject {
    static let shared = NotificationService()

    @Published var isAuthorized = false

    private let notificationCenter = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        notificationCenter.delegate = self
        checkAuthorizationStatus()
    }

    // MARK: - Authorization

    func requestAuthorization() async -> Bool {
        do {
            let options: UNAuthorizationOptions = [.alert, .sound, .badge, .criticalAlert]
            let granted = try await notificationCenter.requestAuthorization(options: options)
            await MainActor.run {
                isAuthorized = granted
            }
            return granted
        } catch {
            print("Notification authorization error: \(error)")
            return false
        }
    }

    private func checkAuthorizationStatus() {
        notificationCenter.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    // MARK: - Alarm Scheduling

    func scheduleAlarm(_ alarm: Alarm) async {
        guard alarm.isActive else { return }

        // Remove existing notifications for this alarm
        await cancelNotifications(forAlarmId: alarm.id)

        let content = UNMutableNotificationContent()
        content.title = "Wake Up Stakes"
        content.body = "Time to wake up! Snooze costs $\(NSDecimalNumber(decimal: alarm.stakeAmount).stringValue)"
        content.sound = .defaultCritical
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = "ALARM_CATEGORY"
        content.userInfo = ["alarmId": alarm.id]

        // Schedule for each day of the week
        for day in alarm.days {
            var dateComponents = DateComponents()
            dateComponents.weekday = day.calendarValue
            dateComponents.hour = alarm.hour
            dateComponents.minute = alarm.minute

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: dateComponents,
                repeats: true
            )

            let request = UNNotificationRequest(
                identifier: "\(alarm.id)-\(day.rawValue)",
                content: content,
                trigger: trigger
            )

            do {
                try await notificationCenter.add(request)
            } catch {
                print("Failed to schedule alarm notification: \(error)")
            }
        }
    }

    func scheduleSnooze(alarmId: String, minutes: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "Snooze Over"
        content.body = "Time to get up for real this time!"
        content.sound = .defaultCritical
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = "ALARM_CATEGORY"
        content.userInfo = ["alarmId": alarmId, "isSnooze": true]

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(minutes * 60),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: "\(alarmId)-snooze",
            content: content,
            trigger: trigger
        )

        do {
            try await notificationCenter.add(request)
        } catch {
            print("Failed to schedule snooze notification: \(error)")
        }
    }

    func cancelNotifications(forAlarmId alarmId: String) async {
        let identifiers = Weekday.allCases.map { "\(alarmId)-\($0.rawValue)" } + ["\(alarmId)-snooze"]
        notificationCenter.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func cancelAllAlarmNotifications() async {
        notificationCenter.removeAllPendingNotificationRequests()
    }

    // MARK: - Notification Categories

    func registerCategories() {
        let wakeUpAction = UNNotificationAction(
            identifier: "WAKE_UP_ACTION",
            title: "I'm Up!",
            options: [.foreground]
        )

        let snooze5Action = UNNotificationAction(
            identifier: "SNOOZE_5_ACTION",
            title: "Snooze 5 min ($)",
            options: [.foreground]
        )

        let snooze10Action = UNNotificationAction(
            identifier: "SNOOZE_10_ACTION",
            title: "Snooze 10 min ($)",
            options: [.foreground]
        )

        let alarmCategory = UNNotificationCategory(
            identifier: "ALARM_CATEGORY",
            actions: [wakeUpAction, snooze5Action, snooze10Action],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )

        notificationCenter.setNotificationCategories([alarmCategory])
    }

    // MARK: - Pre-Alarm Reminder

    func schedulePreAlarmReminder(_ alarm: Alarm, minutesBefore: Int = 2) async {
        let content = UNMutableNotificationContent()
        content.title = "Alarm Soon"
        content.body = "Your alarm goes off in \(minutesBefore) minutes"
        content.sound = .default

        for day in alarm.days {
            var dateComponents = DateComponents()
            dateComponents.weekday = day.calendarValue
            dateComponents.hour = alarm.hour
            dateComponents.minute = max(0, alarm.minute - minutesBefore)

            // Handle hour rollover
            if alarm.minute < minutesBefore {
                dateComponents.hour = max(0, alarm.hour - 1)
                dateComponents.minute = 60 + alarm.minute - minutesBefore
            }

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: dateComponents,
                repeats: true
            )

            let request = UNNotificationRequest(
                identifier: "\(alarm.id)-reminder-\(day.rawValue)",
                content: content,
                trigger: trigger
            )

            try? await notificationCenter.add(request)
        }
    }
}

// MARK: - UNUserNotificationCenterDelegate
extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let userInfo = notification.request.content.userInfo

        if let alarmId = userInfo["alarmId"] as? String {
            // Post notification to trigger alarm screen
            NotificationCenter.default.post(
                name: .alarmTriggered,
                object: nil,
                userInfo: ["alarmId": alarmId]
            )
        }

        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        guard let alarmId = userInfo["alarmId"] as? String else {
            completionHandler()
            return
        }

        switch response.actionIdentifier {
        case "WAKE_UP_ACTION":
            NotificationCenter.default.post(
                name: .alarmDismissed,
                object: nil,
                userInfo: ["alarmId": alarmId, "wokeUp": true]
            )

        case "SNOOZE_5_ACTION":
            NotificationCenter.default.post(
                name: .alarmSnoozed,
                object: nil,
                userInfo: ["alarmId": alarmId, "duration": 5]
            )

        case "SNOOZE_10_ACTION":
            NotificationCenter.default.post(
                name: .alarmSnoozed,
                object: nil,
                userInfo: ["alarmId": alarmId, "duration": 10]
            )

        case UNNotificationDefaultActionIdentifier:
            NotificationCenter.default.post(
                name: .alarmTriggered,
                object: nil,
                userInfo: ["alarmId": alarmId]
            )

        default:
            break
        }

        completionHandler()
    }
}

// MARK: - Additional Notification Names
extension Notification.Name {
    static let alarmDismissed = Notification.Name("alarmDismissed")
    static let alarmSnoozed = Notification.Name("alarmSnoozed")
}
