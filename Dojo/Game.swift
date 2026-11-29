import Foundation
import SwiftData
import SwiftUI

// MARK: - Cinturones

enum Cinturon: Int, CaseIterable {
    case blanco, azul, morado, cafe, negro

    var nombre: String {
        switch self {
        case .blanco: return "Blanco"
        case .azul: return "Azul"
        case .morado: return "Morado"
        case .cafe: return "Café"
        case .negro: return "Negro"
        }
    }

    var color: Color {
        switch self {
        case .blanco: return Color(white: 0.95)
        case .azul: return Color(red: 0.16, green: 0.38, blue: 0.85)
        case .morado: return Color(red: 0.50, green: 0.25, blue: 0.72)
        case .cafe: return Color(red: 0.45, green: 0.28, blue: 0.14)
        case .negro: return Color(white: 0.12)
        }
    }

    /// Color de la barra donde van los grados.
    var barra: Color {
        self == .negro ? Color(red: 0.80, green: 0.10, blue: 0.12) : Color(white: 0.05)
    }

    /// Día del camino en que, como mínimo, se puede llegar a este cinturón.
    var diaInicio: Int {
        switch self {
        case .blanco: return 0
        case .azul: return 365        // 1 año
        case .morado: return 1095     // 3 años
        case .cafe: return 2010       // 5,5 años
        case .negro: return 2920      // 8 años
        }
    }

    /// Días que dura el cinturón completo (se reparte en 5 tramos: 4 grados + ascenso).
    var duracion: Int {
        switch self {
        case .blanco: return 365
        case .azul: return 730
        case .morado: return 915
        case .cafe: return 910
        case .negro: return 1825
        }
    }

    /// Porcentaje de "días cumplidos" exigido en los últimos 30 días.
    var consistencia: Double {
        switch self {
        case .blanco: return 0.50
        case .azul: return 0.60
        case .morado: return 0.70
        case .cafe: return 0.80
        case .negro: return 0.90
        }
    }
}

// MARK: - Rango (cinturón + grados). Hay 25: de Blanco sin grados a Negro 4 grados.

struct Rango {
    static let maximo = 24

    let indice: Int

    init(indice: Int) {
        self.indice = min(max(indice, 0), Rango.maximo)
    }

    var cinturon: Cinturon { Cinturon(rawValue: indice / 5) ?? .negro }
    var grados: Int { indice % 5 }

    var titulo: String {
        switch grados {
        case 0: return "Cinturón \(cinturon.nombre)"
        case 1: return "Cinturón \(cinturon.nombre) · 1 grado"
        default: return "Cinturón \(cinturon.nombre) · \(grados) grados"
        }
    }

    var diasMinimos: Int { cinturon.diaInicio + cinturon.duracion * grados / 5 }
    var xpRequerida: Int { diasMinimos * Game.xpDiariaEsperada }
    var consistenciaRequerida: Double { cinturon.consistencia }
}

// MARK: - Progreso calculado

struct Progreso {
    var xpTotal: Int = 0
    var xpHoy: Int = 0
    var diasEnCamino: Int = 0
    var diasCumplidos30: Int = 0
    var racha: Int = 0

    var consistencia: Double { Double(diasCumplidos30) / 30.0 }
}

enum Game {
    /// XP mínima para que un día cuente como "día cumplido".
    static let metaDiaria = 100
    /// XP promedio diaria que exige el camino de cinturones.
    static let xpDiariaEsperada = 120
    static let xpPorDiaLimpio = 15
    static let castigoRecaida = 200

    static func xpPorDia(_ events: [XPEvent]) -> [Date: Int] {
        let cal = Calendar.current
        var mapa: [Date: Int] = [:]
        for e in events {
            mapa[cal.startOfDay(for: e.date), default: 0] += e.amount
        }
        return mapa
    }

