import SwiftUI
import SwiftData
import UserNotifications

// MARK: - Datos de los módulos de la fase 4 (Familia, Jiu jitsu, Reflexión, Vencimientos, Retos)
// Se guardan como JSON en UserDefaults y van dentro del respaldo (RespaldoDojo.extras).

struct MomentoFamilia: Codable, Identifiable {
    var id = UUID()
    var fecha: Date
    var con: [String]
    var actividad: String
    var minutos: Int
    var nota: String
}

struct FechaEspecial: Codable, Identifiable {
    var id = UUID()
    var nombre: String
    var fecha: Date

    /// Próxima vez que se cumple (hoy cuenta).
    var proxima: Date {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        var c = cal.dateComponents([.month, .day], from: fecha)
        c.year = cal.component(.year, from: hoy)
        if let d = cal.date(from: c), d >= hoy { return d }
        c.year = (c.year ?? 2026) + 1
        return cal.date(from: c) ?? hoy
    }

    var diasQueFaltan: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: proxima).day ?? 0
    }
}

struct ClaseJJ: Codable, Identifiable {
    var id = UUID()
    var fecha: Date
    var tipo: String
    var minutos: Int
    var tecnicas: [String]
    var rounds: Int
    var finalizaciones: Int
    var meFinalizaron: Int
    var sensacion: Int
    var nota: String
}

struct Reflexion: Codable, Identifiable {
    var id = UUID()
    var fecha: Date
    var animo: Int
    var bien: String
    var mejorar: String
    var gracias: String
    var prioridad: String
    var comentario: String
}

enum CategoriaPlazo: String, CaseIterable, Codable, Identifiable, Sendable {
    case tributario, auto, hogar, otro
    var id: String { rawValue }
    var nombre: String {
        switch self {
        case .tributario: return "Tributario"
        case .auto: return "Auto"
        case .hogar: return "Hogar"
        case .otro: return "Otro"
        }
    }
    var icono: String {
        switch self {
        case .tributario: return "building.columns.fill"
        case .auto: return "car.fill"
        case .hogar: return "house.fill"
        case .otro: return "calendar"
        }
    }
    var color: Color {
        switch self {
        case .tributario: return Color(red: 0.35, green: 0.62, blue: 0.98)
        case .auto: return Color(red: 1.0, green: 0.55, blue: 0.20)
        case .hogar: return Color(red: 0.35, green: 0.78, blue: 0.62)
        case .otro: return Tema.dorado
        }
    }
    var area: Area { self == .tributario ? .finanzas : .hogar }
}

/// Un vencimiento que se repite: día del mes y meses en que aplica (vacío = todos los meses).
struct Plazo: Codable, Identifiable, Sendable {
    var id = UUID()
    var nombre: String
    var categoria: CategoriaPlazo
    var dia: Int
    var meses: [Int]
    var avisoDias: Int
    var monto: Int
    var nota: String
    var creado: Date = Date()
    /// Periodos ya cumplidos, "yyyy-MM".
    var cumplidos: [String] = []

    static func clave(_ fecha: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month], from: fecha)
        return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
    }

    /// Fecha de vencimiento en un mes dado (el día se ajusta si el mes es más corto).
    static func fecha(dia: Int, mes: Int, anio: Int) -> Date? {
        let cal = Calendar.current
        guard let primero = cal.date(from: DateComponents(year: anio, month: mes, day: 1)),
              let rango = cal.range(of: .day, in: .month, for: primero) else { return nil }
        return cal.date(from: DateComponents(year: anio, month: mes, day: min(dia, rango.count), hour: 23, minute: 59))
    }

    /// Vencimientos desde que se creó hasta 14 meses adelante.
    func ocurrencias() -> [Date] {
        let cal = Calendar.current
        let desde = cal.startOfDay(for: creado)
        var resultado: [Date] = []
        guard var cursor = cal.date(from: cal.dateComponents([.year, .month], from: desde)) else { return [] }
        let hasta = cal.date(byAdding: .month, value: 14, to: Date()) ?? Date()
        while cursor <= hasta {
            let c = cal.dateComponents([.year, .month], from: cursor)
            let mes = c.month ?? 1
            if meses.isEmpty || meses.contains(mes), let f = Plazo.fecha(dia: dia, mes: mes, anio: c.year ?? 2026), f >= desde {
                resultado.append(f)
            }
            guard let sig = cal.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = sig
        }
        return resultado
    }

    /// El vencimiento pendiente más antiguo (puede estar atrasado).
    var proximo: Date? {
        ocurrencias().first { !cumplidos.contains(Plazo.clave($0)) }
    }

    var diasQueFaltan: Int? {
        guard let p = proximo else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: p)).day
    }

    var textoMeses: String {
        if meses.isEmpty { return "todos los meses" }
        let nombres = Calendar.current.shortMonthSymbols
        return meses.sorted().map { nombres[max(0, min(11, $0 - 1))] }.joined(separator: ", ")
    }
}

