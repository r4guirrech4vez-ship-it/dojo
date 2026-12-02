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

// MARK: - Evidencia

/// Qué respaldo tiene una XP. Solo la comprobada (más la neutra y las penalizaciones) cuenta para el examen.
enum Evidencia: Int {
    case sin = 0          // sin respaldo: vale para el día, pero no para el examen
    case comprobada = 1   // foto en el momento, cronómetro con GPS
    case neutra = 2       // reglas automáticas: vicios, cierre diario

    var icono: String {
        switch self {
        case .sin: return "questionmark.circle"
        case .comprobada: return "checkmark.seal.fill"
        case .neutra: return "gearshape.fill"
        }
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
    // Evidencia
    @Attribute(.externalStorage) var foto: Data?
    var latitud: Double?
    var longitud: Double?
    var lugar: String = ""
    var xpOtorgada: Int = 0
    // Bitácora: nada se borra, se anula
    var anulada: Bool = false
    var motivoAnulacion: String = ""
    /// Id de la alarma de AlarmKit (vacío si no tiene).
    var alarmaID: String = ""
    /// Si nació de una rutina: "<clave rutina>-<yyyyMMdd>" (evita duplicados).
    var rutinaClave: String = ""
    // Prueba privada (sin foto): cronómetro + GPS al empezar y al terminar.
    var pruebaInicio: Date?
    var pruebaLat: Double?
    var pruebaLon: Double?
    var pruebaMinutos: Int = 0
    // No realizada: queda en la bitácora con su motivo.
    var noRealizada: Bool = false
    var motivoNoRealizada: String = ""
    var fechaNoRealizada: Date?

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

    /// Sigue por hacer: ni hecha, ni anulada, ni marcada como no realizada.
    var pendiente: Bool { !isDone && !anulada && !noRealizada }

    /// Planificada si se creó un día antes del día en que se completa (o de hoy, si sigue pendiente).
    func planificada(al dia: Date = Date()) -> Bool {
        let cal = Calendar.current
        return cal.startOfDay(for: createdAt) < cal.startOfDay(for: dia)
    }
}

@Model
final class TimeEntry {
    var categoriaRaw: String
    var date: Date
    var minutes: Int
    var note: String
    /// true si se midió con el cronómetro en vivo; false si se anotó a mano.
    var verified: Bool
    // Ubicación al iniciar y al terminar la sesión
    var latInicio: Double?
    var lonInicio: Double?
    var latFin: Double?
    var lonFin: Double?
    var lugarInicio: String = ""
    var lugarFin: String = ""
    var xpOtorgada: Int = 0
    var anulada: Bool = false
    var motivoAnulacion: String = ""

    init(categoria: CategoriaTiempo, date: Date = Date(), minutes: Int, note: String = "", verified: Bool = false) {
        self.categoriaRaw = categoria.rawValue
        self.date = date
        self.minutes = minutes
        self.note = note
        self.verified = verified
    }

    var categoria: CategoriaTiempo { CategoriaTiempo(rawValue: categoriaRaw) ?? .ocio }
    /// Cronometrado y con ubicación al inicio y al final.
    var conGPS: Bool { latInicio != nil && latFin != nil }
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
    var archivado: Bool = false
    // Plan para dejarlo
    var porQue: String = ""
    @Attribute(.externalStorage) var fotoMotivo: Data?
    var disparadores: String = ""
    var planB: String = ""
    var ahorroDiario: Int = 0
    var recordatorioActivo: Bool = true
    var horaRecordatorio: Int = 8
    var minutoRecordatorio: Int = 0
    var ganasResistidas: Int = 0
    /// Días confirmados como limpios (yyyyMMdd separados por coma).
    var checkins: String = ""
    /// Episodios de ganas: "timestamp|detonante|resistí(1/0)" por línea.
    var episodios: String = ""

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
    var evidenciaRaw: Int = 0
    /// true si es un asiento de corrección (anulación de otro registro).
    var esCorreccion: Bool = false
    var creadoEn: Date = Date()

    init(amount: Int, area: Area, reason: String, date: Date = Date(),
         evidencia: Evidencia = .sin, esCorreccion: Bool = false) {
        self.date = date
        self.amount = amount
        self.areaRaw = area.rawValue
        self.reason = reason
        self.evidenciaRaw = evidencia.rawValue
        self.esCorreccion = esCorreccion
        self.creadoEn = Date()
    }

    var area: Area { Area(rawValue: areaRaw) ?? .disciplina }
    var evidencia: Evidencia { Evidencia(rawValue: evidenciaRaw) ?? .sin }
}

/// Lugar guardado (casa, academia, oficina) para reconocer dónde se hizo una sesión.
@Model
final class Lugar {
    var nombre: String
    var latitud: Double
    var longitud: Double
    var radio: Double = 150
    var createdAt: Date = Date()
    /// Si tiene categoría, al llegar empieza solo el cronómetro y al salir se registra.
    var categoriaAuto: String = ""

    init(nombre: String, latitud: Double, longitud: Double, radio: Double = 150) {
        self.nombre = nombre
        self.latitud = latitud
        self.longitud = longitud
        self.radio = radio
        self.createdAt = Date()
    }
}

// MARK: - Base de datos compartida (app + Siri)

enum DataStore {
    static let container: ModelContainer = {
        do {
            return try ModelContainer(for: TaskItem.self, TimeEntry.self, Vice.self, XPEvent.self, Lugar.self, Rutina.self, Producto.self, ItemCompra.self, Movimiento.self)
        } catch {
            fatalError("No se pudo crear la base de datos: \(error)")
        }
    }()
}
