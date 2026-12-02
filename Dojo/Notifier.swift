import Foundation
import UserNotifications

/// Avisos locales: no necesitan servidor ni cuenta de pago.
enum Notifier {
    static func pedirPermiso() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// Aviso insistente: a la hora, y se repite a los 10 y 20 minutos hasta que se complete o anule.
    static func programar(id: String, titulo: String, cuerpo: String, fecha: Date) {
        let repeticiones: [(sufijo: String, minutos: Int, titulo: String)] = [
            ("", 0, titulo),
            ("-r1", 10, "Sigue pendiente"),
            ("-r2", 20, "Última llamada: complétala o pierdes la XP")
        ]
        // iOS guarda como máximo 64 avisos pendientes: lo lejano se programa al abrir la app (Game.reponerAvisos).
        guard fecha < Date().addingTimeInterval(Game.ventanaAvisos) else { return }
        for r in repeticiones {
            let cuando = fecha.addingTimeInterval(Double(r.minutos) * 60)
            guard cuando > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = r.titulo
            content.body = cuerpo
            content.sound = .default
            content.interruptionLevel = .timeSensitive
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id + r.sufijo, content: content, trigger: trigger))
        }
    }

    static func cancelar(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id, id + "-r1", id + "-r2"])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [id, id + "-r1", id + "-r2"])
    }

    // MARK: Avisos de "vas perdiendo el día"

    static var avisosPeligro: Bool {
        get { UserDefaults.standard.object(forKey: "avisosPeligro") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "avisosPeligro") }
    }

    /// Programa para los próximos 7 días avisos a las 18:00 y 20:30 si el día no está cumplido.
    /// Para hoy, solo si todavía no llegas a la meta.
    static func programarPeligro(xpHoy: Int) {
        let centro = UNUserNotificationCenter.current()
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        var ids: [String] = []
        for d in 0..<8 {
            for h in [(18, 0), (20, 30)] {
                ids.append("peligro-\(d)-\(h.0)")
            }
        }
        centro.removePendingNotificationRequests(withIdentifiers: ids)
        guard avisosPeligro else { return }
        for d in 0..<2 {
            if d == 0 && xpHoy >= Game.metaDiaria { continue }
            guard let dia = cal.date(byAdding: .day, value: d, to: hoy) else { continue }
            for (hora, minuto) in [(18, 0), (20, 30)] {
                guard let cuando = cal.date(bySettingHour: hora, minute: minuto, second: 0, of: dia), cuando > Date() else { continue }
                let content = UNMutableNotificationContent()
                if hora == 18 {
                    content.title = "Vas perdiendo el día"
                    content.body = d == 0
                        ? "Llevas \(xpHoy) de \(Game.metaDiaria) XP. Te quedan horas para cumplir y no cortar la racha."
                        : "Si no llegas a \(Game.metaDiaria) XP hoy, se corta tu racha. Abre Dojo y revisa qué te falta."
                } else {
                    content.title = "Última oportunidad de hoy"
                    content.body = "Tu racha y tu consistencia dependen de lo que hagas antes de dormir."
                }
                content.sound = .default
                content.interruptionLevel = .timeSensitive
                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                centro.add(UNNotificationRequest(identifier: "peligro-\(d)-\(hora)", content: content, trigger: trigger))
            }
        }
    }

    static func cancel(id: String) { cancelar(id: id) }

    /// Aviso fijo de cada noche para cerrar el día.
    static func programarCierreDiario(hora: Int = 21, minuto: Int = 30) {
        let content = UNMutableNotificationContent()
        content.title = "Cierra tu día"
        content.body = "Registra tus horas (2 h de tolerancia; cada hora extra sin registrar resta 10 XP) y confirma tu día limpio. Planifica las tareas de mañana para que valgan el 100%."
        content.sound = .default
        var comps = DateComponents()
        comps.hour = hora
        comps.minute = minuto
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: "cierre-diario", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