enum TipoReto: String, CaseIterable, Codable, Identifiable {
    case reflexion21, jiujitsu12, familia10, limpio30, tareas50, madrugar14
    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .reflexion21: return "21 noches de reflexión"
        case .jiujitsu12: return "12 clases de jiu jitsu"
        case .familia10: return "Papá presente"
        case .limpio30: return "30 días limpio"
        case .tareas50: return "50 tareas comprobadas"
        case .madrugar14: return "14 días cumplidos seguidos"
        }
    }
    var detalle: String {
        switch self {
        case .reflexion21: return "Escribe tu reflexión 21 noches en 30 días."
        case .jiujitsu12: return "Anota 12 clases en la bitácora en 30 días."
        case .familia10: return "Anota un momento con tu familia en 10 días distintos de 14."
        case .limpio30: return "30 días sin recaer en ningún vicio activo."
        case .tareas50: return "Completa 50 tareas con foto o prueba privada en 30 días."
        case .madrugar14: return "Cumple la meta diaria de XP 14 días seguidos."
        }
    }
    var icono: String {
        switch self {
        case .reflexion21: return "moon.stars.fill"
        case .jiujitsu12: return "figure.martial.arts"
        case .familia10: return "figure.2.and.child.holdinghands"
        case .limpio30: return "shield.lefthalf.filled"
        case .tareas50: return "checkmark.seal.fill"
        case .madrugar14: return "flame.fill"
        }
    }
    var meta: Int {
        switch self {
        case .reflexion21: return 21
        case .jiujitsu12: return 12
        case .familia10: return 10
        case .limpio30: return 30
        case .tareas50: return 50
        case .madrugar14: return 14
        }
    }
    var plazoDias: Int {
        switch self {
        case .familia10, .madrugar14: return 14
        default: return 30
        }
    }
    var premio: Int { 150 }
}

struct RetoActivo: Codable, Identifiable {
    var id = UUID()
    var tipo: TipoReto
    var inicio: Date
    var completado: Bool = false
    var terminado: Date?

    var fin: Date { Calendar.current.date(byAdding: .day, value: tipo.plazoDias, to: inicio) ?? inicio }
    var vencido: Bool { !completado && Date() > fin }
}

struct DatosModulos: Codable {
    var personas: [String] = []
    var momentos: [MomentoFamilia] = []
    var fechas: [FechaEspecial] = []
    var metaFamiliaSemana: Int = 300
    var clases: [ClaseJJ] = []
    var metaClasesSemana: Int = 3
    var reflexiones: [Reflexion] = []
    var horaReflexion: Int = 22
    var plazos: [Plazo] = []
    var plazosQuitados: [Plazo] = []
    var retos: [RetoActivo] = []

    init() {}

