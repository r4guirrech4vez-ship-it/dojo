import SwiftUI
import SwiftData

// MARK: - Modelo de ejercicios y planes

enum GrupoMuscular: String, CaseIterable, Identifiable {
    case pecho, espalda, piernas, hombros, brazos, core, cardio, movilidad, jiujitsu, calistenia

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .pecho: return "Pecho"
        case .espalda: return "Espalda"
        case .piernas: return "Piernas"
        case .hombros: return "Hombros"
        case .brazos: return "Brazos"
        case .core: return "Core"
        case .cardio: return "Cardio"
        case .movilidad: return "Movilidad"
        case .jiujitsu: return "Jiu jitsu"
        case .calistenia: return "Calistenia"
        }
    }

    var icono: String {
        switch self {
        case .pecho: return "figure.strengthtraining.traditional"
        case .espalda: return "figure.rower"
        case .piernas: return "figure.step.training"
        case .hombros: return "figure.arms.open"
        case .brazos: return "dumbbell.fill"
        case .core: return "figure.core.training"
        case .cardio: return "figure.run"
        case .movilidad: return "figure.flexibility"
        case .jiujitsu: return "figure.martial.arts"
        case .calistenia: return "figure.gymnastics"
        }
    }

    var color: Color {
        switch self {
        case .pecho: return Color(red: 0.95, green: 0.40, blue: 0.35)
        case .espalda: return Color(red: 0.35, green: 0.62, blue: 0.98)
        case .piernas: return Color(red: 0.45, green: 0.85, blue: 0.45)
        case .hombros: return Color(red: 0.98, green: 0.62, blue: 0.25)
        case .brazos: return Color(red: 0.85, green: 0.45, blue: 0.95)
        case .core: return Tema.dorado
        case .cardio: return Color(red: 1.0, green: 0.35, blue: 0.55)
        case .movilidad: return Color(red: 0.35, green: 0.85, blue: 0.85)
        case .jiujitsu: return Color(red: 0.75, green: 0.55, blue: 1.0)
        case .calistenia: return Color(red: 0.6, green: 0.8, blue: 0.3)
        }
    }
}

struct Ejercicio: Identifiable, Hashable {
    let nombre: String
    let grupo: GrupoMuscular
    let equipo: String
    let nivel: Int
    let pasos: [String]
    let consejo: String
    var id: String { nombre }

    var textoNivel: String { ["", "Principiante", "Intermedio", "Avanzado"][max(1, min(3, nivel))] }

    var urlVideo: URL? {
        var c = URLComponents(string: "https://www.youtube.com/results")
        c?.queryItems = [URLQueryItem(name: "search_query", value: "\(nombre) técnica correcta")]
        return c?.url
    }

    static func buscar(_ nombre: String) -> Ejercicio? {
        CatalogoEjercicios.todos.first { $0.nombre == nombre }
    }
}

struct ItemPlan: Identifiable, Hashable {
    let ejercicio: String
    let series: Int
    let reps: String
    var id: String { ejercicio }
}

struct PlanEntreno: Identifiable, Hashable {
    let nombre: String
    let descripcion: String
    let minutos: Int
    let icono: String
    let items: [ItemPlan]
    var id: String { nombre }

    var grupos: Set<GrupoMuscular> {
        Set(items.compactMap { Ejercicio.buscar($0.ejercicio)?.grupo })
    }

