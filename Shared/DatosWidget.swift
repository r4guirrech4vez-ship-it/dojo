import Foundation
import SwiftUI

/// Resumen que la app deja en el App Group para que los widgets lo muestren.
struct DatosWidget: Codable {
    var xpHoy: Int = 0
    var meta: Int = 100
    var racha: Int = 0
    var consistencia30: Int = 0
    var evidencia: Int = 0
    var rangoTitulo: String = "Cinturón Blanco"
    var cinturon: Int = 0
    var grados: Int = 0
    var pendientes: [String] = []
    var vicio: String = ""
    var diasLimpio: Int = 0
    var porQue: String = ""
    var actualizado: Date = .distantPast

    static let grupoOriginal = "group.cl.midojo.dojo"
    private static let clave = "datosWidget"

    /// El App Group real. Sideloadly y AltStore con cuenta gratis suelen renombrarlo
    /// (por ejemplo, agregándole el equipo al final), así que se lee del perfil de instalación.
    static let grupo: String = {
        let candidatos = gruposDelPerfil() + ((Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String]) ?? [])
        let fm = FileManager.default
        if let g = candidatos.first(where: { $0.contains("midojo") && fm.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil })
            ?? candidatos.first(where: { fm.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil }) {
            return g
        }
        return grupoOriginal
    }()

    /// Grupos que trae el embedded.mobileprovision de este paquete (app o widget).
    static func gruposDelPerfil() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let datos = try? Data(contentsOf: url),
              let texto = String(data: datos, encoding: .isoLatin1),
              let ini = texto.range(of: "<?xml"),
              let fin = texto.range(of: "</plist>", range: ini.upperBound..<texto.endIndex),
              let plistDatos = String(texto[ini.lowerBound..<fin.upperBound]).data(using: .isoLatin1),
              let plist = try? PropertyListSerialization.propertyList(from: plistDatos, format: nil) as? [String: Any],
              let ent = plist["Entitlements"] as? [String: Any],
              let grupos = ent["com.apple.security.application-groups"] as? [String] else { return [] }
        return grupos
    }

    /// true si el contenedor compartido existe de verdad (si no, el widget no puede leer nada).
    static var grupoFunciona: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: grupo) != nil
    }

    static func guardar(_ d: DatosWidget) {
        guard let defaults = UserDefaults(suiteName: grupo),
              let datos = try? JSONEncoder().encode(d) else { return }
        defaults.set(datos, forKey: clave)
    }

    static func leer() -> DatosWidget? {
        guard let defaults = UserDefaults(suiteName: grupo),
              let datos = defaults.data(forKey: clave) else { return nil }
        return try? JSONDecoder().decode(DatosWidget.self, from: datos)
    }

    /// Si los datos son de otro día, la XP de hoy parte en cero.
    var xpVigente: Int { Calendar.current.isDateInToday(actualizado) ? xpHoy : 0 }

    static let ejemplo = DatosWidget(xpHoy: 65, meta: 100, racha: 12, consistencia30: 21, evidencia: 94,
                                     rangoTitulo: "Cinturón Azul · 2 grados", cinturon: 1, grados: 2,
                                     pendientes: ["Entrenar jiu jitsu", "Leer 30 minutos", "Lavar el auto"],
                                     vicio: "fumar", diasLimpio: 41, porQue: "mis hijos y mi esposa", actualizado: Date())
}

/// Colores de cinturón compartidos con los widgets.
enum ColoresCinturon {
    static func tela(_ c: Int) -> Color {
        switch c {
        case 0: return Color(white: 0.95)
        case 1: return Color(red: 0.16, green: 0.38, blue: 0.85)
        case 2: return Color(red: 0.50, green: 0.25, blue: 0.72)
        case 3: return Color(red: 0.45, green: 0.28, blue: 0.14)
        default: return Color(white: 0.12)
        }
    }

    static func barra(_ c: Int) -> Color {
        c >= 4 ? Color(red: 0.80, green: 0.10, blue: 0.12) : Color(white: 0.05)
    }

    static let dorado = Color(red: 0.95, green: 0.75, blue: 0.25)
}
