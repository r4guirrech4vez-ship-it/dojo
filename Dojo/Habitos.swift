import SwiftUI
import SwiftData

/// Un hábito que Dojo aprendió mirando las tareas que completas.
struct Habito: Identifiable, Hashable {
    let titulo: String
    let area: Area
    let dificultad: Dificultad
    /// Veces completada en las últimas 8 semanas.
    let veces: Int
    /// Días de la semana en que la sueles hacer (1 = domingo … 7 = sábado).
    let dias: Set<Int>
    let hora: Int
    let minuto: Int
    var id: String { Sugerencias.normalizar(titulo) }

    func toca(_ fecha: Date) -> Bool { dias.contains(Calendar.current.component(.weekday, from: fecha)) }

    var textoHora: String { String(format: "%02d:%02d", hora, minuto) }

    var textoDias: String {
        if dias.count == 7 { return "todos los días" }
        if dias == [2, 3, 4, 5, 6] { return "de lunes a viernes" }
        if dias == [1, 7] { return "los fines de semana" }
        let nombres = [1: "domingos", 2: "lunes", 3: "martes", 4: "miércoles", 5: "jueves", 6: "viernes", 7: "sábados"]
        let orden = Rutina.ordenSemana.filter { dias.contains($0) }.compactMap { nombres[$0] }
        if orden.count <= 1 { return "los " + (orden.first ?? "") }
        return "los " + orden.dropLast().joined(separator: ", ") + " y " + (orden.last ?? "")
    }

    var explicacion: String { "La hiciste \(veces) veces en 8 semanas, sobre todo \(textoDias), cerca de las \(textoHora)." }
}

enum Habitos {
    /// Aprende tus hábitos: tareas completadas 3 o más veces en 8 semanas, con los días en que se repiten.
    static func aprender(_ tareas: [TaskItem], hoy: Date = Date()) -> [Habito] {
        let cal = Calendar.current
        guard let desde = cal.date(byAdding: .day, value: -56, to: cal.startOfDay(for: hoy)) else { return [] }
        var grupos: [String: [TaskItem]] = [:]
        for t in tareas where t.isDone && !t.anulada && t.rutinaClave.isEmpty {
            guard let c = t.completedAt, c >= desde else { continue }
            grupos[Sugerencias.normalizar(t.title), default: []].append(t)
        }
        var resultado: [Habito] = []
        for lista in grupos.values where lista.count >= 3 {
            var porDia: [Int: Int] = [:]
            var minutos: [Int] = []
            for t in lista {
                guard let c = t.completedAt else { continue }
                porDia[cal.component(.weekday, from: c), default: 0] += 1
                minutos.append(cal.component(.hour, from: c) * 60 + cal.component(.minute, from: c))
            }
            // Un día cuenta si se repite al menos 2 veces (o si la tarea es casi diaria).
            var dias = Set(porDia.filter { $0.value >= 2 }.map { $0.key })
            if dias.isEmpty, lista.count >= 3 { dias = Set(porDia.keys) }
            minutos.sort()
            let mediana = minutos.isEmpty ? 12 * 60 : minutos[minutos.count / 2]
            // Redondea a 15 minutos.
            let redondo = (mediana / 15) * 15
            let reciente = lista.max { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) } ?? lista[0]
            resultado.append(Habito(titulo: reciente.title, area: reciente.area, dificultad: reciente.dificultad,
                                    veces: lista.count, dias: dias, hora: redondo / 60, minuto: redondo % 60))
        }
        return resultado.sorted { $0.veces > $1.veces }
    }

    /// Hábitos que tocan ese día y que todavía no están anotados ni hechos ese día.
    static func para(_ fecha: Date, tareas: [TaskItem], rutinas: [Rutina] = []) -> [Habito] {
        let cal = Calendar.current
        let fijas = Set(rutinas.filter(\.activa).map { Sugerencias.normalizar($0.nombre) })
        let pendientes = Set(tareas.filter { !$0.isDone && !$0.anulada }.map { Sugerencias.normalizar($0.title) })
        let hechasEseDia = Set(tareas.filter { t in
            t.isDone && !t.anulada && (t.completedAt.map { cal.isDate($0, inSameDayAs: fecha) } ?? false)
        }.map { Sugerencias.normalizar($0.title) })
        return aprender(tareas).filter { h in
            h.toca(fecha) && !fijas.contains(h.id) && !pendientes.contains(h.id) && !hechasEseDia.contains(h.id)
        }
        .sorted { ($0.hora, $0.minuto) < ($1.hora, $1.minuto) }
    }

    /// Anota el hábito como tarea con hora y aviso.
    @MainActor
    static func anotar(_ h: Habito, para fecha: Date, en context: ModelContext) {
        let cal = Calendar.current
        let cuando = cal.date(bySettingHour: h.hora, minute: h.minuto, second: 0, of: fecha) ?? fecha
        let futuro = cuando > Date()
        let tarea = TaskItem(title: h.titulo, area: h.area, dificultad: h.dificultad,
                             dueDate: futuro ? cuando : nil, remind: futuro)
        context.insert(tarea)
        try? context.save()
        if futuro {
            Notifier.programar(id: tarea.notificationID, titulo: "Tarea pendiente", cuerpo: tarea.title, fecha: cuando)
        }
    }

    /// Convierte el hábito en horario fijo (se crea solo cada día que toca).
    @MainActor
    static func fijar(_ h: Habito, en context: ModelContext) {
        let r = Rutina(nombre: h.titulo, area: h.area, dificultad: h.dificultad, dias: h.dias,
                       hora: h.hora, minuto: h.minuto, aviso: .insistente)
        context.insert(r)
        try? context.save()
        Game.generarRutinas(en: context)
    }
}

/// Sección de Tareas: lo que sueles hacer hoy y mañana.
struct SeccionHabitos: View {
    let tareas: [TaskItem]
    let rutinas: [Rutina]
    @Environment(\.modelContext) private var context

    var body: some View {
        let hoy = Date()
        let manana = Calendar.current.date(byAdding: .day, value: 1, to: hoy) ?? hoy
        let deHoy = Habitos.para(hoy, tareas: tareas, rutinas: rutinas)
        let deManana = Habitos.para(manana, tareas: tareas, rutinas: rutinas)
        if !deHoy.isEmpty || !deManana.isEmpty {
            Section {
                ForEach(deHoy) { h in fila(h, fecha: hoy, etiqueta: "Hoy") }
                ForEach(deManana) { h in fila(h, fecha: manana, etiqueta: "Mañana") }
            } header: {
                Label("Tu rutina, aprendida por Dojo", systemImage: "brain.head.profile")
            } footer: {
                Text("Dojo mira lo que completas y aprende qué haces cada día y a qué hora. Anotar hoy lo de mañana la deja planificada: vale el 100%.")
            }
            .listRowBackground(Tema.tarjeta)
        }
    }

    private func fila(_ h: Habito, fecha: Date, etiqueta: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: h.area.icono).foregroundStyle(h.area.color).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(h.titulo)
                Text("\(etiqueta) \(h.textoHora) · \(h.explicacion)")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
            }
            Spacer()
            Menu {
                Button {
                    Habitos.anotar(h, para: fecha, en: context)
                } label: { Label("Anotar para \(etiqueta.lowercased())", systemImage: "plus.circle") }
                Button {
                    Habitos.fijar(h, en: context)
                } label: { Label("Dejar con horario fijo (\(h.textoDias))", systemImage: "repeat") }
            } label: {
                Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(Tema.dorado)
            }
        }
    }
}
