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
    /// XP que cuenta para el examen: todo menos la XP positiva sin evidencia.
    var xpExamen: Int = 0
    /// Proporción de la XP positiva que tiene evidencia (0 a 1).
    var evidencia: Double = 0

    var consistencia: Double { Double(diasCumplidos30) / 30.0 }
}

enum Game {
    /// XP mínima para que un día cuente como "día cumplido".
    static let metaDiaria = 100
    /// XP promedio diaria que exige el camino de cinturones.
    static let xpDiariaEsperada = 120
    static let xpPorDiaLimpio = 15
    static let castigoRecaida = 200

    static func xpPorDia(_ events: [XPEvent], calendario cal: Calendar = .current) -> [Date: Int] {
        var mapa: [Date: Int] = [:]
        for e in events {
            mapa[cal.startOfDay(for: e.date), default: 0] += e.amount
        }
        return mapa
    }

    static func progreso(events: [XPEvent], inicio: Date, ahora: Date = Date()) -> Progreso {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: ahora)
        let porDia = xpPorDia(events, calendario: cal)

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

        // Evidencia: se usan saldos netos por tipo, así una anulación compensa exactamente a su original.
        let netoSin = events.filter { $0.evidenciaRaw == Evidencia.sin.rawValue }.reduce(0) { $0 + $1.amount }
        let netoComprobado = events.filter { $0.evidenciaRaw == Evidencia.comprobada.rawValue }.reduce(0) { $0 + $1.amount }
        let sinPositivo = max(0, netoSin)
        let comprobado = max(0, netoComprobado)
        p.xpExamen = max(0, events.reduce(0) { $0 + $1.amount } - sinPositivo)
        p.evidencia = comprobado + sinPositivo == 0 ? 0 : Double(comprobado) / Double(comprobado + sinPositivo)
        return p
    }

    /// Evidencia mínima exigida para ascender.
    static let evidenciaMinima = 0.9

    static func cumple(_ rango: Rango, _ p: Progreso) -> Bool {
        p.xpExamen >= rango.xpRequerida
            && p.diasEnCamino >= rango.diasMinimos
            && p.consistencia >= rango.consistenciaRequerida
            && p.evidencia >= evidenciaMinima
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

    /// XP de una tarea: con foto y planificada el día anterior 100%; con foto del mismo día 50%; sin foto 25%.
    static func xpTarea(_ tarea: TaskItem, conFoto: Bool, al dia: Date = Date()) -> Int {
        let base = tarea.dificultad.xp
        if !conFoto { return max(1, base / 4) }
        return tarea.planificada(al: dia) ? base : base / 2
    }

    @MainActor
    static func completar(_ tarea: TaskItem, foto: Data? = nil, latitud: Double? = nil, longitud: Double? = nil,
                          lugar: String = "", minutosPrueba: Int = 0, en context: ModelContext) {
        guard tarea.pendiente else { return }
        let ahora = Date()
        let comprobada = foto != nil || minutosPrueba > 0
        let xp = xpTarea(tarea, conFoto: comprobada, al: ahora)
        let tipo = foto != nil ? "con foto" : "prueba privada \(minutosPrueba) min + GPS"
        let detalle: String
        if !comprobada {
            detalle = "sin foto · 25%"
        } else {
            detalle = tarea.planificada(al: ahora) ? "\(tipo) · planificada" : "\(tipo) · del mismo día · 50%"
        }
        tarea.pruebaMinutos = minutosPrueba
        tarea.isDone = true
        tarea.completedAt = ahora
        tarea.foto = foto
        tarea.latitud = latitud
        tarea.longitud = longitud
        tarea.lugar = lugar
        tarea.xpOtorgada = xp
        Notifier.cancel(id: tarea.notificationID)
        if !tarea.alarmaID.isEmpty { Alarmas.cancelar(tarea.alarmaID) }
        context.insert(XPEvent(amount: xp, area: tarea.area, reason: "Tarea: \(tarea.title) (\(detalle))",
                               date: ahora, evidencia: comprobada ? .comprobada : .sin))
        try? context.save()
    }

    @MainActor
    static func registrarTiempo(_ categoria: CategoriaTiempo, minutos: Int, nota: String = "", fecha: Date = Date(),
                                comprobado: Bool = false,
                                latInicio: Double? = nil, lonInicio: Double? = nil, lugarInicio: String = "",
                                latFin: Double? = nil, lonFin: Double? = nil, lugarFin: String = "",
                                evidenciaExterna: Bool = false, inicioMedido: Date? = nil,
                                en context: ModelContext) {
        let tramos: [JornadaXP.Tramo]
        if comprobado, let inicioMedido {
            tramos = JornadaXP.tramos(desde: inicioMedido, hasta: fecha, minutos: minutos,
                                      xpPorHora: categoria.xpPorHora)
        } else {
            tramos = [JornadaXP.Tramo(fecha: fecha, minutos: minutos, xp: 0)]
        }
        for tramo in tramos {
            let entry = TimeEntry(categoria: categoria, date: tramo.fecha, minutes: tramo.minutos,
                                  note: nota, verified: comprobado)
            entry.latInicio = latInicio
            entry.lonInicio = lonInicio
            entry.latFin = latFin
            entry.lonFin = lonFin
            entry.lugarInicio = lugarInicio
            entry.lugarFin = lugarFin
            entry.xpOtorgada = comprobado && inicioMedido != nil ? tramo.xp : entry.xp
            context.insert(entry)
            if entry.xpOtorgada != 0 {
                let conEvidencia = comprobado && (entry.conGPS || evidenciaExterna)
                var texto = "\(categoria.nombre): \(Formato.duracion(tramo.minutos))"
                if comprobado { texto += conEvidencia ? " (cronometrado con GPS)" : " (cronometrado sin GPS)" }
                context.insert(XPEvent(amount: entry.xpOtorgada, area: categoria.area, reason: texto,
                                       date: tramo.fecha, evidencia: conEvidencia ? .comprobada : .sin))
            }
        }
        try? context.save()
    }

    // MARK: Bitácora inalterable: anular en vez de borrar

    @MainActor
    static func anular(_ tarea: TaskItem, motivo: String, en context: ModelContext) {
        guard !tarea.anulada else { return }
        let texto = motivo.isEmpty ? "sin motivo" : motivo
        tarea.anulada = true
        tarea.motivoAnulacion = texto
        Notifier.cancel(id: tarea.notificationID)
        if !tarea.alarmaID.isEmpty { Alarmas.cancelar(tarea.alarmaID) }
        if tarea.isDone && tarea.xpOtorgada != 0 {
            context.insert(XPEvent(amount: -tarea.xpOtorgada, area: tarea.area,
                                   reason: "Anulación de tarea: \(tarea.title) · \(texto)",
                                   date: tarea.completedAt ?? Date(),
                                   evidencia: tarea.foto == nil ? .sin : .comprobada, esCorreccion: true))
        }
        try? context.save()
    }

    @MainActor
    static func anular(_ registro: TimeEntry, motivo: String, en context: ModelContext) {
        guard !registro.anulada else { return }
        let texto = motivo.isEmpty ? "sin motivo" : motivo
        registro.anulada = true
        registro.motivoAnulacion = texto
        if registro.xpOtorgada != 0 {
            context.insert(XPEvent(amount: -registro.xpOtorgada, area: registro.categoria.area,
                                   reason: "Anulación de tiempo: \(registro.categoria.nombre) \(Formato.duracion(registro.minutes)) · \(texto)",
                                   date: registro.date,
                                   evidencia: (registro.verified && registro.conGPS) ? .comprobada : .sin,
                                   esCorreccion: true))
        }
        try? context.save()
    }

    /// Motivos para no hacer una tarea. Los de fuerza mayor no descuentan; los demás restan 5 XP de disciplina.
    enum MotivoNoRealizada: String, CaseIterable, Identifiable {
        case enfermedad = "Enfermedad"
        case emergencia = "Emergencia familiar"
        case clima = "Clima"
        case trabajo = "Imprevisto de trabajo"
        case tiempo = "No me alcanzó el tiempo"
        case olvido = "Me olvidé"
        case ganas = "No tuve ganas"
        case otro = "Otro"
        var id: String { rawValue }
        var fuerzaMayor: Bool { [.enfermedad, .emergencia, .clima, .trabajo].contains(self) }
        var icono: String {
            switch self {
            case .enfermedad: return "cross.case.fill"
            case .emergencia: return "exclamationmark.triangle.fill"
            case .clima: return "cloud.rain.fill"
            case .trabajo: return "briefcase.fill"
            case .tiempo: return "clock.badge.exclamationmark"
            case .olvido: return "brain"
            case .ganas: return "bed.double.fill"
            case .otro: return "ellipsis.circle"
            }
        }
    }

    static let castigoNoRealizada = 5

    /// Marca la tarea como no realizada (no se borra). Puede dejarla reprogramada para mañana.
    @MainActor
    static func noRealizada(_ tarea: TaskItem, motivo: MotivoNoRealizada, detalle: String, reprogramar: Bool,
                            en context: ModelContext) {
        guard tarea.pendiente else { return }
        let texto = detalle.isEmpty ? motivo.rawValue : "\(motivo.rawValue): \(detalle)"
        tarea.noRealizada = true
        tarea.motivoNoRealizada = texto
        tarea.fechaNoRealizada = Date()
        Notifier.cancel(id: tarea.notificationID)
        if !tarea.alarmaID.isEmpty { Alarmas.cancelar(tarea.alarmaID) }
        if !motivo.fuerzaMayor {
            context.insert(XPEvent(amount: -castigoNoRealizada, area: .disciplina,
                                   reason: "No realizada: \(tarea.title) · \(texto)", evidencia: .neutra))
        }
        if reprogramar {
            let cal = Calendar.current
            let manana = cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()
            var nueva: Date? = nil
            if let d = tarea.dueDate {
                let h = cal.dateComponents([.hour, .minute], from: d)
                nueva = cal.date(bySettingHour: h.hour ?? 9, minute: h.minute ?? 0, second: 0, of: manana)
            }
            let copia = TaskItem(title: tarea.title, area: tarea.area, dificultad: tarea.dificultad,
                                 dueDate: nueva, remind: nueva != nil)
            context.insert(copia)
            if let nueva {
                Notifier.programar(id: copia.notificationID, titulo: "Tarea reprogramada", cuerpo: copia.title, fecha: nueva)
            }
        }
        try? context.save()
    }

    /// Borra de verdad una tarea pendiente creada por error (sin XP ni evidencia).
    @MainActor
    static func eliminar(_ tarea: TaskItem, en context: ModelContext) {
        guard tarea.pendiente, tarea.xpOtorgada == 0, tarea.rutinaClave.isEmpty else { return }
        Notifier.cancel(id: tarea.notificationID)
        if !tarea.alarmaID.isEmpty { Alarmas.cancelar(tarea.alarmaID) }
        context.delete(tarea)
        try? context.save()
    }

    @MainActor
    static func archivar(_ vicio: Vice, en context: ModelContext) {
        vicio.archivado = true
        try? context.save()
    }

    // MARK: Cierre diario: las 24 horas deben cuadrar

    static let castigoHoraSinRegistro = 10

    /// Revisa cada día terminado desde el último cierre y resta 10 XP por hora sin registrar.
    /// La primera vez solo deja marcado hoy como punto de partida.
    @MainActor
    static func cierreDiario(en context: ModelContext) {
        let defaults = UserDefaults.standard
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        let guardado = defaults.double(forKey: "cierreHasta")
        if guardado == 0 {
            defaults.set(hoy.timeIntervalSince1970, forKey: "cierreHasta")
            if defaults.double(forKey: "cierreDesde") == 0 { defaults.set(Date().timeIntervalSince1970, forKey: "cierreDesde") }
            return
        }
        var dia = cal.startOfDay(for: Date(timeIntervalSince1970: guardado))
        guard dia < hoy else { return }
        let registros = ((try? context.fetch(FetchDescriptor<TimeEntry>())) ?? []).filter { !$0.anulada }
        var revisados = 0
        while dia < hoy && revisados < 60 {
            let minutos = min(1440, registros
                .filter { cal.isDate($0.date, inSameDayAs: dia) }
                .reduce(0) { $0 + $1.minutes })
            let horas = max(0, (minutosDisponibles(el: dia) - minutos) / 60 - horasTolerancia)
            if horas > 0 {
                let fechaAsiento = JornadaXP.finContable(del: dia, calendario: cal)
                context.insert(XPEvent(amount: -castigoHoraSinRegistro * horas, area: .disciplina,
                                       reason: "Cierre del \(dia.formatted(date: .abbreviated, time: .omitted)): \(horas) h sin registrar",
                                       date: fechaAsiento, evidencia: .neutra))
            }
            guard let siguiente = cal.date(byAdding: .day, value: 1, to: dia) else { break }
            dia = siguiente
            revisados += 1
        }
        defaults.set(hoy.timeIntervalSince1970, forKey: "cierreHasta")
        try? context.save()
    }

    /// Momento desde el que se exige registrar las 24 horas (la primera vez que se usó el cierre o la app).
    static var cierreDesde: Date {
        let d = UserDefaults.standard
        let t = d.double(forKey: "cierreDesde")
        if t > 0 { return Date(timeIntervalSince1970: t) }
        let inicio = d.double(forKey: "inicio")
        return inicio > 0 ? Date(timeIntervalSince1970: inicio) : .distantPast
    }

    /// Minutos que había que registrar ese día: 1440, salvo el primer día, que cuenta solo desde que partiste.
    static func minutosDisponibles(el dia: Date) -> Int {
        let cal = Calendar.current
        let ini = cal.startOfDay(for: dia)
        let fin = cal.date(byAdding: .day, value: 1, to: ini) ?? ini.addingTimeInterval(86_400)
        // Días de cambio de hora en Chile duran 23 o 25 h.
        let desde = cal.isDate(cierreDesde, inSameDayAs: dia) ? cierreDesde : ini
        return max(0, Int(fin.timeIntervalSince(desde) / 60))
    }

    /// Horas sin registrar que no se castigan (traslados, imprevistos).
    static let horasTolerancia = 2

    /// Arreglos de una sola vez sobre la bitácora (con asientos de corrección, nada se borra):
    /// 1) el cierre del primer día cobró las horas antes de que empezaras a usar Dojo;
    /// 2) los días limpios quedaron sumados el día en que abriste la app y no el día en que se ganaron.
    @MainActor
    static func corregirBitacora(en context: ModelContext) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "correccionDias1") else { return }
        defaults.set(true, forKey: "correccionDias1")
        let cal = Calendar.current
        let eventos = (try? context.fetch(FetchDescriptor<XPEvent>())) ?? []
        let registros = ((try? context.fetch(FetchDescriptor<TimeEntry>())) ?? []).filter { !$0.anulada }

        for e in eventos where !e.esCorreccion && e.reason.hasPrefix("Cierre del") && e.amount < 0 {
            let dia = cal.startOfDay(for: e.date)
            let minutos = min(1440, registros.filter { cal.isDate($0.date, inSameDayAs: dia) }.reduce(0) { $0 + $1.minutes })
            let horas = max(0, (minutosDisponibles(el: dia) - minutos) / 60)
            let correcto = -castigoHoraSinRegistro * horas
            if correcto != e.amount {
                context.insert(XPEvent(amount: correcto - e.amount, area: .disciplina,
                                       reason: "Corrección: el primer día solo cuenta desde que empezaste a usar Dojo",
                                       date: e.date, evidencia: .neutra, esCorreccion: true))
            }
        }

        for e in eventos where !e.esCorreccion && e.reason.contains("día(s) sin") && e.amount > 0 {
            let dias = e.amount / xpPorDiaLimpio
            guard dias > 0 else { continue }
            let nombre = e.reason.components(separatedBy: "día(s) sin ").last ?? ""
            context.insert(XPEvent(amount: -e.amount, area: .disciplina,
                                   reason: "Corrección: días limpios movidos al día en que se ganaron",
                                   date: e.date, evidencia: .neutra, esCorreccion: true))
            let diaEvento = cal.startOfDay(for: e.date)
            for i in 1...dias {
                guard let d = cal.date(byAdding: .day, value: -i, to: diaEvento) else { continue }
                context.insert(XPEvent(amount: xpPorDiaLimpio, area: .disciplina, reason: "Día limpio sin \(nombre)",
                                       date: JornadaXP.finContable(del: d, calendario: cal), evidencia: .neutra, esCorreccion: true))
            }
        }
        try? context.save()
    }

    /// XP neta de hoy (para los avisos).
    @MainActor
    static func xpDeHoy(en context: ModelContext) -> Int {
        let eventos = (try? context.fetch(FetchDescriptor<XPEvent>())) ?? []
        let ahora = Date()
        let calendario = Calendar.current
        return eventos.filter { calendario.isDate($0.date, inSameDayAs: ahora) }.reduce(0) { $0 + $1.amount }
    }

    /// Minutos registrados (no anulados) en el día de `fecha`.
    static func minutosRegistrados(_ registros: [TimeEntry], el fecha: Date = Date()) -> Int {
        let cal = Calendar.current
        return min(1440, registros.filter { !$0.anulada && cal.isDate($0.date, inSameDayAs: fecha) }
            .reduce(0) { $0 + $1.minutes })
    }

    /// Entrega XP por cada día completo sin recaer, desde la última vez que se revisó.
    @MainActor
    static func premiarDiasLimpios(_ vicios: [Vice], en context: ModelContext) {
        // Desde el 02-12 los días limpios se ganan con el check-in diario (Game.confirmarLimpio).
        for v in vicios where !v.archivado { v.lastAwarded = Date() }
        try? context.save()
    }

    @MainActor
    static func recaida(_ vicio: Vice, en context: ModelContext) {
        vicio.since = Date()
        vicio.lastAwarded = Date()
        vicio.relapses += 1
        Detonantes.registrar(vicio, detonante: "Recaída", resistio: false)
        context.insert(XPEvent(amount: -castigoRecaida, area: .disciplina, reason: "Recaída: \(vicio.name)", evidencia: .neutra))
        try? context.save()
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
