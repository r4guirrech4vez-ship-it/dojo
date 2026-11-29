import Foundation
import SwiftUI
import AlarmKit

/// Datos extra de las alarmas de Dojo (AlarmKit exige un tipo propio).
@available(iOS 26.0, *)
struct DojoAlarma: AlarmMetadata {
    var motivo: String = ""
}

/// Alarmas de verdad (iOS 26): suenan a pantalla completa aunque el teléfono esté en silencio o en concentración.
/// En iOS anteriores todo esto no hace nada y quedan solo los avisos normales.
enum Alarmas {
    static var disponibles: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }

    /// Pide permiso. Devuelve true si quedó autorizado.
    @MainActor
    static func pedirPermiso() async -> Bool {
        guard #available(iOS 26.0, *) else { return false }
        let manager = AlarmManager.shared
        switch manager.authorizationState {
        case .authorized:
            return true
        case .denied:
            return false
        default:
            let estado = (try? await manager.requestAuthorization()) ?? .denied
            return estado == .authorized
        }
    }

    /// Programa una alarma única para una fecha. Devuelve el id para poder cancelarla.
    @MainActor
    static func programar(titulo: String, fecha: Date) async -> String? {
        guard #available(iOS 26.0, *), fecha > Date() else { return nil }
        guard await pedirPermiso() else { return nil }
        let id = UUID()
        do {
            try await AlarmManager.shared.schedule(id: id, configuration: configuracion(titulo: titulo, horario: .fixed(fecha)))
            return id.uuidString
        } catch {
            return nil
        }
    }

    static func cancelar(_ id: String) {
        guard #available(iOS 26.0, *), let uuid = UUID(uuidString: id) else { return }
        try? AlarmManager.shared.cancel(id: uuid)
    }

    // MARK: Alarma diaria de cierre del día

    private static let claveCierre = "alarmaCierreID"

    static var cierreActiva: Bool {
        UserDefaults.standard.string(forKey: claveCierre) != nil
    }

    @MainActor
    static func activarCierre(hora: Int, minuto: Int) async -> Bool {
        guard #available(iOS 26.0, *) else { return false }
        desactivarCierre()
        guard await pedirPermiso() else { return false }
        let id = UUID()
        let relativo = Alarm.Schedule.Relative(
            time: .init(hour: hora, minute: minuto),
            repeats: .weekly([.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday])
        )
        do {
            try await AlarmManager.shared.schedule(
                id: id,
                configuration: configuracion(titulo: "Cierra tu día en Dojo", horario: .relative(relativo))
            )
            UserDefaults.standard.set(id.uuidString, forKey: claveCierre)
            return true
        } catch {
            return false
        }
    }

    static func desactivarCierre() {
        if let id = UserDefaults.standard.string(forKey: claveCierre) {
            cancelar(id)
        }
        UserDefaults.standard.removeObject(forKey: claveCierre)
    }

    @available(iOS 26.0, *)
    private static func configuracion(titulo: String, horario: Alarm.Schedule) -> AlarmManager.AlarmConfiguration<DojoAlarma> {
        let alerta = AlarmPresentation.Alert(
            title: LocalizedStringResource(stringLiteral: titulo),
            stopButton: AlarmButton(text: "Oss", textColor: .black, systemImageName: "checkmark")
        )
        let atributos = AlarmAttributes<DojoAlarma>(
            presentation: AlarmPresentation(alert: alerta),
            metadata: DojoAlarma(motivo: titulo),
            tintColor: Tema.dorado
        )
        return .alarm(schedule: horario, attributes: atributos)
    }
}
