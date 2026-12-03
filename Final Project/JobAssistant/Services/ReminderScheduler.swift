import Foundation
import SwiftData
@preconcurrency import UserNotifications

/// Local task reminders (proposal: Messages and reminders).
/// - A deadline task that hasn't been acknowledged gets one reminder a day before the deadline.
/// - Acknowledged ≠ completed: acknowledging only stops that extra reminder; the task stays open.
/// - Completed tasks and rejections never get reminders.
/// Reminders are rescheduled from the current task state every time tasks change,
/// so a reminder never fires for something already done.
enum ReminderScheduler {
    nonisolated static let taskIDKey = "taskID"

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func identifier(for task: AppTask) -> String {
        "task-" + task.uid.uuidString
    }

    static func reschedule(_ tasks: [AppTask]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        // Settings → Notifications → Deadline reminders (on by default).
        guard UserDefaults.standard.object(forKey: "notify.deadlines") as? Bool ?? true else { return }
        for task in tasks where task.state == .open {
            guard let due = task.dueAt else { continue }
            let fireAt = due.addingTimeInterval(-24 * 3600)
            guard fireAt > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = task.title
            content.body = [task.application?.company, task.dueText].compactMap { $0 }.joined(separator: " · ")
            content.sound = .default
            content.userInfo = [taskIDKey: task.uid.uuidString]
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireAt)
            let request = UNNotificationRequest(identifier: identifier(for: task), content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            center.add(request)
        }
    }
}