    static let todos: [PlanEntreno] = [
        PlanEntreno(nombre: "Fuerza para jiu jitsu", descripcion: "Agarre, cadera y empuje para dominar en el suelo.", minutos: 50, icono: "figure.martial.arts", items: [
            ItemPlan(ejercicio: "Dominadas con toalla", series: 4, reps: "5-8"),
            ItemPlan(ejercicio: "Swing con kettlebell", series: 4, reps: "15"),
            ItemPlan(ejercicio: "Sentadilla búlgara", series: 3, reps: "8 por pierna"),
            ItemPlan(ejercicio: "Flexiones explosivas", series: 3, reps: "8"),
            ItemPlan(ejercicio: "Paseo del granjero", series: 3, reps: "40 m"),
            ItemPlan(ejercicio: "Hollow hold", series: 3, reps: "30 s")]),
        PlanEntreno(nombre: "Full body sin equipo", descripcion: "Para la casa o un viaje. Todo el cuerpo en 35 minutos.", minutos: 35, icono: "figure.strengthtraining.functional", items: [
            ItemPlan(ejercicio: "Sentadilla", series: 4, reps: "15"),
            ItemPlan(ejercicio: "Flexiones de brazos", series: 4, reps: "12"),
            ItemPlan(ejercicio: "Zancadas", series: 3, reps: "10 por pierna"),
            ItemPlan(ejercicio: "Remo invertido", series: 3, reps: "10"),
            ItemPlan(ejercicio: "Plancha", series: 3, reps: "45 s"),
            ItemPlan(ejercicio: "Burpees", series: 3, reps: "10")]),
        PlanEntreno(nombre: "Gas para rodar", descripcion: "Circuito de cardio de lucha: 40 s de trabajo, 20 s de descanso.", minutos: 25, icono: "lungs.fill", items: [
            ItemPlan(ejercicio: "Saltar la cuerda", series: 3, reps: "2 min"),
            ItemPlan(ejercicio: "Burpees", series: 4, reps: "40 s"),
            ItemPlan(ejercicio: "Sprawl", series: 4, reps: "40 s"),
            ItemPlan(ejercicio: "Escaladores", series: 4, reps: "40 s"),
            ItemPlan(ejercicio: "Shadow boxing", series: 3, reps: "3 min")]),
        PlanEntreno(nombre: "Drills de jiu jitsu en casa", descripcion: "Movimientos base que todo cinturón negro repite miles de veces.", minutos: 30, icono: "figure.wrestling", items: [
            ItemPlan(ejercicio: "Escape de cadera (camarón)", series: 4, reps: "10 por lado"),
            ItemPlan(ejercicio: "Upa (puente)", series: 3, reps: "10 por lado"),
            ItemPlan(ejercicio: "Levantada técnica", series: 3, reps: "8 por lado"),
            ItemPlan(ejercicio: "Sprawl", series: 3, reps: "10"),
            ItemPlan(ejercicio: "Rodada adelante", series: 2, reps: "6"),
            ItemPlan(ejercicio: "Gateo de oso", series: 3, reps: "20 m"),
            ItemPlan(ejercicio: "Sit up con giro (jiu jitsu)", series: 3, reps: "10 por lado")]),
        PlanEntreno(nombre: "Core de acero", descripcion: "Abdomen y espalda baja fuertes para una guardia que no se rompe.", minutos: 20, icono: "figure.core.training", items: [
            ItemPlan(ejercicio: "Plancha", series: 3, reps: "45 s"),
            ItemPlan(ejercicio: "Plancha lateral", series: 3, reps: "30 s por lado"),
            ItemPlan(ejercicio: "Hollow hold", series: 3, reps: "30 s"),
            ItemPlan(ejercicio: "Dead bug", series: 3, reps: "10 por lado"),
            ItemPlan(ejercicio: "Elevación de piernas", series: 3, reps: "12"),
            ItemPlan(ejercicio: "Russian twist", series: 3, reps: "20")]),
        PlanEntreno(nombre: "Movilidad diaria", descripcion: "15 minutos para que el cuerpo dure muchos años más en el tatami.", minutos: 15, icono: "figure.flexibility", items: [
            ItemPlan(ejercicio: "Gato y camello", series: 1, reps: "10"),
            ItemPlan(ejercicio: "Movilidad de cadera 90/90", series: 2, reps: "8 por lado"),
            ItemPlan(ejercicio: "Rotación torácica", series: 2, reps: "8 por lado"),
            ItemPlan(ejercicio: "Estiramiento del psoas", series: 2, reps: "30 s por lado"),
            ItemPlan(ejercicio: "Mariposa", series: 2, reps: "45 s"),
            ItemPlan(ejercicio: "Sentadilla profunda sostenida", series: 2, reps: "1 min")]),
        PlanEntreno(nombre: "Boxeo con la consola", descripcion: "Juego de boxeo más trabajo de cuerpo: cardio de verdad en el living.", minutos: 40, icono: "gamecontroller.fill", items: [
            ItemPlan(ejercicio: "Rotación torácica", series: 1, reps: "8 por lado"),
            ItemPlan(ejercicio: "Jumping jacks", series: 2, reps: "40 s"),
            ItemPlan(ejercicio: "Boxeo en consola", series: 2, reps: "12 min"),
            ItemPlan(ejercicio: "Sprawl", series: 3, reps: "10"),
            ItemPlan(ejercicio: "Plancha", series: 3, reps: "40 s"),
            ItemPlan(ejercicio: "Estiramiento de hombros con palo", series: 1, reps: "1 min")]),
        PlanEntreno(nombre: "Tren superior en el gimnasio", descripcion: "Empuje y tracción con pesas.", minutos: 55, icono: "dumbbell.fill", items: [
            ItemPlan(ejercicio: "Press de banca con barra", series: 4, reps: "6-8"),
            ItemPlan(ejercicio: "Remo con barra", series: 4, reps: "8"),
            ItemPlan(ejercicio: "Press militar", series: 3, reps: "8"),
            ItemPlan(ejercicio: "Dominadas", series: 3, reps: "al fallo"),
            ItemPlan(ejercicio: "Curl martillo", series: 3, reps: "12"),
            ItemPlan(ejercicio: "Fondos en paralelas", series: 3, reps: "10")]),
        PlanEntreno(nombre: "Piernas en el gimnasio", descripcion: "Piernas fuertes para derribar y para la guardia.", minutos: 55, icono: "figure.step.training", items: [
            ItemPlan(ejercicio: "Sentadilla con barra", series: 4, reps: "6-8"),
            ItemPlan(ejercicio: "Peso muerto rumano", series: 4, reps: "8"),
            ItemPlan(ejercicio: "Prensa de piernas", series: 3, reps: "12"),
            ItemPlan(ejercicio: "Curl femoral", series: 3, reps: "12"),
            ItemPlan(ejercicio: "Hip thrust con barra", series: 3, reps: "10"),
            ItemPlan(ejercicio: "Elevación de talones", series: 3, reps: "15")])
    ]
}

