import SwiftUI
import SwiftData
import UserNotifications

// MARK: - Detonantes de los vicios

enum Detonantes {
    static let opciones = ["Estrés", "Aburrimiento", "Después de comer", "Con café", "Con alcohol", "Amigos",
                           "Discusión", "Cansancio", "Celular o redes", "Soledad", "Celebración", "Otro"]

    struct Episodio {
        let fecha: Date
        let detonante: String
        let resistio: Bool
    }

    static func registrar(_ v: Vice, detonante: String, resistio: Bool) {
        let linea = "\(Int(Date().timeIntervalSince1970))|\(detonante.replacingOccurrences(of: "|", with: " "))|\(resistio ? 1 : 0)"
        v.episodios = v.episodios.isEmpty ? linea : v.episodios + "\n" + linea
        programarRiesgo(v)
    }

    static func episodios(_ v: Vice) -> [Episodio] {
        v.episodios.split(separator: "\n").compactMap { l in
            let p = l.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard p.count == 3, let t = Double(p[0]) else { return nil }
            return Episodio(fecha: Date(timeIntervalSince1970: t), detonante: p[1], resistio: p[2] == "1")
        }
    }

    /// Hora del día con más episodios (necesita al menos 3).
    static func horaRiesgo(_ v: Vice) -> Int? {
        let e = episodios(v)
        guard e.count >= 3 else { return nil }
        var porHora: [Int: Int] = [:]
        for x in e { porHora[Calendar.current.component(.hour, from: x.fecha), default: 0] += 1 }
        return porHora.max { $0.value < $1.value }?.key
    }

    static func principales(_ v: Vice) -> [(String, Int)] {
        let e = episodios(v).filter { $0.detonante != "Recaída" }
        return Dictionary(grouping: e, by: \.detonante).map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
    }

    /// Aviso diario 30 minutos antes de tu hora de riesgo.
    static func programarRiesgo(_ v: Vice) {
        let id = "riesgo-\(Int(v.createdAt.timeIntervalSince1970))"
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: [id])
        guard !v.archivado, let h = horaRiesgo(v) else { return }
        let top = principales(v).first?.0 ?? ""
        let c = UNMutableNotificationContent()
        c.title = "Se acerca tu hora de riesgo"
        c.body = "Sueles tener ganas de \(v.name.lowercased()) cerca de las \(h):00\(top.isEmpty ? "" : " (\(top.lowercased()))"). Ten listo tu plan B\(v.porQue.isEmpty ? "." : ". Por \(v.porQue).")"
        c.sound = .default
        c.interruptionLevel = .timeSensitive
        var comps = DateComponents()
        comps.hour = h == 0 ? 23 : h - 1
        comps.minute = 30
        centro.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
    }
}

struct PatronVicio: View {
    let vicio: Vice

    var body: some View {
        let e = Detonantes.episodios(vicio)
        let top = Array(Detonantes.principales(vicio).prefix(4))
        Tarjeta {
            VStack(alignment: .leading, spacing: 10) {
                if e.isEmpty {
                    Text("Cada vez que uses \"Tengo ganas\", marca qué lo detonó. Con 3 registros Dojo aprende tu hora de riesgo y te avisa antes.")
                        .font(.subheadline)
                        .foregroundStyle(Tema.tenue)
                } else {
                    HStack {
                        Dato(valor: "\(e.filter(\.resistio).count)", titulo: "Resistidas", icono: "shield.fill", color: .green)
                        Dato(valor: "\(e.filter { !$0.resistio }.count)", titulo: "Recaídas", icono: "xmark.octagon.fill", color: .red)
                        Dato(valor: Detonantes.horaRiesgo(vicio).map { "\($0):00" } ?? "—", titulo: "Hora de riesgo", icono: "clock.badge.exclamationmark", color: .orange)
                    }
                    ForEach(top, id: \.0) { par in
                        HStack {
                            Text(par.0).font(.subheadline)
                            Spacer()
                            Text("\(par.1) \(par.1 == 1 ? "vez" : "veces")").font(.caption).foregroundStyle(Tema.tenue)
                        }
                    }
                    if Detonantes.horaRiesgo(vicio) != nil {
                        Label("Te aviso cada día 30 minutos antes de tu hora de riesgo.", systemImage: "bell.badge.fill")
                            .font(.caption)
                            .foregroundStyle(Tema.dorado)
                    }
                }
            }
        }
    }
}

