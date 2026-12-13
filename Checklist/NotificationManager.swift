import Foundation
import UserNotifications

/// Notifiche locali: funzionano anche con un'app installata con Apple ID gratuito.
enum NotificationManager {
    /// Chiede il permesso la prima volta che imposti un promemoria.
    static func requestAuthorization() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Programma (o riprogramma) la notifica. La toglie se è completata, senza promemoria o già passata.
    static func schedule(for task: TaskItem) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [task.notificationID])

        guard !task.isDone, let fireDate = task.reminderDate, fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = task.title
        if !task.notes.isEmpty {
            content.body = task.notes
        } else if let name = task.category?.name {
            content.body = name
        } else {
            content.body = "Promemoria"
        }
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: task.notificationID, content: content, trigger: trigger))
    }

    static func cancel(for task: TaskItem) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [task.notificationID])
    }
}