// MARK: - Recomendación

enum Entrenador {
    private static func clave(_ g: GrupoMuscular) -> String { "entreno-\(g.rawValue)" }

    static func ultimo(_ g: GrupoMuscular) -> Date? {
        let t = UserDefaults.standard.double(forKey: clave(g))
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    static func marcar(_ grupos: Set<GrupoMuscular>) {
        for g in grupos { UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: clave(g)) }
    }

    /// El plan cuyos grupos llevan más tiempo sin entrenarse. Si ya entrenaste hoy, movilidad.
    static func recomendado() -> (plan: PlanEntreno, motivo: String) {
        let cal = Calendar.current
        let hoyEntrenado = GrupoMuscular.allCases.contains { g in
            g != .movilidad && (ultimo(g).map { cal.isDateInToday($0) } ?? false)
        }
        if hoyEntrenado, let mov = PlanEntreno.todos.first(where: { $0.nombre == "Movilidad diaria" }) {
            return (mov, "Ya entrenaste hoy. Recupera con movilidad para llegar entero a mañana.")
        }
        func antiguedad(_ p: PlanEntreno) -> Double {
            let fechas = p.grupos.map { ultimo($0)?.timeIntervalSince1970 ?? 0 }
            return fechas.max() ?? 0
        }
        let enCasa = (UserDefaults.standard.string(forKey: Equipamiento.claveLugar) ?? "casa") != "gimnasio"
        let candidatos = PlanEntreno.todos.filter { !enCasa || !$0.nombre.localizedCaseInsensitiveContains("gimnasio") }
        let plan = candidatos.min { antiguedad($0) < antiguedad($1) } ?? PlanEntreno.todos[0]
        let dias = plan.grupos.compactMap { ultimo($0) }.max().map { cal.dateComponents([.day], from: $0, to: Date()).day ?? 0 }
        let motivo = dias.map { "Hace \($0) días que no trabajas \(plan.grupos.map(\.nombre).sorted().joined(separator: ", ").lowercased())." }
            ?? "Todavía no entrenas estos grupos en Dojo. Buen momento para partir."
        return (plan, motivo)
    }
}

// MARK: - Pantalla principal de deporte

struct DeporteView: View {
    @State private var busqueda = ""
    @State private var grupo: GrupoMuscular?
    @State private var soloPuedo = true
    @AppStorage(Equipamiento.claveLugar) private var lugar = "casa"
    @AppStorage(Equipamiento.claveMio) private var mio = Equipamiento.porDefecto