    static func progreso(events: [XPEvent], inicio: Date) -> Progreso {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        let porDia = xpPorDia(events)

        var p = Progreso()
        p.xpTotal = max(0, events.reduce(0) { $0 + $1.amount })
        p.xpHoy = porDia[hoy] ?? 0
        p.diasEnCamino = max(0, cal.dateComponents([.day], from: cal.startOfDay(for: inicio), to: hoy).day ?? 0)

        var cumplidos = 0
        for i in 0..<30 {
            if let dia = cal.date(byAdding: .day, value: -i, to: hoy), (porDia[dia] ?? 0) >= metaDiaria {
                cumplidos += 1
            }
        }
        p.diasCumplidos30 = cumplidos

        // Racha: días seguidos cumplidos. Si hoy aún no se cumple, se cuenta desde ayer.
        var racha = 0
        var offset = (porDia[hoy] ?? 0) >= metaDiaria ? 0 : 1
        while offset < 5000 {
            guard let dia = cal.date(byAdding: .day, value: -offset, to: hoy),
                  (porDia[dia] ?? 0) >= metaDiaria else { break }
            racha += 1
            offset += 1
        }
        p.racha = racha
        return p
    }

    static func cumple(_ rango: Rango, _ p: Progreso) -> Bool {
        p.xpTotal >= rango.xpRequerida
            && p.diasEnCamino >= rango.diasMinimos
            && p.consistencia >= rango.consistenciaRequerida
    }

    // MARK: Atributos (nivel 1 a 100 por área)

    static func xp(de area: Area, en events: [XPEvent]) -> Int {
        max(0, events.filter { $0.areaRaw == area.rawValue }.reduce(0) { $0 + $1.amount })
    }

    /// Nivel n se alcanza con 50·(n-1)² de XP. Nivel 100 = 490.050 XP.
    static func nivel(xp: Int) -> Int {
        let n = Int((Double(max(0, xp)) / 50.0).squareRoot()) + 1
        return min(100, n)
    }

    static func xpParaNivel(_ n: Int) -> Int { 50 * (n - 1) * (n - 1) }

    static func avanceNivel(xp: Int) -> Double {
        let n = nivel(xp: xp)
        if n >= 100 { return 1 }
        let base = xpParaNivel(n)
        let tope = xpParaNivel(n + 1)
        return Double(xp - base) / Double(max(1, tope - base))
    }

    // MARK: Acciones

    @MainActor
    static func otorgar(_ amount: Int, area: Area, motivo: String, en context: ModelContext) {
        guard amount != 0 else { return }
        context.insert(XPEvent(amount: amount, area: area, reason: motivo))
        try? context.save()
    }

    @MainActor
    static func completar(_ tarea: TaskItem, en context: ModelContext) {
        guard !tarea.isDone else { return }
        tarea.isDone = true
        tarea.completedAt = Date()
        Notifier.cancel(id: tarea.notificationID)
        otorgar(tarea.dificultad.xp, area: tarea.area, motivo: "Tarea: \(tarea.title)", en: context)
    }

    @MainActor
    static func registrarTiempo(_ categoria: CategoriaTiempo, minutos: Int, nota: String = "", fecha: Date = Date(), comprobado: Bool = false, en context: ModelContext) {
        let entry = TimeEntry(categoria: categoria, date: fecha, minutes: minutos, note: nota, verified: comprobado)
        context.insert(entry)
        if entry.xp != 0 {
            context.insert(XPEvent(amount: entry.xp, area: categoria.area,
                                   reason: "\(categoria.nombre): \(Formato.duracion(minutos))\(comprobado ? " (cronometrado)" : "")", date: fecha))
        }
        try? context.save()
    }

    /// Entrega XP por cada día completo sin recaer, desde la última vez que se revisó.
    @MainActor
    static func premiarDiasLimpios(_ vicios: [Vice], en context: ModelContext) {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        for v in vicios {
            let dias = cal.dateComponents([.day], from: cal.startOfDay(for: v.lastAwarded), to: hoy).day ?? 0
            if dias > 0 {
                v.lastAwarded = Date()
                context.insert(XPEvent(amount: xpPorDiaLimpio * dias, area: .disciplina,
                                       reason: "\(dias) día(s) sin \(v.name)"))
            }
        }
        try? context.save()
    }

    @MainActor
    static func recaida(_ vicio: Vice, en context: ModelContext) {
        vicio.since = Date()
        vicio.lastAwarded = Date()
        vicio.relapses += 1
        otorgar(-castigoRecaida, area: .disciplina, motivo: "Recaída: \(vicio.name)", en: context)
    }
}

enum Formato {
    static func duracion(_ minutos: Int) -> String {
        let h = minutos / 60
        let m = minutos % 60
        if h == 0 { return "\(m) min" }
        if m == 0 { return "\(h) h" }
        return "\(h) h \(m) min"
    }

    static func numero(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        f.usesGroupingSeparator = true
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }
}
