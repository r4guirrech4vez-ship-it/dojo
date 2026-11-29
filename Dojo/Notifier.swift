import Foundation
import UserNotifications

/// Avisos locales: no necesitan servidor ni cuenta de pago.
enum Notifier {
    static func pedirPermiso() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func programar(id: String, titulo: String, cuerpo: String, fecha: Date) {
        guard fecha > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = titulo
        content.body = cuerpo
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fecha)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancelar(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    static func cancel(id: String) { cancelar(id: id) }

    /// Aviso fijo de cada noche para cerrar el día.
    static func programarCierreDiario(hora: Int = 21, minuto: Int = 30) {
        let content = UNMutableNotificationContent()
        content.title = "Cierra tu día"
        content.body = "Registra tus 24 horas: cada hora sin registrar resta 10 XP. Planifica las tareas de mañana para que valgan el 100%."
        content.sound = .default
        var comps = DateComponents()
        comps.hour = hora
        comps.minute = minuto
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: "cierre-diario", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