// MARK: - Plan de mañana

struct PropuestaPlan: Identifiable {
    let id = UUID()
    var titulo: String
    var area: Area
    var dificultad: Dificultad
    var hora: Int
    var minuto: Int
    var motivo: String
    var incluir = true
}

enum Planificador {
    @MainActor
    static func proponer(tareas: [TaskItem], rutinas: [Rutina], eventos: [XPEvent]) -> [PropuestaPlan] {
        let cal = Calendar.current
        let manana = cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let yaManana = Set(tareas.filter { t in t.pendiente && (t.dueDate.map { cal.isDate($0, inSameDayAs: manana) } ?? false) }
            .map { Sugerencias.normalizar($0.title) })
        var lista: [PropuestaPlan] = []
        var vistos = yaManana
        func agregar(_ p: PropuestaPlan) {
            let k = Sugerencias.normalizar(p.titulo)
            guard !vistos.contains(k) else { return }
            vistos.insert(k)
            lista.append(p)
        }
        // 1. Hábitos que sueles hacer ese día.
        for h in Habitos.para(manana, tareas: tareas, rutinas: rutinas).prefix(5) {
            agregar(PropuestaPlan(titulo: h.titulo, area: h.area, dificultad: h.dificultad, hora: h.hora, minuto: h.minuto,
                                  motivo: "Lo sueles hacer \(h.textoDias)"))
        }
        // 2. Entrenamiento recomendado.
        let rec = Entrenador.recomendado()
        agregar(PropuestaPlan(titulo: "Entrenar: \(rec.plan.nombre)", area: .salud, dificultad: .media, hora: 19, minuto: 0,
                              motivo: rec.motivo))
        // 3. Familia, siempre: es tu porqué.
        if !lista.contains(where: { $0.area == .familia }) {
            agregar(PropuestaPlan(titulo: "30 minutos de calidad con mi familia, sin celular", area: .familia, dificultad: .media,
                                  hora: 20, minuto: 0, motivo: "Tu porqué son tus hijos y tu esposa"))
        }
        // 4. Pendientes sin fecha, las más difíciles primero.
        for t in tareas.filter({ $0.pendiente && $0.dueDate == nil }).sorted(by: { $0.dificultadRaw > $1.dificultadRaw }).prefix(2) {
            agregar(PropuestaPlan(titulo: t.title, area: t.area, dificultad: t.dificultad, hora: 10, minuto: 0,
                                  motivo: "Pendiente sin fecha desde el \(t.createdAt.formatted(date: .abbreviated, time: .omitted))"))
        }
        // 5. El área más abandonada de la semana.
        let hace7 = cal.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let porArea = Dictionary(grouping: eventos.filter { $0.date >= hace7 && $0.amount > 0 }, by: \.areaRaw)
            .mapValues { $0.reduce(0) { $0 + $1.amount } }
        if let floja = Area.allCases.min(by: { (porArea[$0.rawValue] ?? 0) < (porArea[$1.rawValue] ?? 0) }) {
            let idea = Sensei.idea(para: floja)
            agregar(PropuestaPlan(titulo: idea.titulo, area: floja, dificultad: idea.dificultad, hora: 12, minuto: 0,
                                  motivo: "\(floja.nombre) es tu área más abandonada esta semana"))
        }
        return lista.sorted { ($0.hora, $0.minuto) < ($1.hora, $1.minuto) }
    }
}