    private var equipo: Set<String> { Equipamiento.disponibles(lugar: lugar, mio: mio) }

    private var filtrados: [Ejercicio] {
        let eq = equipo
        return CatalogoEjercicios.todos.filter { e in
            (grupo == nil || e.grupo == grupo)
                && (!soloPuedo || e.disponible(con: eq))
                && (busqueda.isEmpty || Sugerencias.coincide(busqueda, con: e.nombre + " " + e.grupo.nombre))
        }
    }

    var body: some View {
        let rec = Entrenador.recomendado()
        let eq = equipo
        List {
            Section {
                Picker("Dónde entrenas", selection: $lugar) {
                    Label("Casa", systemImage: "house.fill").tag("casa")
                    Label("Gimnasio", systemImage: "dumbbell.fill").tag("gimnasio")
                }
                .pickerStyle(.segmented)
                if lugar == "casa" {
                    NavigationLink {
                        MiEquipoView()
                    } label: {
                        let n = Equipamiento.conjunto(mio).count
                        Label(n == 0 ? "Mi equipamiento: nada (solo peso corporal)" : "Mi equipamiento: \(Equipamiento.conjunto(mio).sorted().joined(separator: ", "))",
                              systemImage: "shippingbox.fill")
                            .lineLimit(2)
                    }
                }
            } footer: {
                Text(lugar == "casa"
                     ? "En casa, los ejercicios que piden algo que no tienes se cambian solos por uno equivalente."
                     : "En el gimnasio se usan los ejercicios originales de cada plan.")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                NavigationLink {
                    EntrenarView(plan: rec.plan)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Recomendado para hoy", systemImage: "sparkles")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Tema.dorado)
                        Text(rec.plan.nombre).font(.headline)
                        Text(rec.motivo).font(.caption).foregroundStyle(Tema.tenue)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listRowBackground(Tema.tarjeta)

            Section("Planes de entrenamiento") {
                ForEach(PlanEntreno.todos) { p in
                    NavigationLink {
                        EntrenarView(plan: p)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: p.icono)
                                .font(.title3)
                                .foregroundStyle(Tema.dorado)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.nombre)
                                Text("\(p.minutos) min · \(p.items.count) ejercicios · \(p.descripcion)")
                                    .font(.caption)
                                    .foregroundStyle(Tema.tenue)
                                    .lineLimit(2)
                                let cambios = Entrenador.cambios(en: p, con: eq)
                                if cambios > 0 {
                                    Label("\(cambios) \(cambios == 1 ? "ejercicio adaptado" : "ejercicios adaptados") a tu equipo",
                                          systemImage: "arrow.triangle.swap")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                }
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip("Todos", activo: grupo == nil, color: Tema.dorado) { grupo = nil }
                        ForEach(GrupoMuscular.allCases) { g in
                            chip(g.nombre, activo: grupo == g, color: g.color) { grupo = (grupo == g ? nil : g) }
                        }
                    }
                }
                Toggle("Solo lo que puedo hacer aquí", isOn: $soloPuedo).tint(Tema.dorado)
                ForEach(filtrados) { e in
                    NavigationLink {
                        EjercicioView(ejercicio: e)
                    } label: {
                        FilaEjercicio(ejercicio: e, disponible: e.disponible(con: eq))
                    }
                }
            } header: {
                Text("Biblioteca · \(CatalogoEjercicios.todos.count) ejercicios")
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Deporte")
        .searchable(text: $busqueda, prompt: "Buscar ejercicio")
    }

    private func chip(_ texto: String, activo: Bool, color: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Text(texto)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(activo ? color : Color.white.opacity(0.08), in: Capsule())
                .foregroundStyle(activo ? Color.black : Color.white)
        }
        .buttonStyle(.plain)
    }
}

struct FilaEjercicio: View {
    let ejercicio: Ejercicio
    var disponible: Bool = true
    var enVezDe: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: ejercicio.grupo.icono)
                .foregroundStyle(ejercicio.grupo.color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(ejercicio.nombre)
                Text("\(ejercicio.grupo.nombre) · \(ejercicio.equipo) · \(ejercicio.textoNivel)")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
                if let enVezDe {
                    Label("En vez de \(enVezDe)", systemImage: "arrow.triangle.swap")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                } else if !disponible {
                    Label("Te falta: \(ejercicio.equipo)", systemImage: "xmark.circle")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }
        }
    }
}

