import Foundation
#if canImport(ActivityKit)
import ActivityKit

/// Datos de la Actividad en vivo del cronómetro (Isla Dinámica y pantalla bloqueada).
struct SesionAtributos: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var inicio: Date
        var lugar: String
    }
    var categoria: String
    var icono: String
    var xpPorHora: Int
}
#endif