struct PlanMananaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var tareas: [TaskItem]
    @Query private var rutinas: [Rutina]
    @Query private var eventos: [XPEvent]
    @State private var propuestas: [PropuestaPlan] = []
    @State private var cargado = false
    @State private var estrategia = ""
    @State private var pensando = false
    @State private var listo = false

    var body: some View {
        List {
            Section {
                Text("Todo lo que anotes hoy para mañana queda planificado y vale el 100% con evidencia. Desmarca lo que no quieras.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.tenue)
                if !estrategia.isEmpty {
                    Label(estrategia, systemImage: "sparkles").font(.subheadline)
                } else if pensando {
                    HStack { ProgressView(); Text("El Sensei está pensando tu día…").font(.caption).foregroundStyle(Tema.tenue) }
                }
            }
            .listRowBackground(Tema.tarjeta)

            Section("Propuesta para mañana") {
                ForEach($propuestas) { $p in
                    HStack(alignment: .top, spacing: 12) {
                        Button { p.incluir.toggle() } label: {
                            Image(systemName: p.incluir ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(p.incluir ? Tema.dorado : Tema.tenue)
                        }
                        .buttonStyle(.plain)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(p.titulo)
                            Text(p.motivo).font(.caption).foregroundStyle(Tema.tenue)
                            DatePicker("Hora", selection: Binding(
                                get: { Calendar.current.date(bySettingHour: p.hora, minute: p.minuto, second: 0, of: Date()) ?? Date() },
                                set: { d in
                                    let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                    p.hora = c.hour ?? p.hora
                                    p.minuto = c.minute ?? p.minuto
                                }), displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                    }
                }
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                Button {
                    crear()
                } label: {
                    Label(listo ? "Plan creado" : "Crear \(propuestas.filter(\.incluir).count) tareas para mañana", systemImage: "calendar.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Tema.dorado)
                .foregroundStyle(.black)
                .disabled(listo || !propuestas.contains(where: \.incluir))
            }
            .listRowBackground(Color.clear)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Plan de mañana")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !cargado else { return }
            cargado = true
            propuestas = Planificador.proponer(tareas: tareas, rutinas: rutinas, eventos: eventos)
            guard SenseiIA.disponible else { return }
            pensando = true
            let lista = propuestas.map { "\(String(format: "%02d:%02d", $0.hora, $0.minuto)) \($0.titulo)" }.joined(separator: "; ")
            Task { @MainActor in
                estrategia = await SenseiIA.escribir(
                    instrucciones: "Eres el Sensei de Dojo, entrenador de disciplina al estilo de un profesor de jiu jitsu. Español de Chile, de tú. Responde en máximo 3 frases.",
                    pedido: "Este es mi plan para mañana: \(lista). Dame la estrategia: en qué orden atacarlo y cuál es la tarea clave que no puedo dejar de hacer.")
                pensando = false
            }
        }
    }

    private func crear() {
        let cal = Calendar.current
        let manana = cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        for p in propuestas where p.incluir {
            let cuando = cal.date(bySettingHour: p.hora, minute: p.minuto, second: 0, of: manana) ?? manana
            if let existente = tareas.first(where: { $0.pendiente && $0.dueDate == nil && Sugerencias.normalizar($0.title) == Sugerencias.normalizar(p.titulo) }) {
                existente.dueDate = cuando
                existente.remind = true
                Notifier.programar(id: existente.notificationID, titulo: "Tarea pendiente", cuerpo: existente.title, fecha: cuando)
            } else {
                let t = TaskItem(title: p.titulo, area: p.area, dificultad: p.dificultad, dueDate: cuando, remind: true)
                context.insert(t)
                Notifier.programar(id: t.notificationID, titulo: "Tarea pendiente", cuerpo: t.title, fecha: cuando)
            }
        }
        try? context.save()
        listo = true
    }
}

// MARK: - Revisión semanal

struct RevisionSemanalView: View {
    @Query private var eventos: [XPEvent]
    @Query private var tareas: [TaskItem]
    @Query private var registros: [TimeEntry]
    @Query private var vicios: [Vice]
    @State private var texto = ""
    @State private var pensando = false

    private var desde: Date { Calendar.current.date(byAdding: .day, value: -7, to: Calendar.current.startOfDay(for: Date())) ?? Date() }

    private var resumen: String {
        let cal = Calendar.current
        let ev = eventos.filter { $0.date >= desde }
        let xp = ev.reduce(0) { $0 + $1.amount }
        let porDia = Dictionary(grouping: ev) { cal.startOfDay(for: $0.date) }.mapValues { $0.reduce(0) { $0 + $1.amount } }
        let cumplidos = porDia.values.filter { $0 >= Game.metaDiaria }.count
        let hechas = tareas.filter { $0.isDone && !$0.anulada && ($0.completedAt ?? .distantPast) >= desde }
        let no = tareas.filter { $0.noRealizada && ($0.fechaNoRealizada ?? .distantPast) >= desde }
        let motivos = Dictionary(grouping: no, by: { $0.motivoNoRealizada.components(separatedBy: ":").first ?? "" })
            .map { "\($0.key) (\($0.value.count))" }.joined(separator: ", ")
        let tiempo = CategoriaTiempo.allCases.map { c in
            "\(c.nombre) \(Formato.duracion(registros.filter { !$0.anulada && $0.categoria == c && $0.date >= desde }.reduce(0) { $0 + $1.minutes }))"
        }.joined(separator: ", ")
        let limpio = vicios.filter { !$0.archivado }.map { v in
            let n = (0..<7).filter { i in Game.confirmado(v, el: cal.date(byAdding: .day, value: -i, to: Date()) ?? Date()) }.count
            return "\(v.name): \(n)/7 días confirmados, \(v.relapses) recaídas en total"
        }.joined(separator: "; ")
        return """
        Últimos 7 días: \(xp) XP, \(cumplidos)/7 días cumplidos (meta \(Game.metaDiaria) XP).
        Tareas completadas: \(hechas.count). No realizadas: \(no.count)\(motivos.isEmpty ? "" : " (motivos: \(motivos))").
        Tiempo: \(tiempo).
        Vicios: \(limpio.isEmpty ? "ninguno" : limpio).
        """
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Tarjeta {
                    Text(resumen).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                }
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Revisión del Sensei", systemImage: "sparkles").font(.headline).foregroundStyle(Tema.dorado)
                        if !texto.isEmpty {
                            Text(texto).font(.subheadline)
                        } else if pensando {
                            ProgressView("Escribiendo tu revisión…")
                        } else if !SenseiIA.disponible {
                            Text(SenseiIA.motivoNoDisponible).font(.caption).foregroundStyle(Tema.tenue)
                        }
                        if SenseiIA.disponible && !pensando {
                            Button(texto.isEmpty ? "Escribir mi revisión" : "Escribir de nuevo") { escribir() }
                                .buttonStyle(.borderedProminent).tint(Tema.dorado).foregroundStyle(.black)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(FondoAnimado())
        .navigationTitle("Revisión semanal")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func escribir() {
        pensando = true
        let r = resumen
        Task { @MainActor in
            texto = await SenseiIA.escribir(
                instrucciones: "Eres el Sensei de Dojo, entrenador de disciplina al estilo de un profesor de jiu jitsu, exigente pero cercano. Español de Chile, de tú. Usa solo los datos que te doy, sin inventar.",
                pedido: "Hazme la revisión de mi semana en 3 partes cortas: lo que hice bien, el patrón que me está frenando y las 3 cosas a cambiar la próxima semana.\n\(r)")
            pensando = false
        }
    }

    static func programarAviso() {
        let c = UNMutableNotificationContent()
        c.title = "Tu revisión semanal"
        c.body = "Domingo: mira cómo te fue esta semana y qué cambiar. Perfil › Revisión semanal."
        c.sound = .default
        var comps = DateComponents()
        comps.weekday = 1
        comps.hour = 20
        comps.minute = 0
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "revision-semanal", content: c,
                                                                     trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
    }
}
