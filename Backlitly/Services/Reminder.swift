import Foundation
import UserNotifications

/// Promemoria del mattino: notifica locale, senza server.
enum Reminder {
    private static let id = "riepilogo-mattino"

    static func enable(at time: Date) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard allowed else { return false }
        let content = UNMutableNotificationContent()
        content.title = "Le notizie di oggi"
        content.body = "Apri Backlitly per aggiornare i tuoi temi."
        content.sound = .default
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    static func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
