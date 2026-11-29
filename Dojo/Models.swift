import Foundation
import SwiftData
import SwiftUI

// MARK: - Áreas de la vida (atributos tipo RPG)

enum Area: String, CaseIterable, Identifiable {
    case disciplina, salud, familia, hogar, trabajo, finanzas, mente

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .disciplina: return "Disciplina"
        case .salud: return "Salud"
        case .familia: return "Familia"
        case .hogar: return "Hogar"
        case .trabajo: return "Trabajo"
        case .finanzas: return "Finanzas"
        case .mente: return "Mente"
        }
    }

    var icono: String {
        switch self {
        case .disciplina: return "flame.fill"
        case .salud: return "heart.fill"
        case .familia: return "person.3.fill"
        case .hogar: return "house.fill"
        case .trabajo: return "briefcase.fill"
        case .finanzas: return "banknote.fill"
        case .mente: return "book.fill"
        }
    }

    var color: Color {
        switch self {
        case .disciplina: return Color(red: 0.95, green: 0.75, blue: 0.25)
        case .salud: return Color(red: 0.95, green: 0.35, blue: 0.40)
        case .familia: return Color(red: 0.98, green: 0.55, blue: 0.30)
        case .hogar: return Color(red: 0.35, green: 0.78, blue: 0.62)
        case .trabajo: return Color(red: 0.35, green: 0.62, blue: 0.98)
        case .finanzas: return Color(red: 0.45, green: 0.85, blue: 0.45)
        case .mente: return Color(red: 0.68, green: 0.52, blue: 0.98)
        }
    }
}

// MARK: - Dificultad de una tarea

enum Dificultad: Int, CaseIterable, Identifiable {
    case facil = 1, media, dificil, epica

    var id: Int { rawValue }

    var nombre: String {
        switch self {
        case .facil: return "Fácil"
        case .media: return "Media"
        case .dificil: return "Difícil"
        case .epica: return "Épica"
        }
    }

    var xp: Int {
        switch self {
        case .facil: return 10
        case .media: return 25
        case .dificil: return 50
        case .epica: return 100
        }
    }
}

// MARK: - Categorías para registrar las horas del día

enum CategoriaTiempo: String, CaseIterable, Identifiable {
    case trabajo, deporte, familia, hogar, estudio, ocio, flojeo, sueno

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .trabajo: return "Trabajo"
        case .deporte: return "Deporte"
        case .familia: return "Familia"
        case .hogar: return "Hogar"
        case .estudio: return "Estudio"
        case .ocio: return "Ocio"
        case .flojeo: return "Flojeo"
        case .sueno: return "Sueño"
        }
    }

    var icono: String {
        switch self {
        case .trabajo: return "briefcase.fill"
        case .deporte: return "figure.run"
        case .familia: return "person.3.fill"
        case .hogar: return "house.fill"
        case .estudio: return "book.fill"
        case .ocio: return "gamecontroller.fill"
        case .flojeo: return "tv.fill"
        case .sueno: return "bed.double.fill"
        }
    }

    var area: Area {
        switch self {
        case .trabajo: return .trabajo
        case .deporte: return .salud
        case .familia: return .familia
        case .hogar: return .hogar
        case .estudio: return .mente
        case .ocio: return .mente
        case .flojeo: return .disciplina
        case .sueno: return .salud
        }
    }

    /// XP que entrega (o quita) cada hora registrada.
    var xpPorHora: Int {
        switch self {
        case .trabajo: return 10
        case .deporte: return 40
        case .familia: return 30
        case .hogar: return 25
        case .estudio: return 35
        case .ocio: return 5
        case .flojeo: return -10
        case .sueno: return 0
        }
    }

    var color: Color {
        self == .flojeo ? Color.gray : area.color
    }
}

// MARK: - Modelos guardados (SwiftData)

@Model
final class TaskItem {
    var title: String
    var areaRaw: String
    var dificultadRaw: Int
    var dueDate: Date?
    var remind: Bool
    var isDone: Bool
    var completedAt: Date?
    var createdAt: Date
    var notificationID: String

    init(title: String,
         area: Area = .disciplina,
         dificultad: Dificultad = .media,
         dueDate: Date? = nil,
         remind: Bool = false) {
        self.title = title
        self.areaRaw = area.rawValue
        self.dificultadRaw = dificultad.rawValue
        self.dueDate = dueDate
        self.remind = remind
        self.isDone = false
        self.completedAt = nil
        self.createdAt = Date()
        self.notificationID = UUID().uuidString
    }

    var area: Area { Area(rawValue: areaRaw) ?? .disciplina }
    var dificultad: Dificultad { Dificultad(rawValue: dificultadRaw) ?? .media }
}

@Model
final class TimeEntry {
    var categoriaRaw: String
    var date: Date
    var minutes: Int
    var note: String
    /// true si se midió con el cronómetro en vivo; false si se anotó a mano.
    var verified: Bool

    init(categoria: CategoriaTiempo, date: Date = Date(), minutes: Int, note: String = "", verified: Bool = false) {
        self.categoriaRaw = categoria.rawValue
        self.date = date
        self.minutes = minutes
        self.note = note
        self.verified = verified
    }

    var categoria: CategoriaTiempo { CategoriaTiempo(rawValue: categoriaRaw) ?? .ocio }
    /// Lo cronometrado vale completo; lo anotado a mano vale 25%. Las penalizaciones siempre valen completas.
    var xp: Int {
        let base = categoria.xpPorHora * minutes / 60
        return (verified || base < 0) ? base : base / 4
    }
}

@Model
final class Vice {
    var name: String
    var since: Date
    var relapses: Int
    var lastAwarded: Date
    var createdAt: Date

    init(name: String) {
        self.name = name
        self.since = Date()
        self.relapses = 0
        self.lastAwarded = Date()
        self.createdAt = Date()
    }

    var diasLimpio: Int {
        let cal = Calendar.current
        let d = cal.dateComponents([.day], from: cal.startOfDay(for: since), to: cal.startOfDay(for: Date())).day ?? 0
        return max(0, d)
    }
}

@Model
final class XPEvent {
    var date: Date
    var amount: Int
    var areaRaw: String
    var reason: String

    init(amount: Int, area: Area, reason: String, date: Date = Date()) {
        self.date = date
        self.amount = amount
        self.areaRaw = area.rawValue
        self.reason = reason
    }

    var area: Area { Area(rawValue: areaRaw) ?? .disciplina }
}

// MARK: - Base de datos compartida (app + Siri)

enum DataStore {
    static let container: ModelContainer = {
        do {
            return try ModelContainer(for: TaskItem.self, TimeEntry.self, Vice.self, XPEvent.self)
        } catch {
            fatalError("No se pudo crear la base de datos: \(error)")
        }
    }()
}