    // Cada campo es opcional al leer: así versiones futuras pueden agregar campos sin perder lo guardado.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        personas = (try? c.decodeIfPresent([String].self, forKey: .personas)) ?? []
        momentos = (try? c.decodeIfPresent([MomentoFamilia].self, forKey: .momentos)) ?? []
        fechas = (try? c.decodeIfPresent([FechaEspecial].self, forKey: .fechas)) ?? []
        metaFamiliaSemana = (try? c.decodeIfPresent(Int.self, forKey: .metaFamiliaSemana)) ?? 300
        clases = (try? c.decodeIfPresent([ClaseJJ].self, forKey: .clases)) ?? []
        metaClasesSemana = (try? c.decodeIfPresent(Int.self, forKey: .metaClasesSemana)) ?? 3
        reflexiones = (try? c.decodeIfPresent([Reflexion].self, forKey: .reflexiones)) ?? []
        horaReflexion = (try? c.decodeIfPresent(Int.self, forKey: .horaReflexion)) ?? 22
        plazos = (try? c.decodeIfPresent([Plazo].self, forKey: .plazos)) ?? []
        plazosQuitados = (try? c.decodeIfPresent([Plazo].self, forKey: .plazosQuitados)) ?? []
        retos = (try? c.decodeIfPresent([RetoActivo].self, forKey: .retos)) ?? []
    }
}

@MainActor
final class Modulos: ObservableObject {
    static let shared = Modulos()
    nonisolated static let clave = "dojoModulos"

    @Published var d: DatosModulos {
        didSet { guardar() }
    }

    private init() {
        if let datos = UserDefaults.standard.data(forKey: Modulos.clave),
           let x = try? JSONDecoder().decode(DatosModulos.self, from: datos) {
            d = x
        } else {
            d = DatosModulos()
        }
    }

    private func guardar() {
        if let datos = try? JSONEncoder().encode(d) {
            UserDefaults.standard.set(datos, forKey: Modulos.clave)
        }
    }

    /// Después de restaurar un respaldo.
    func recargar() {
        if let datos = UserDefaults.standard.data(forKey: Modulos.clave),
           let x = try? JSONDecoder().decode(DatosModulos.self, from: datos) {
            d = x
        }
    }

    // MARK: Familia

    func anotarMomento(_ m: MomentoFamilia, en context: ModelContext) {
        d.momentos.insert(m, at: 0)
        let quienes = m.con.isEmpty ? "familia" : m.con.joined(separator: " y ")
        Game.registrarTiempo(.familia, minutos: m.minutos, nota: "Con \(quienes): \(m.actividad)", fecha: m.fecha, en: context)
    }

    // MARK: Jiu jitsu

    func anotarClase(_ c: ClaseJJ, en context: ModelContext) {
        d.clases.insert(c, at: 0)
        Game.registrarTiempo(.deporte, minutos: c.minutos, nota: "Jiu jitsu · \(c.tipo)", fecha: c.fecha, en: context)
    }

    struct ConteoTecnica: Identifiable {
        let nombre: String
        let veces: Int
        var id: String { nombre }
    }

    var tecnicasFrecuentes: [ConteoTecnica] {
        var cuenta: [String: Int] = [:]
        for c in d.clases { for t in c.tecnicas { cuenta[t, default: 0] += 1 } }
        return cuenta.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map { ConteoTecnica(nombre: $0.key, veces: $0.value) }
    }

    /// Técnica para repasar hoy: va rotando por día entre todas las que has practicado.
    var tecnicaDelDia: String? {
        let todas = tecnicasFrecuentes.map(\.nombre).sorted()
        guard !todas.isEmpty else { return nil }
        let dia = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return todas[dia % todas.count]
    }

    // MARK: Reflexión

    var reflexionDeHoy: Reflexion? {
        d.reflexiones.first { Calendar.current.isDateInToday($0.fecha) }
    }

    func guardarReflexion(_ r: Reflexion, en context: ModelContext) {
        let nueva = reflexionDeHoy == nil
        d.reflexiones.removeAll { Calendar.current.isDateInToday($0.fecha) }
        d.reflexiones.insert(r, at: 0)
        if nueva {
            Game.otorgar(10, area: .mente, motivo: "Reflexión de la noche", en: context)
        }
        programarReflexion()
    }