struct EjercicioView: View {
    let ejercicio: Ejercicio
    @State private var animar = false
    @State private var contar: TipoConteo?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(ejercicio.grupo.color.opacity(0.18))
                        .frame(width: 170, height: 170)
                        .scaleEffect(animar ? 1.06 : 0.94)
                    Image(systemName: ejercicio.grupo.icono)
                        .font(.system(size: 80))
                        .foregroundStyle(ejercicio.grupo.color)
                        .symbolEffect(.bounce, value: animar)
                }
                .padding(.top, 8)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { animar = true }
                }

                HStack(spacing: 10) {
                    Dato(valor: ejercicio.grupo.nombre, titulo: "Grupo", icono: "scope", color: ejercicio.grupo.color)
                    Dato(valor: ejercicio.textoNivel, titulo: "Nivel", icono: "chart.bar.fill")
                    Dato(valor: ejercicio.equipo, titulo: "Equipo", icono: "dumbbell.fill",
                         color: Color(red: 0.35, green: 0.62, blue: 0.98))
                }

                TituloSeccion(texto: "Cómo se hace")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(ejercicio.pasos.enumerated()), id: \.offset) { i, paso in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(i + 1)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.black)
                                    .frame(width: 26, height: 26)
                                    .background(Tema.dorado, in: Circle())
                                Text(paso).font(.subheadline)
                            }
                        }
                    }
                }

                TituloSeccion(texto: "Consejo del Sensei")
                Tarjeta {
                    Label(ejercicio.consejo, systemImage: "lightbulb.fill")
                        .font(.subheadline)
                }

                if let tipo = TipoConteo.para(ejercicio) {
                    Button { contar = tipo } label: {
                        Label("Contar con la cámara", systemImage: "camera.viewfinder")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Tema.dorado, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    if let u = Progresion.ultima(ejercicio.nombre) {
                        Text("Tu última marca: \(u.texto) · \(u.fecha.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption).foregroundStyle(Tema.tenue)
                    }
                }

                let eq = Equipamiento.disponibles()
                if !ejercicio.disponible(con: eq) {
                    TituloSeccion(texto: "Sin \(ejercicio.equipo.lowercased())? Haz esto")
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Entrenador.alternativas(para: ejercicio, con: eq).prefix(4)) { alt in
                                NavigationLink {
                                    EjercicioView(ejercicio: alt)
                                } label: {
                                    HStack {
                                        FilaEjercicio(ejercicio: alt)
                                        Spacer()
                                        Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if let url = ejercicio.urlVideo {
                    Link(destination: url) {
                        Label("Ver videos de la técnica", systemImage: "play.rectangle.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.8), in: Capsule())
                    }
                }
            }
            .padding(16)
        }
        .background(FondoAnimado(color: ejercicio.grupo.color))
        .fullScreenCover(isPresented: Binding(get: { contar != nil }, set: { if !$0 { contar = nil } })) {
            if let tipo = contar { ContadorRepsView(ejercicio: ejercicio, tipo: tipo) }
        }
        .navigationTitle(ejercicio.nombre)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Entrenar un plan (cronometrado y con GPS)

struct EntrenarView: View {
    let plan: PlanEntreno

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var lugares: [Lugar]

    @State private var inicio: Date?
    @State private var gpsInicio: (lat: Double, lon: Double, lugar: String)?
    @State private var hechas: [String: Int] = [:]
    @State private var descansoHasta: Date?
    @State private var guardando = false
    @State private var terminado = false
    /// Cambios elegidos a mano: id del ítem → nombre del ejercicio.
    @State private var cambios: [String: String] = [:]
    @State private var repsHoy: [String: String] = [:]
    @State private var kgHoy: [String: String] = [:]
    @AppStorage(Equipamiento.claveLugar) private var lugar = "casa"
    @AppStorage(Equipamiento.claveMio) private var mio = Equipamiento.porDefecto

    private var equipo: Set<String> { Equipamiento.disponibles(lugar: lugar, mio: mio) }

    /// Ejercicio que toca para el ítem: el elegido a mano, el original si lo puedes hacer, o un reemplazo.
    private func resolver(_ item: ItemPlan) -> Ejercicio? {
        if let n = cambios[item.id], let e = Ejercicio.buscar(n) { return e }
        guard let original = Ejercicio.buscar(item.ejercicio) else { return nil }
        if original.disponible(con: equipo) { return original }
        let enPlan = Set(plan.items.map(\.ejercicio))
        return Entrenador.alternativa(para: original, con: equipo, evitando: enPlan) ?? original
    }

    private var gruposHechos: Set<GrupoMuscular> { Set(plan.items.compactMap { resolver($0)?.grupo }) }

    private var totalSeries: Int { plan.items.reduce(0) { $0 + $1.series } }
    private var seriesHechas: Int { hechas.values.reduce(0, +) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Tarjeta {
                    VStack(spacing: 10) {
                        Text(plan.descripcion).font(.subheadline).foregroundStyle(Tema.tenue)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if let inicio {
                            Text(inicio, style: .timer)
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            BarraProgreso(valor: Double(seriesHechas) / Double(max(1, totalSeries)), color: .green)
                            Text("\(seriesHechas) de \(totalSeries) series").font(.caption).foregroundStyle(Tema.tenue)
                            HStack(spacing: 6) {
                                Image(systemName: gpsInicio == nil ? "location.slash.fill" : "location.fill")
                                    .foregroundStyle(gpsInicio == nil ? Color.orange : Color.green)
                                Text(gpsInicio.map { $0.lugar.isEmpty ? "Inicio con GPS" : "Inicio en \($0.lugar)" } ?? "Buscando GPS de inicio…")
                            }
                            .font(.caption)
                            .foregroundStyle(Tema.tenue)
                        } else {
                            Button(action: empezar) {
                                Label("Empezar entrenamiento", systemImage: "play.fill")
                                    .font(.headline)
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Tema.dorado, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            Text("Se cronometra y guarda tu ubicación al empezar y al terminar: cuenta como deporte comprobado.")
                                .font(.caption)
                                .foregroundStyle(Tema.tenue)
                        }
                    }
                }

                if let fin = descansoHasta {
                    TimelineView(.periodic(from: .now, by: 1)) { linea in
                        let resta = Int(fin.timeIntervalSince(linea.date).rounded(.up))
                        Tarjeta {
                            HStack {
                                Label(resta > 0 ? "Descanso: \(resta) s" : "¡A la siguiente serie!", systemImage: "hourglass")
                                    .font(.headline)
                                    .foregroundStyle(resta > 0 ? Color.white : Color.green)
                                Spacer()
                                Button("Saltar") { descansoHasta = nil }.font(.footnote)
                            }
                        }
                    }
                }

                ForEach(plan.items) { item in
                    if let e = resolver(item) {
                        Tarjeta {
                            VStack(alignment: .leading, spacing: 10) {
                                NavigationLink {
                                    EjercicioView(ejercicio: e)
                                } label: {
                                    HStack {
                                        FilaEjercicio(ejercicio: e, disponible: e.disponible(con: equipo),
                                                      enVezDe: e.nombre == item.ejercicio ? nil : item.ejercicio)
                                        Spacer()
                                        Image(systemName: "info.circle").foregroundStyle(Tema.tenue)
                                    }
                                }
                                .buttonStyle(.plain)
                                HStack(spacing: 8) {
                                    Text("\(item.series) × \(item.reps)").font(.subheadline.weight(.semibold))
                                    menuCambiar(item, actual: e)
                                    Spacer()
                                    ForEach(0..<item.series, id: \.self) { i in
                                        let hecha = (hechas[item.id] ?? 0) > i
                                        Button {
                                            marcar(item, serie: i)
                                        } label: {
                                            Image(systemName: hecha ? "checkmark.circle.fill" : "circle")
                                                .font(.title3)
                                                .foregroundStyle(hecha ? Color.green : Tema.tenue)
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(inicio == nil)
                                    }
                                }
                                filaMarca(item, e)
                            }
                        }
                    }
                }

                if inicio != nil {
                    Button(action: terminar) {
                        Label(guardando ? "Guardando…" : "Terminar entrenamiento", systemImage: "stop.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.85), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(guardando)
                }
            }
            .padding(16)
        }
        .background(FondoAnimado())
        .navigationTitle(plan.nombre)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: seriesHechas)
        .alert("Entrenamiento guardado", isPresented: $terminado) {
            Button("Oss") { dismiss() }
        } message: {
            Text("Quedó registrado como deporte en tu bitácora.")
        }
    }

    private func menuCambiar(_ item: ItemPlan, actual: Ejercicio) -> some View {
        let original = Ejercicio.buscar(item.ejercicio)
        let enPlan = Set(plan.items.map(\.ejercicio))
        var opciones = Entrenador.alternativas(para: original ?? actual, con: equipo, evitando: enPlan)
        if let original, original.disponible(con: equipo), original.nombre != actual.nombre {
            opciones.insert(original, at: 0)
        }
        opciones = opciones.filter { $0.nombre != actual.nombre }
        return Menu {
            ForEach(Array(opciones.prefix(8))) { alt in
                Button {
                    cambios[item.id] = alt.nombre
                } label: {
                    Text(alt.nombre == item.ejercicio ? "\(alt.nombre) (original)" : "\(alt.nombre) · \(alt.equipo)")
                }
            }
        } label: {
            Label("Cambiar", systemImage: "arrow.triangle.swap")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.08), in: Capsule())
        }
        .disabled(opciones.isEmpty)
    }

    private func empezar() {
        inicio = Date()
        Task { @MainActor in
            if let u = await Ubicador.shared.ubicacionActual() {
                gpsInicio = (u.coordinate.latitude, u.coordinate.longitude, Lugares.nombre(para: u, en: lugares))
            }
        }
    }

    private func marcar(_ item: ItemPlan, serie: Int) {
        let actual = hechas[item.id] ?? 0
        if serie < actual {
            hechas[item.id] = serie
        } else {
            hechas[item.id] = serie + 1
            descansoHasta = Date().addingTimeInterval(item.reps.contains("min") ? 60 : 75)
        }
    }

    private func filaMarca(_ item: ItemPlan, _ e: Ejercicio) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let u = Progresion.ultima(e.nombre) {
                Label("La vez anterior: \(u.texto). \(Progresion.sugerencia(e.nombre))", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.caption)
                    .foregroundStyle(Tema.dorado)
            }
            HStack(spacing: 8) {
                TextField("Reps", text: Binding(get: { repsHoy[item.id] ?? "" }, set: { repsHoy[item.id] = $0 }))
                    .keyboardType(.numberPad)
                    .frame(width: 70)
                    .textFieldStyle(.roundedBorder)
                if e.equipo != "Sin equipo" && e.equipo != "Tatami" {
                    TextField("Kg", text: Binding(get: { kgHoy[item.id] ?? "" }, set: { kgHoy[item.id] = $0 }))
                        .keyboardType(.decimalPad)
                        .frame(width: 70)
                        .textFieldStyle(.roundedBorder)
                }
                Text("de tu mejor serie").font(.caption2).foregroundStyle(Tema.tenue)
            }
        }
    }

    private func guardarMarcas() {
        for item in plan.items {
            guard let e = resolver(item), let r = Int(repsHoy[item.id] ?? ""), r > 0 else { continue }
            let kg = Double((kgHoy[item.id] ?? "").replacingOccurrences(of: ",", with: ".")) ?? 0
            Progresion.guardar(e.nombre, reps: r, kg: kg)
        }
    }

    private func terminar() {
        guard let inicio else { return }
        guardando = true
        guardarMarcas()
        let fecha = Date()
        let minutos = min(960, max(1, Int(fecha.timeIntervalSince(inicio) / 60)))
        let gi = gpsInicio
        Task { @MainActor in
            let fin = await Ubicador.shared.ubicacionActual()
            Game.registrarTiempo(.deporte, minutos: minutos,
                                 nota: "Entreno: \(plan.nombre) (\(seriesHechas)/\(totalSeries) series)",
                                 fecha: fecha, comprobado: true,
                                 latInicio: gi?.lat, lonInicio: gi?.lon, lugarInicio: gi?.lugar ?? "",
                                 latFin: fin?.coordinate.latitude, lonFin: fin?.coordinate.longitude,
                                 lugarFin: fin.map { Lugares.nombre(para: $0, en: lugares) } ?? "",
                                 inicioMedido: inicio, en: context)
            Entrenador.marcar(gruposHechos)
            guardando = false
            terminado = true
        }
    }
}