    /// Aviso de la noche para hoy (si falta) y los 2 días siguientes. No se repite para no gastar el límite de 64 avisos.
    func programarReflexion() {
        let centro = UNUserNotificationCenter.current()
        let ids = (0..<3).map { "reflexion-\($0)" }
        centro.removePendingNotificationRequests(withIdentifiers: ids)
        let cal = Calendar.current
        for i in 0..<3 {
            if i == 0 && reflexionDeHoy != nil { continue }
            guard let dia = cal.date(byAdding: .day, value: i, to: Date()),
                  let cuando = cal.date(bySettingHour: d.horaReflexion, minute: 0, second: 0, of: dia),
                  cuando > Date() else { continue }
            let c = UNMutableNotificationContent()
            c.title = "Cierra el día como guerrero"
            c.body = "Dos minutos: qué hiciste bien, qué mejorar y qué agradeces. +10 XP de Mente."
            c.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
            centro.add(UNNotificationRequest(identifier: ids[i], content: c,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }

    // MARK: Vencimientos

    func quitarPlazo(id: UUID) {
        var datos = d
        guard let indice = datos.plazos.firstIndex(where: { $0.id == id }) else { return }
        let plazo = datos.plazos.remove(at: indice)
        datos.plazosQuitados.removeAll { $0.id == plazo.id }
        datos.plazosQuitados.insert(plazo, at: 0)
        d = datos
        programarPlazos()
    }

    func recuperarPlazos(_ plazos: [Plazo]) {
        var datos = d
        var presentes = Set(datos.plazos.map(\.id))
        let recuperados = plazos.filter { presentes.insert($0.id).inserted }
        guard !recuperados.isEmpty else { return }
        let ids = Set(recuperados.map(\.id))
        datos.plazos.append(contentsOf: recuperados)
        datos.plazosQuitados.removeAll { ids.contains($0.id) }
        d = datos
        programarPlazos()
    }

    func cumplir(_ plazo: Plazo, en context: ModelContext) {
        guard let i = d.plazos.firstIndex(where: { $0.id == plazo.id }), let f = plazo.proximo else { return }
        d.plazos[i].cumplidos.append(Plazo.clave(f))
        let aTiempo = Date() <= f
        Game.otorgar(aTiempo ? 15 : 3, area: plazo.categoria.area,
                     motivo: "Vencimiento: \(plazo.nombre) (\(aTiempo ? "a tiempo" : "atrasado"))", en: context)
        programarPlazos()
    }

    /// Avisa X días antes y el mismo día a las 9:00, solo para lo que vence en las próximas 3 semanas.
    func programarPlazos() {
        let centro = UNUserNotificationCenter.current()
        let plazos = d.plazos
        centro.getPendingNotificationRequests { pendientes in
            let viejos = pendientes.map(\.identifier).filter { $0.hasPrefix("plazo-") }
            centro.removePendingNotificationRequests(withIdentifiers: viejos)
            let cal = Calendar.current
            let limite = Date().addingTimeInterval(21 * 86_400)
            for p in plazos {
                guard let f = p.proximo, f > Date(), f < limite else { continue }
                let antes = cal.date(byAdding: .day, value: -max(0, p.avisoDias), to: f) ?? f
                let avisos: [(String, Date, String)] = [
                    ("a", antes, "Vence en \(p.avisoDias) días"),
                    ("b", f, "Vence hoy")
                ]
                for (sufijo, dia, titulo) in avisos {
                    guard let cuando = cal.date(bySettingHour: 9, minute: 0, second: 0, of: dia), cuando > Date() else { continue }
                    let c = UNMutableNotificationContent()
                    c.title = "\(titulo): \(p.nombre)"
                    c.body = p.monto > 0 ? "Monto: $\(Formato.numero(p.monto)). Márcalo como listo en Dojo." : "Márcalo como listo en Dojo cuando lo hagas."
                    c.sound = .default
                    c.interruptionLevel = .timeSensitive
                    let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
                    centro.add(UNNotificationRequest(identifier: "plazo-\(p.id.uuidString)-\(sufijo)", content: c,
                                                     trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
                }
            }
        }
    }

    /// Fechas especiales: avisos anuales 7 días antes y el mismo día.
    func programarFechas() {
        let centro = UNUserNotificationCenter.current()
        let fechas = d.fechas
        centro.getPendingNotificationRequests { pendientes in
            let viejos = pendientes.map(\.identifier).filter { $0.hasPrefix("fecha-") }
            centro.removePendingNotificationRequests(withIdentifiers: viejos)
            let cal = Calendar.current
            for f in fechas {
                let antes = cal.date(byAdding: .day, value: -7, to: f.fecha) ?? f.fecha
                let avisos: [(String, Date, String)] = [("a", antes, "En una semana: \(f.nombre)"), ("b", f.fecha, "Hoy: \(f.nombre)")]
                for (sufijo, dia, titulo) in avisos {
                    var comps = cal.dateComponents([.month, .day], from: dia)
                    comps.hour = 9
                    comps.minute = 0
                    let c = UNMutableNotificationContent()
                    c.title = titulo
                    c.body = sufijo == "a" ? "Planifica algo especial. Ellos son tu porqué." : "Hazlo un día inolvidable."
                    c.sound = .default
                    centro.add(UNNotificationRequest(identifier: "fecha-\(f.id.uuidString)-\(sufijo)", content: c,
                                                     trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
                }
            }
        }
    }

    // MARK: Retos

    func progreso(_ reto: RetoActivo, tareas: [TaskItem], vicios: [Vice], eventos: [XPEvent]) -> Int {
        let cal = Calendar.current
        let desde = cal.startOfDay(for: reto.inicio)
        let hasta = reto.fin
        func enRango(_ f: Date) -> Bool { f >= desde && f <= hasta }
        switch reto.tipo {
        case .reflexion21:
            return Set(d.reflexiones.filter { enRango($0.fecha) }.map { cal.startOfDay(for: $0.fecha) }).count
        case .jiujitsu12:
            return d.clases.filter { enRango($0.fecha) }.count
        case .familia10:
            return Set(d.momentos.filter { enRango($0.fecha) }.map { cal.startOfDay(for: $0.fecha) }).count
        case .limpio30:
            let activos = vicios.filter { !$0.archivado }
            guard !activos.isEmpty else { return 0 }
            let base = activos.map { max($0.since, desde) }.max() ?? desde
            let dias = cal.dateComponents([.day], from: cal.startOfDay(for: base), to: cal.startOfDay(for: Date())).day ?? 0
            return max(0, dias)
        case .tareas50:
            return tareas.filter { t in
                guard t.isDone, !t.anulada, let c = t.completedAt, enRango(c) else { return false }
                return t.foto != nil || t.pruebaMinutos > 0
            }.count
        case .madrugar14:
            let porDia = Game.xpPorDia(eventos)
            var seguidos = 0
            var mejor = 0
            var dia = desde
            while dia <= min(hasta, Date()) {
                if (porDia[dia] ?? 0) >= Game.metaDiaria { seguidos += 1; mejor = max(mejor, seguidos) } else if !cal.isDateInToday(dia) { seguidos = 0 }
                guard let s = cal.date(byAdding: .day, value: 1, to: dia) else { break }
                dia = s
            }
            return mejor
        }
    }

    /// Marca como completados los retos que llegaron a la meta y entrega el premio una sola vez.
    func revisarRetos(en context: ModelContext) {
        let tareas = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let vicios = (try? context.fetch(FetchDescriptor<Vice>())) ?? []
        let eventos = (try? context.fetch(FetchDescriptor<XPEvent>())) ?? []
        for i in d.retos.indices where !d.retos[i].completado && !d.retos[i].vencido {
            let r = d.retos[i]
            if progreso(r, tareas: tareas, vicios: vicios, eventos: eventos) >= r.tipo.meta {
                d.retos[i].completado = true
                d.retos[i].terminado = Date()
                Game.otorgar(r.tipo.premio, area: .disciplina, motivo: "Reto cumplido: \(r.tipo.nombre)", en: context)
            }
        }
    }

    /// Todo lo que hay que reprogramar al abrir la app.
    func alAbrir(en context: ModelContext) {
        programarReflexion()
        programarPlazos()
        programarFechas()
        revisarRetos(en: context)
    }
}

// MARK: - Plantillas de vencimientos para Chile

enum PlantillasPlazo {
    static let todas: [Plazo] = [
        Plazo(nombre: "F29: IVA, PPM y retenciones", categoria: .tributario, dia: 20, meses: [], avisoDias: 5, monto: 0,
              nota: "Plazo con declaración y pago por internet. Si no eres facturador electrónico, el plazo es el 12. Si cae en fin de semana o feriado, pasa al día hábil siguiente."),
        Plazo(nombre: "Cotizaciones previsionales (Previred)", categoria: .tributario, dia: 13, meses: [], avisoDias: 3, monto: 0,
              nota: "Pago electrónico hasta el 13; si cae en día inhábil, se corre al hábil siguiente."),
        Plazo(nombre: "Operación Renta (F22)", categoria: .tributario, dia: 30, meses: [4], avisoDias: 15, monto: 0,
              nota: "Revisa la propuesta del SII con tiempo."),
        Plazo(nombre: "Declaraciones juradas anuales", categoria: .tributario, dia: 15, meses: [3], avisoDias: 10, monto: 0,
              nota: "Cada DJ tiene su propia fecha en marzo: ajusta el día según el calendario del SII de este año."),
        Plazo(nombre: "Contribuciones (cuota)", categoria: .hogar, dia: 30, meses: [4, 6, 9, 11], avisoDias: 5, monto: 0,
              nota: "Cuotas de abril, junio, septiembre y noviembre."),
        Plazo(nombre: "Patente municipal", categoria: .tributario, dia: 31, meses: [1, 7], avisoDias: 7, monto: 0,
              nota: "Cuotas de enero y julio."),
        Plazo(nombre: "Permiso de circulación y SOAP", categoria: .auto, dia: 31, meses: [3], avisoDias: 10, monto: 0,
              nota: "El SOAP vigente es requisito para pagar el permiso."),
        Plazo(nombre: "Segunda cuota del permiso de circulación", categoria: .auto, dia: 31, meses: [8], avisoDias: 7, monto: 0, nota: ""),
        Plazo(nombre: "Mantención del auto", categoria: .auto, dia: 15, meses: [6, 12], avisoDias: 7, monto: 0,
              nota: "Ajusta los meses según los kilómetros que haces."),
        Plazo(nombre: "Luz", categoria: .hogar, dia: 20, meses: [], avisoDias: 3, monto: 0, nota: ""),
        Plazo(nombre: "Agua", categoria: .hogar, dia: 20, meses: [], avisoDias: 3, monto: 0, nota: ""),
        Plazo(nombre: "Gas", categoria: .hogar, dia: 20, meses: [], avisoDias: 3, monto: 0, nota: ""),
        Plazo(nombre: "Internet y celular", categoria: .hogar, dia: 10, meses: [], avisoDias: 3, monto: 0, nota: ""),
        Plazo(nombre: "Gastos comunes", categoria: .hogar, dia: 10, meses: [], avisoDias: 3, monto: 0, nota: ""),
        Plazo(nombre: "Dividendo o arriendo", categoria: .hogar, dia: 5, meses: [], avisoDias: 3, monto: 0, nota: ""),
        Plazo(nombre: "Mantención del calefont", categoria: .hogar, dia: 15, meses: [5], avisoDias: 7, monto: 0,
              nota: "Antes del invierno.")
    ]

    /// Revisión técnica de autos particulares según el último dígito de la patente.
    static func mesRevisionTecnica(digito: Int) -> Int {
        switch digito {
        case 9: return 1
        case 0: return 2
        case 1: return 4
        case 2: return 5
        case 3: return 6
        case 4: return 7
        case 5: return 8
        case 6: return 9
        case 7: return 10
        default: return 11
        }
    }
}
