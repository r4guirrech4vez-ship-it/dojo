import SwiftUI
import SwiftData

// MARK: - Accesos a los módulos (en Hoy)

struct AccesosModulos: View {
    @ScaledMetric(relativeTo: .caption2) private var ancho: CGFloat = 80

    private struct Acceso: Identifiable {
        let id: String
        let icono: String
        let color: Color
    }

    private let accesos: [Acceso] = [
        Acceso(id: "Familia", icono: "figure.2.and.child.holdinghands", color: Color(red: 1.0, green: 0.45, blue: 0.55)),
        Acceso(id: "Jiu jitsu", icono: "figure.martial.arts", color: Tema.dorado),
        Acceso(id: "Reflexión", icono: "moon.stars.fill", color: Color(red: 0.68, green: 0.52, blue: 0.98)),
        Acceso(id: "Vencimientos", icono: "calendar.badge.exclamationmark", color: Color(red: 0.35, green: 0.62, blue: 0.98)),
        Acceso(id: "Logros", icono: "trophy.fill", color: Color(red: 1.0, green: 0.55, blue: 0.20))
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(accesos) { a in
                    NavigationLink {
                        destino(a.id)
                    } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16).fill(Tema.grafito.opacity(0.9))
                                RoundedRectangle(cornerRadius: 16).strokeBorder(a.color.opacity(0.35))
                                Image(systemName: a.icono).font(.title3).foregroundStyle(a.color)
                            }
                            .frame(width: 58, height: 58)
                            Text(a.id).font(.caption2.weight(.medium)).foregroundStyle(.white)
                        }
                        .frame(width: ancho)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PresionDojo())
                }
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private func destino(_ id: String) -> some View {
        switch id {
        case "Familia": FamiliaView()
        case "Jiu jitsu": JiuJitsuView()
        case "Reflexión": ReflexionView()
        case "Vencimientos": PlazosView()
        default: LogrosView()
        }
    }
}

/// Tarjeta de la noche en Hoy: aparece desde las 19:00 si aún no reflexionas.
struct TarjetaNoche: View {
    @ObservedObject private var m = Modulos.shared

    var body: some View {
        if Calendar.current.component(.hour, from: Date()) >= 19 && m.reflexionDeHoy == nil {
            NavigationLink {
                ReflexionView()
            } label: {
                Tarjeta {
                    HStack(spacing: 14) {
                        Image(systemName: "moon.stars.fill").font(.title2)
                            .foregroundStyle(Color(red: 0.68, green: 0.52, blue: 0.98)).frame(width: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Reflexión de la noche").font(.headline).foregroundStyle(.white)
                            Text("Dos minutos para cerrar el día · +10 XP").font(.caption).foregroundStyle(Tema.tenue)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }
}

/// Tarjeta en Hoy con lo que vence en 7 días o está atrasado.
struct TarjetaVencimientos: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var m = Modulos.shared

    private var urgentes: [Plazo] {
        m.d.plazos.filter { ($0.diasQueFaltan ?? 99) <= 7 }
            .sorted { ($0.diasQueFaltan ?? 99) < ($1.diasQueFaltan ?? 99) }
    }

    var body: some View {
        if !urgentes.isEmpty {
            Tarjeta {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Vencimientos cercanos", systemImage: "calendar.badge.exclamationmark")
                        .font(.caption.weight(.bold)).foregroundStyle(Tema.dorado)
                    ForEach(urgentes.prefix(4)) { p in
                        FilaPlazo(plazo: p) { m.cumplir(p, en: context) }
                    }
                }
            }
        }
    }
}

// MARK: - Familia

struct FamiliaView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var m = Modulos.shared
    @Query private var registros: [TimeEntry]
    @State private var anotando = false
    @State private var nuevaPersona = ""
    @State private var nuevaFecha = false

    static let ideas = [
        "Bañar y secar a mi hija", "Leer un cuento", "Jugar en el suelo", "Plaza o parque", "Cocinar juntos",
        "Cena sin celulares", "Paseo con mi esposa", "Ayudar con tareas del colegio", "Dibujar o pintar",
        "Ver una película juntos", "Andar en bici", "Conversar 15 minutos a solas con mi esposa"
    ]

    private var minutosSemana: Int {
        let cal = Calendar.current
        return registros.filter {
            !$0.anulada && $0.categoriaRaw == CategoriaTiempo.familia.rawValue &&
            cal.isDate($0.date, equalTo: Date(), toGranularity: .weekOfYear)
        }.reduce(0) { $0 + $1.minutes }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Tarjeta {
                    VStack(spacing: 12) {
                        AnilloMeta(valor: Double(minutosSemana), meta: Double(max(1, m.d.metaFamiliaSemana)),
                                   color: Color(red: 1.0, green: 0.45, blue: 0.55),
                                   titulo: Formato.duracion(minutosSemana), subtitulo: "esta semana")
                            .frame(height: 150)
                            .girable3D()
                        Stepper("Meta semanal: \(Formato.duracion(m.d.metaFamiliaSemana))",
                                value: $m.d.metaFamiliaSemana, in: 60...2_000, step: 30)
                            .font(.subheadline)
                        Button {
                            anotando = true
                        } label: {
                            Label("Anotar un momento", systemImage: "heart.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                TituloSeccion(texto: "Tu familia")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        if m.d.personas.isEmpty {
                            Text("Agrega a tus hijos y a tu esposa por su nombre.").font(.subheadline).foregroundStyle(Tema.tenue)
                        }
                        FlujoChips(items: m.d.personas, seleccion: [], alQuitar: { p in
                            m.d.personas.removeAll { $0 == p }
                        })
                        HStack {
                            TextField("Nombre", text: $nuevaPersona)
                            Button("Agregar") {
                                let n = nuevaPersona.trimmingCharacters(in: .whitespaces)
                                if !n.isEmpty && !m.d.personas.contains(n) { m.d.personas.append(n) }
                                nuevaPersona = ""
                            }
                        }
                        Text("Mantén presionado un nombre para quitarlo.").font(.caption2).foregroundStyle(Tema.tenue)
                    }
                }

                TituloSeccion(texto: "Fechas especiales")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(m.d.fechas.sorted { $0.diasQueFaltan < $1.diasQueFaltan }) { f in
                            HStack {
                                Image(systemName: "gift.fill").foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.55))
                                VStack(alignment: .leading) {
                                    Text(f.nombre).foregroundStyle(.white)
                                    Text(f.fecha.formatted(.dateTime.day().month(.wide))).font(.caption).foregroundStyle(Tema.tenue)
                                }
                                Spacer()
                                Text(f.diasQueFaltan == 0 ? "¡Hoy!" : "en \(f.diasQueFaltan) días")
                                    .font(.caption.weight(.bold)).foregroundStyle(Tema.dorado)
                            }
                            .contextMenu {
                                Button("Quitar", role: .destructive) {
                                    m.d.fechas.removeAll { $0.id == f.id }
                                    m.programarFechas()
                                }
                            }
                        }
                        Button {
                            nuevaFecha = true
                        } label: {
                            Label("Agregar cumpleaños o aniversario", systemImage: "plus")
                        }
                        Text("Te aviso una semana antes y el mismo día.").font(.caption2).foregroundStyle(Tema.tenue)
                    }
                }

                TituloSeccion(texto: "Momentos recientes")
                Tarjeta {
                    if m.d.momentos.isEmpty {
                        Text("Aún no anotas momentos. Cada uno suma tiempo de Familia.").font(.subheadline).foregroundStyle(Tema.tenue)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(m.d.momentos.prefix(15)) { mo in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mo.actividad).foregroundStyle(.white)
                                    Text("\(mo.con.isEmpty ? "Familia" : mo.con.joined(separator: ", ")) · \(Formato.duracion(mo.minutos)) · \(mo.fecha.formatted(.dateTime.day().month().hour().minute()))")
                                        .font(.caption).foregroundStyle(Tema.tenue)
                                    if !mo.nota.isEmpty { Text(mo.nota).font(.caption).foregroundStyle(Tema.tenue) }
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(FondoAnimado(color: Color(red: 1.0, green: 0.45, blue: 0.55)))
        .navigationTitle("Familia")
        .sheet(isPresented: $anotando) { NuevoMomentoView() }
        .sheet(isPresented: $nuevaFecha) { NuevaFechaView() }
    }
}

struct NuevoMomentoView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var m = Modulos.shared
    @State private var con: Set<String> = []
    @State private var actividad = ""
    @State private var minutos = 30
    @State private var nota = ""
    @State private var fecha = Date()

    var body: some View {
        NavigationStack {
            Form {
                if !m.d.personas.isEmpty {
                    Section("Con quién") {
                        FlujoChips(items: m.d.personas, seleccion: con, alTocar: { p in
                            if con.contains(p) { con.remove(p) } else { con.insert(p) }
                        }, alQuitar: nil)
                    }
                }
                Section("Qué hicieron") {
                    TextField("Actividad", text: $actividad)
                    FlujoChips(items: FamiliaView.ideas, seleccion: [actividad], alTocar: { actividad = $0 }, alQuitar: nil)
                }
                Section("Cuánto rato") {
                    Stepper(Formato.duracion(minutos), value: $minutos, in: 5...600, step: 5)
                    DatePicker("Cuándo", selection: $fecha, in: ...Date())
                }
                Section("Nota (opcional)") {
                    TextField("Algo que quieras recordar", text: $nota, axis: .vertical)
                }
            }
            .navigationTitle("Momento en familia")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        m.anotarMomento(MomentoFamilia(fecha: fecha, con: Array(con).sorted(), actividad: actividad,
                                                       minutos: minutos, nota: nota), en: context)
                        dismiss()
                    }
                    .disabled(actividad.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct NuevaFechaView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var m = Modulos.shared
    @State private var nombre = ""
    @State private var fecha = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Ej.: Cumpleaños de mi hija", text: $nombre)
                DatePicker("Fecha", selection: $fecha, displayedComponents: .date)
            }
            .navigationTitle("Fecha especial")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        m.d.fechas.append(FechaEspecial(nombre: nombre, fecha: fecha))
                        m.programarFechas()
                        dismiss()
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - Bitácora de jiu jitsu

struct JiuJitsuView: View {
    private enum FiltroClase: Hashable {
        case todas
        case tipo(String)

        var nombre: String {
            switch self {
            case .todas: return "Todos los tipos"
            case .tipo(let tipo): return tipo
            }
        }
    }

    @ObservedObject private var m = Modulos.shared
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var anotando = false
    @State private var busqueda = ""
    @State private var filtro = FiltroClase.todas
    @State private var limiteClase = 20

    private var clasesSemana: Int {
        m.d.clases.filter { Calendar.current.isDate($0.fecha, equalTo: Date(), toGranularity: .weekOfYear) }.count
    }
    private var clasesMes: Int {
        m.d.clases.filter { Calendar.current.isDate($0.fecha, equalTo: Date(), toGranularity: .month) }.count
    }
    private var horasTotales: Double { Double(m.d.clases.reduce(0) { $0 + $1.minutos }) / 60 }
    private var finalizaciones: Int { m.d.clases.reduce(0) { $0 + $1.finalizaciones } }
    private var meFinalizaron: Int { m.d.clases.reduce(0) { $0 + $1.meFinalizaron } }

    private var tiposDisponibles: [FiltroClase] {
        let tipos = Set(m.d.clases.map(\.tipo)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        return [.todas] + tipos.map { .tipo($0) }
    }

    private var clasesFiltradas: [ClaseJJ] {
        let texto = busqueda.trimmingCharacters(in: .whitespacesAndNewlines)
        return m.d.clases.filter { clase in
            (filtro == .todas || filtro == .tipo(clase.tipo))
                && (texto.isEmpty || clase.tipo.localizedStandardContains(texto)
                    || clase.nota.localizedStandardContains(texto)
                    || clase.tecnicas.contains { $0.localizedStandardContains(texto) })
        }
    }

    var body: some View {
        let totalSemana = clasesSemana
        let metaSemana = m.d.metaClasesSemana
        ScrollView {
            LazyVStack(spacing: Tema.separacion) {
                PortadaModulo(imagen: "ModuloTatami") {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Clases esta semana")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Tema.luzOro)
                        Text("\(totalSemana)/\(metaSemana)")
                            .font(.largeTitle.weight(.bold).monospacedDigit())
                            .cifraAnimada("\(totalSemana)/\(metaSemana)")
                        Button {
                            anotando = true
                        } label: {
                            Label("Anotar clase", systemImage: "plus")
                        }
                        .buttonStyle(BotonPrincipalDojo())
                    }
                }

                Tarjeta {
                    VStack(spacing: 11) {
                        Stepper("Meta semanal: \(m.d.metaClasesSemana)", value: $m.d.metaClasesSemana, in: 1...10)
                            .font(.subheadline)
                        BarraProgreso(valor: Double(totalSemana) / Double(max(1, metaSemana)))
                            .accessibilityHidden(true)
                    }
                }

                HStack(spacing: 10) {
                    Dato(valor: "\(clasesMes)", titulo: "Este mes", icono: "calendar")
                    Dato(valor: horasTotales.formatted(.number.precision(.fractionLength(0...1))), titulo: "Horas de tatami", icono: "clock.fill")
                    Dato(valor: "\(finalizaciones)/\(meFinalizaron)", titulo: "Finalicé / me finalizaron", icono: "hand.raised.fill")
                }

                if let t = m.tecnicaDelDia {
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TÉCNICA PARA REPASAR HOY").font(.caption.weight(.bold)).foregroundStyle(Tema.dorado)
                            Text(t).font(.title3.weight(.semibold)).foregroundStyle(.white)
                            Text("Visualízala 2 minutos o pídela en el próximo open mat.").font(.caption).foregroundStyle(Tema.tenue)
                        }
                    }
                }

                let tecnicas = Array(m.tecnicasFrecuentes.prefix(8))
                if let maxima = tecnicas.map(\.veces).max() {
                    TituloSeccion(texto: "Técnicas más practicadas")
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(tecnicas) { tecnica in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(tecnica.nombre).font(.subheadline.weight(.medium))
                                        Spacer()
                                        Text("\(tecnica.veces)×").font(.caption.monospacedDigit())
                                            .foregroundStyle(Tema.tenue)
                                    }
                                    BarraProgreso(valor: Double(tecnica.veces) / Double(max(1, maxima)),
                                                  color: Color(red: 0.42, green: 0.66, blue: 0.87))
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                    }
                }

                TituloSeccion(texto: "Bitácora")
                bitacora
            }
            .padding(16)
        }
        .background(Tema.fondo.ignoresSafeArea())
        .navigationTitle("Jiu Jitsu")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $anotando) { NuevaClaseView() }
        .onChange(of: busqueda) { _, _ in limiteClase = 20 }
        .onChange(of: filtro) { _, _ in limiteClase = 20 }
        .onChange(of: tiposDisponibles) { _, tipos in
            if !tipos.contains(filtro) { filtro = .todas }
        }
    }

    private var bitacora: some View {
        let filtradas = clasesFiltradas
        return VStack(alignment: .leading, spacing: 10) {
            if !m.d.clases.isEmpty {
                CampoBusquedaDojo(titulo: "Buscar técnica o nota", texto: $busqueda)
                MenuFiltroDojo(titulo: "Tipo de clase", seleccion: $filtro, valores: tiposDisponibles) { $0.nombre }
            }
            Tarjeta {
                if m.d.clases.isEmpty {
                    Text("Anota cada clase: técnicas, rounds y cómo te sentiste. Suma tiempo de Deporte.")
                        .font(.subheadline).foregroundStyle(Tema.tenue)
                } else if filtradas.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sin clases con estos filtros").font(.subheadline.weight(.semibold))
                        Button("Limpiar filtros") {
                            filtro = .todas
                            busqueda = ""
                        }
                        .buttonStyle(PresionDojo())
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                    }
                } else {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(filtradas.prefix(limiteClase)) { clase in
                            if clase.id != filtradas.first?.id { Divider().overlay(Tema.borde) }
                            filaClase(clase)
                        }
                        if filtradas.count > limiteClase {
                            Button {
                                limiteClase += 20
                            } label: {
                                Label("Ver más clases", systemImage: "arrow.down")
                                    .frame(minHeight: 44)
                            }
                            .buttonStyle(PresionDojo())
                            .font(.footnote.weight(.semibold))
                        }
                    }
                }
            }
            .animation(reducirMovimiento ? nil : .smooth(duration: 0.24), value: filtro)
        }
    }

    private func filaClase(_ clase: ClaseJJ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(clase.tipo).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(String(repeating: "★", count: max(0, min(5, clase.sensacion))))
                    .font(.caption).foregroundStyle(Tema.dorado)
                    .accessibilityLabel("\(clase.sensacion) de 5")
                Spacer()
                Text(clase.fecha.formatted(.dateTime.day().month())).font(.caption).foregroundStyle(Tema.tenue)
            }
            Text("\(Formato.duracion(clase.minutos)) · \(clase.rounds) rounds · finalicé \(clase.finalizaciones), me finalizaron \(clase.meFinalizaron)")
                .font(.caption).foregroundStyle(Tema.tenue)
            if !clase.tecnicas.isEmpty {
                Text(clase.tecnicas.joined(separator: " · ")).font(.caption).foregroundStyle(.white.opacity(0.8))
            }
            if !clase.nota.isEmpty {
                Text(clase.nota).font(.caption).foregroundStyle(Tema.tenue)
            }
        }
    }
}

struct NuevaClaseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var m = Modulos.shared
    @State private var fecha = Date()
    @State private var tipo = "Clase"
    @State private var minutos = 90
    @State private var tecnicas: [String] = []
    @State private var nuevaTecnica = ""
    @State private var rounds = 4
    @State private var finalizaciones = 0
    @State private var meFinalizaron = 0
    @State private var sensacion = 4
    @State private var nota = ""

    static let tipos = ["Clase", "Sparring", "Open mat", "Privada", "Competencia", "Drills"]
    static let comunes = ["Guardia cerrada", "Pasaje de guardia", "Raspado de tijera", "Armlock", "Triángulo",
                          "Kimura", "Mata león", "Escape de montada", "Escape de 100 kilos", "Toma de espalda", "Derribo de doble pierna"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tipo", selection: $tipo) {
                        ForEach(NuevaClaseView.tipos, id: \.self) { Text($0) }
                    }
                    DatePicker("Cuándo", selection: $fecha, in: ...Date())
                    Stepper("Duración: \(Formato.duracion(minutos))", value: $minutos, in: 15...300, step: 15)
                }
                Section("Técnicas que viste") {
                    HStack {
                        TextField("Agregar técnica", text: $nuevaTecnica).onSubmit(agregar)
                        Button(action: agregar) { Image(systemName: "plus.circle.fill") }
                    }
                    let sugeridas = Array(Set(m.tecnicasFrecuentes.map(\.nombre) + NuevaClaseView.comunes)).sorted()
                    FlujoChips(items: sugeridas, seleccion: Set(tecnicas), alTocar: { t in
                        if let i = tecnicas.firstIndex(of: t) { tecnicas.remove(at: i) } else { tecnicas.append(t) }
                    }, alQuitar: nil)
                }
                Section("Sparring") {
                    Stepper("Rounds: \(rounds)", value: $rounds, in: 0...30)
                    Stepper("Finalicé: \(finalizaciones)", value: $finalizaciones, in: 0...50)
                    Stepper("Me finalizaron: \(meFinalizaron)", value: $meFinalizaron, in: 0...50)
                }
                Section("Cómo te sentiste") {
                    HStack {
                        ForEach(1...5, id: \.self) { i in
                            Image(systemName: i <= sensacion ? "star.fill" : "star")
                                .foregroundStyle(Tema.dorado)
                                .font(.title3)
                                .onTapGesture { sensacion = i }
                        }
                    }
                    TextField("Qué aprendiste o qué te costó", text: $nota, axis: .vertical)
                }
            }
            .navigationTitle("Anotar clase")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        agregar()
                        m.anotarClase(ClaseJJ(fecha: fecha, tipo: tipo, minutos: minutos, tecnicas: tecnicas, rounds: rounds,
                                              finalizaciones: finalizaciones, meFinalizaron: meFinalizaron,
                                              sensacion: sensacion, nota: nota), en: context)
                        dismiss()
                    }
                }
            }
        }
    }

    private func agregar() {
        let t = nuevaTecnica.trimmingCharacters(in: .whitespaces)
        if !t.isEmpty && !tecnicas.contains(t) { tecnicas.append(t) }
        nuevaTecnica = ""
    }
}

// MARK: - Reflexión nocturna

struct ReflexionView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var m = Modulos.shared
    @State private var animo = 3
    @State private var bien = ""
    @State private var mejorar = ""
    @State private var gracias = ""
    @State private var prioridad = ""
    @State private var pensando = false
    @State private var cargado = false

    private static let caras = ["😞", "😕", "😐", "🙂", "🔥"]

    var body: some View {
        Form {
            Section("¿Cómo estuvo el día?") {
                HStack {
                    ForEach(1...5, id: \.self) { i in
                        Text(ReflexionView.caras[i - 1])
                            .font(.system(size: i == animo ? 38 : 28))
                            .opacity(i == animo ? 1 : 0.5)
                            .frame(maxWidth: .infinity)
                            .onTapGesture { withAnimation(.spring) { animo = i } }
                    }
                }
            }
            Section("¿Qué hiciste bien hoy?") { TextField("Aunque sea algo chico", text: $bien, axis: .vertical) }
            Section("¿Qué vas a hacer mejor mañana?") { TextField("Una sola cosa", text: $mejorar, axis: .vertical) }
            Section("¿Qué agradeces?") { TextField("A quién o qué", text: $gracias, axis: .vertical) }
            Section("La prioridad de mañana") { TextField("Lo primero que harás", text: $prioridad) }
            Section {
                Button(m.reflexionDeHoy == nil ? "Guardar (+10 XP)" : "Actualizar") { guardar() }
                    .disabled(bien.isEmpty && mejorar.isEmpty && gracias.isEmpty)
                Stepper("Aviso a las \(m.d.horaReflexion):00", value: $m.d.horaReflexion, in: 18...23)
                    .onChange(of: m.d.horaReflexion) { _, _ in m.programarReflexion() }
            }
            if let hoy = m.reflexionDeHoy {
                Section("El Sensei") {
                    if pensando {
                        ProgressView("Leyendo tu día…")
                    } else if !hoy.comentario.isEmpty {
                        Text(hoy.comentario)
                    } else {
                        Button("Pedir un comentario a la IA") { comentar(hoy) }
                        Text("Usa Apple Intelligence en tu iPhone; nada sale del teléfono.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section("Ánimo · últimos 14 días") { GraficoAnimo(reflexiones: m.d.reflexiones) }
            Section("Anteriores") {
                ForEach(m.d.reflexiones.filter { !Calendar.current.isDateInToday($0.fecha) }.prefix(20)) { r in
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(ReflexionView.caras[max(0, min(4, r.animo - 1))]) \(r.fecha.formatted(.dateTime.weekday(.wide).day().month()))")
                            .font(.subheadline.weight(.semibold))
                        if !r.bien.isEmpty { Text("Bien: \(r.bien)").font(.caption) }
                        if !r.mejorar.isEmpty { Text("Mejorar: \(r.mejorar)").font(.caption) }
                        if !r.gracias.isEmpty { Text("Gracias: \(r.gracias)").font(.caption) }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado(color: Color(red: 0.68, green: 0.52, blue: 0.98)))
        .navigationTitle("Reflexión")
        .onAppear {
            guard !cargado else { return }
            cargado = true
            if let r = m.reflexionDeHoy {
                animo = r.animo; bien = r.bien; mejorar = r.mejorar; gracias = r.gracias; prioridad = r.prioridad
            }
        }
    }

    private func guardar() {
        let previo = m.reflexionDeHoy
        m.guardarReflexion(Reflexion(id: previo?.id ?? UUID(), fecha: Date(), animo: animo, bien: bien, mejorar: mejorar,
                                     gracias: gracias, prioridad: prioridad, comentario: previo?.comentario ?? ""), en: context)
    }

    private func comentar(_ r: Reflexion) {
        pensando = true
        Task { @MainActor in
            let texto = await SenseiIA.escribir(
                instrucciones: "Eres el Sensei de Dojo, profesor de jiu jitsu y mentor. Hablas en español de Chile, de tú, cálido y directo. Responde en 3 o 4 frases: reconoce lo bueno, da un consejo concreto para mañana y recuerda que su familia (sus hijos y su esposa) es su porqué.",
                pedido: "Ánimo \(r.animo)/5. Hice bien: \(r.bien). Mejorar: \(r.mejorar). Agradezco: \(r.gracias). Prioridad de mañana: \(r.prioridad).")
            pensando = false
            let final = texto.isEmpty ? "La IA del iPhone no está disponible ahora. Lo que escribiste ya es el trabajo: mañana parte por «\(r.prioridad.isEmpty ? r.mejorar : r.prioridad)»." : texto
            if let i = m.d.reflexiones.firstIndex(where: { $0.id == r.id }) { m.d.reflexiones[i].comentario = final }
        }
    }
}

struct GraficoAnimo: View {
    let reflexiones: [Reflexion]

    var body: some View {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        HStack(alignment: .bottom, spacing: 4) {
            ForEach((0..<14).reversed(), id: \.self) { i in
                let dia = cal.date(byAdding: .day, value: -i, to: hoy) ?? hoy
                let a = reflexiones.first { cal.isDate($0.fecha, inSameDayAs: dia) }?.animo ?? 0
                RoundedRectangle(cornerRadius: 3)
                    .fill(a == 0 ? Color.white.opacity(0.1) : Color(red: 0.68, green: 0.52, blue: 0.98).opacity(0.4 + Double(a) * 0.12))
                    .frame(height: a == 0 ? 6 : CGFloat(a) * 14)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 74, alignment: .bottom)
    }
}

// MARK: - Vencimientos (calendario tributario, auto y hogar)

private enum GrupoPlazo: String, CaseIterable {
    case atrasados = "Atrasados"
    case cercanos = "Próximos 7 días"
    case despues = "Más adelante"
    case sinFecha = "Sin fecha pendiente"

    init(dias: Int?) {
        guard let dias else { self = .sinFecha; return }
        if dias < 0 { self = .atrasados }
        else if dias <= 7 { self = .cercanos }
        else { self = .despues }
    }

    var color: Color {
        switch self {
        case .atrasados: return Color(red: 1, green: 0.57, blue: 0.52)
        case .cercanos: return Tema.luzOro
        case .despues, .sinFecha: return Tema.tenue
        }
    }
}

struct FilaPlazo: View {
    let plazo: Plazo
    let alCumplir: () -> Void

    var body: some View {
        let dias = plazo.diasQueFaltan
        HStack(spacing: 9) {
            Image(systemName: plazo.categoria.icono)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(plazo.categoria.color)
                .frame(width: 33, height: 33)
                .background(plazo.categoria.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                .accessibilityLabel(plazo.categoria.nombre)

            VStack(alignment: .leading, spacing: 4) {
                Text(plazo.nombre)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if let fecha = plazo.proximo, let dias {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            detalle(fecha)
                            estado(dias)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading, spacing: 3) {
                            detalle(fecha)
                            estado(dias)
                        }
                    }
                } else {
                    Text("Sin fecha pendiente · toca para revisar")
                        .font(.caption).foregroundStyle(Tema.tenue)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)

            if dias != nil {
                Button(action: alCumplir) {
                    Image(systemName: "checkmark.circle")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Tema.jade)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PresionDojo())
                .accessibilityLabel("Marcar \(plazo.nombre) como listo")
            }
        }
    }

    private func detalle(_ fecha: Date) -> some View {
        Text(fecha.formatted(.dateTime.day().month())
             + (plazo.monto > 0 ? " · $\(Formato.numero(plazo.monto))" : ""))
            .font(.caption).foregroundStyle(Tema.tenue)
    }

    private func estado(_ dias: Int) -> some View {
        let grupo = GrupoPlazo(dias: dias)
        return Text(dias < 0 ? "Atrasado \(-dias) d" : (dias == 0 ? "Vence hoy" : "En \(dias) d"))
            .font(.caption2.weight(.semibold).monospacedDigit())
            .cifraAnimada(dias)
            .foregroundStyle(grupo.color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(grupo.color.opacity(0.10), in: Capsule())
    }
}

struct PlazosView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @ObservedObject private var m = Modulos.shared
    @State private var filtro: CategoriaPlazo?
    @State private var plantillas = false
    @State private var recuperando = false
    @State private var porQuitar: Plazo?
    @State private var editando: Plazo?

    private var lista: [Plazo] {
        m.d.plazos.filter { filtro == nil || $0.categoria == filtro }
            .sorted { ($0.diasQueFaltan ?? 9_999) < ($1.diasQueFaltan ?? 9_999) }
    }

    var body: some View {
        let grupos = Dictionary(grouping: lista) { GrupoPlazo(dias: $0.diasQueFaltan) }
        let ordenVisible = GrupoPlazo.allCases.map { (grupos[$0] ?? []).map(\.id) }
        List {
            PortadaModulo(imagen: "ModuloPlazos") {
                HStack(alignment: .top, spacing: 12) {
                    cifra(grupos[.atrasados]?.count ?? 0, grupo: .atrasados)
                    cifra(grupos[.cercanos]?.count ?? 0, grupo: .cercanos)
                }
            }
            .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 3, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            Section {
                Picker("Filtro", selection: $filtro) {
                    Text("Todos").tag(CategoriaPlazo?.none)
                    ForEach(CategoriaPlazo.allCases) { c in Text(c.nombre).tag(CategoriaPlazo?.some(c)) }
                }
                .pickerStyle(.segmented)
            }
            if lista.isEmpty {
                Section {
                    Text(m.d.plazos.isEmpty
                         ? "Agrega vencimientos de Chile, crea los tuyos o recupera los que quitaste."
                         : "No hay vencimientos en esta categoría.")
                        .font(.subheadline)
                    Button { plantillas = true } label: {
                        Label("Agregar desde plantillas", systemImage: "calendar.badge.plus")
                    }
                    Button { recuperando = true } label: {
                        Label("Recuperar vencimientos", systemImage: "arrow.uturn.backward")
                    }
                }
            }
            ForEach(GrupoPlazo.allCases, id: \.self) { grupo in
                if let plazos = grupos[grupo] {
                    Section {
                        ForEach(plazos) { plazo in
                            fila(plazo)
                        }
                    } header: {
                        Text(grupo.rawValue).foregroundStyle(grupo.color)
                    }
                    .listRowBackground(Tema.grafito)
                }
            }
            Section {
                Text("✓ marca listo el vencimiento más antiguo pendiente: +15 XP a tiempo, +3 atrasado. Las fechas son de referencia: si cae en día inhábil, rige el día hábil siguiente.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .animation(reducirMovimiento ? nil : .smooth(duration: 0.23), value: ordenVisible)
        .listSectionSpacing(13)
        .scrollContentBackground(.hidden)
        .background(Tema.fondo.ignoresSafeArea())
        .navigationTitle("Vencimientos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Plantillas de Chile") { plantillas = true }
                    Button("Recuperar vencimientos") { recuperando = true }
                    Button("Uno a mi medida") {
                        editando = Plazo(nombre: "", categoria: .otro, dia: 1, meses: [], avisoDias: 3, monto: 0, nota: "")
                    }
                } label: { Image(systemName: "plus") }
            }
        }
        .confirmationDialog("¿Quitar vencimiento?", isPresented: Binding(
            get: { porQuitar != nil }, set: { if !$0 { porQuitar = nil } }
        ), titleVisibility: .visible, presenting: porQuitar) { plazo in
            Button("Quitar y conservar copia", role: .destructive) { m.quitarPlazo(id: plazo.id) }
        } message: { plazo in
            Text("«\(plazo.nombre)» dejará de avisarte. Podrás recuperarlo con su historial.")
        }
        .sheet(isPresented: $recuperando) { RecuperarPlazosView() }
        .sheet(isPresented: $plantillas) { PlantillasPlazoView() }
        .sheet(item: $editando) { p in EditarPlazoView(plazo: p) }
    }

    private func cifra(_ cantidad: Int, grupo: GrupoPlazo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(cantidad)")
                .font(.title.weight(.bold).monospacedDigit())
                .foregroundStyle(cantidad > 0 ? grupo.color : .white)
                .cifraAnimada(cantidad)
            Text(grupo.rawValue).font(.caption.weight(.medium)).foregroundStyle(Tema.tenue)
        }
        .padding(9)
        .background(Tema.fondo.opacity(0.78), in: RoundedRectangle(cornerRadius: 11))
        .accessibilityElement(children: .combine)
    }

    private func fila(_ plazo: Plazo) -> some View {
        FilaPlazo(plazo: plazo) { m.cumplir(plazo, en: context) }
            .contentShape(Rectangle())
            .onTapGesture { editando = plazo }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button("Quitar", role: .destructive) { porQuitar = plazo }
            }
            .contextMenu {
                Button("Editar") { editando = plazo }
                Button("Quitar", role: .destructive) { porQuitar = plazo }
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 9))
    }

}

struct RecuperarPlazosView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var m = Modulos.shared
    @State private var copias: [Plazo] = []
    @State private var cargando = true
    @State private var seleccion: Set<UUID> = []

    var body: some View {
        let activos = Set(m.d.plazos.map(\.id))
        let quitados = m.d.plazosQuitados.filter { !activos.contains($0.id) }
        let conocidos = activos.union(quitados.map(\.id))
        let respaldo = copias.filter { !conocidos.contains($0.id) }
        let disponibles = quitados + respaldo
        let elegidos = disponibles.filter { seleccion.contains($0.id) }
        NavigationStack {
            List {
                if !disponibles.isEmpty {
                    Button("Seleccionar todos") { seleccion = Set(disponibles.map(\.id)) }
                }
                if !quitados.isEmpty {
                    Section("Quitados") {
                        ForEach(quitados) { fila($0) }
                    }
                }
                if !respaldo.isEmpty {
                    Section {
                        ForEach(respaldo) { fila($0) }
                    } header: {
                        Text("Encontrados en respaldos")
                    } footer: {
                        Text("Conservan los datos y periodos cumplidos de la copia.")
                    }
                }
                if cargando {
                    ProgressView("Buscando en tus respaldos")
                } else if disponibles.isEmpty {
                    Text("No hay vencimientos quitados ni se encontraron en las copias disponibles. Puedes volver a agregarlos desde Plantillas de Chile.")
                        .foregroundStyle(Tema.tenue)
                }
            }
            .navigationTitle("Recuperar vencimientos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(elegidos.isEmpty ? "Recuperar" : "Recuperar (\(elegidos.count))") {
                        m.recuperarPlazos(elegidos)
                        dismiss()
                    }
                    .disabled(elegidos.isEmpty)
                }
            }
        }
        .task {
            let consulta = Task.detached(priority: .utility) { Respaldo.plazosEnCopias() }
            copias = await consulta.value
            cargando = false
        }
    }

    private func fila(_ plazo: Plazo) -> some View {
        Button {
            if seleccion.contains(plazo.id) { seleccion.remove(plazo.id) }
            else { seleccion.insert(plazo.id) }
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(plazo.nombre).foregroundStyle(.primary)
                    Text("Día \(plazo.dia) · \(plazo.textoMeses)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: seleccion.contains(plazo.id) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(Tema.dorado)
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(seleccion.contains(plazo.id) ? .isSelected : [])
    }
}

struct PlantillasPlazoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var m = Modulos.shared
    @State private var elegidas: Set<String> = []
    @State private var conRevision = false
    @State private var digito = 0

    var body: some View {
        let activas = Set(m.d.plazos.map(\.nombre))
        let disponibles = PlantillasPlazo.todas.filter { !activas.contains($0.nombre) }
        NavigationStack {
            List {
                if !disponibles.isEmpty {
                    Section {
                        Button("Seleccionar todas las disponibles") {
                            elegidas = Set(disponibles.map(\.nombre))
                        }
                    } footer: {
                        Text("Selecciona las que te apliquen. Puedes ajustar las fechas después.")
                    }
                }
                ForEach(CategoriaPlazo.allCases.filter { c in PlantillasPlazo.todas.contains { $0.categoria == c } }) { c in
                    Section(c.nombre) {
                        ForEach(PlantillasPlazo.todas.filter { $0.categoria == c }, id: \.nombre) { p in
                            let ya = activas.contains(p.nombre)
                            Button {
                                if elegidas.contains(p.nombre) { elegidas.remove(p.nombre) } else { elegidas.insert(p.nombre) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.nombre).foregroundStyle(.primary)
                                        Text("Día \(p.dia) · \(p.textoMeses)").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: ya ? "checkmark.circle" : (elegidas.contains(p.nombre) ? "checkmark.circle.fill" : "circle"))
                                        .foregroundStyle(ya ? Color.secondary : Tema.dorado)
                                }
                            }
                            .disabled(ya)
                        }
                        if c == .auto {
                            Toggle("Revisión técnica", isOn: $conRevision)
                            if conRevision {
                                Picker("Último dígito de la patente", selection: $digito) {
                                    ForEach(0...9, id: \.self) { Text("\($0)") }
                                }
                                Text("Vence en \(Calendar.current.monthSymbols[PlantillasPlazo.mesRevisionTecnica(digito: digito) - 1]). Confírmalo en tu certificado: los autos nuevos siguen otra regla.")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Plantillas de Chile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    let cantidad = disponibles.filter { elegidas.contains($0.nombre) }.count + (conRevision ? 1 : 0)
                    Button(cantidad > 0 ? "Agregar (\(cantidad))" : "Agregar") {
                        var nuevos = disponibles.filter { elegidas.contains($0.nombre) }.map { p -> Plazo in
                            if let quitado = m.d.plazosQuitados.first(where: { $0.nombre == p.nombre && $0.categoria == p.categoria }) {
                                return quitado
                            }
                            var nuevo = p
                            nuevo.id = UUID()
                            nuevo.creado = Date()
                            return nuevo
                        }
                        if conRevision {
                            let mes = PlantillasPlazo.mesRevisionTecnica(digito: digito)
                            let revision = m.d.plazosQuitados.first {
                                $0.nombre == "Revisión técnica" && $0.categoria == .auto && $0.meses == [mes]
                            } ?? Plazo(nombre: "Revisión técnica", categoria: .auto, dia: 28,
                                       meses: [mes], avisoDias: 14, monto: 0,
                                       nota: "Según el último dígito de la patente (\(digito)).")
                            nuevos.append(revision)
                        }
                        m.recuperarPlazos(nuevos)
                        dismiss()
                    }
                    .disabled(cantidad == 0)
                }
            }
        }
    }
}

struct EditarPlazoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var m = Modulos.shared
    @State var plazo: Plazo

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre", text: $plazo.nombre)
                    Picker("Tipo", selection: $plazo.categoria) {
                        ForEach(CategoriaPlazo.allCases) { Text($0.nombre).tag($0) }
                    }
                    Stepper("Vence el día \(plazo.dia)", value: $plazo.dia, in: 1...31)
                    Stepper("Avisar \(plazo.avisoDias) días antes", value: $plazo.avisoDias, in: 0...30)
                    TextField("Monto aproximado (opcional)", value: $plazo.monto, format: .number)
                        .keyboardType(.numberPad)
                }
                Section("Meses en que vence") {
                    Toggle("Todos los meses", isOn: Binding(
                        get: { plazo.meses.isEmpty },
                        set: { plazo.meses = $0 ? [] : [Calendar.current.component(.month, from: Date())] }))
                    if !plazo.meses.isEmpty {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                            ForEach(1...12, id: \.self) { mes in
                                let activo = plazo.meses.contains(mes)
                                Text(Calendar.current.shortMonthSymbols[mes - 1])
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(activo ? Tema.dorado.opacity(0.85) : Color.white.opacity(0.08),
                                                in: RoundedRectangle(cornerRadius: 8))
                                    .foregroundStyle(activo ? Color.black : Color.white)
                                    .onTapGesture {
                                        if activo { if plazo.meses.count > 1 { plazo.meses.removeAll { $0 == mes } } }
                                        else { plazo.meses.append(mes) }
                                    }
                            }
                        }
                    }
                }
                Section("Nota") { TextField("Detalle", text: $plazo.nota, axis: .vertical) }
                if !plazo.cumplidos.isEmpty {
                    Section("Cumplidos") {
                        Text(plazo.cumplidos.sorted().reversed().joined(separator: ", ")).font(.caption)
                    }
                }
            }
            .navigationTitle(plazo.nombre.isEmpty ? "Nuevo vencimiento" : plazo.nombre)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        if let i = m.d.plazos.firstIndex(where: { $0.id == plazo.id }) {
                            m.d.plazos[i] = plazo
                        } else {
                            m.d.plazos.append(plazo)
                        }
                        m.programarPlazos()
                        dismiss()
                    }
                    .disabled(plazo.nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - Logros y retos

struct Logro: Identifiable {
    let id: String
    let icono: String
    let detalle: String
    let valor: Int
    let meta: Int
    var logrado: Bool { valor >= meta }
}

struct LogrosView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var m = Modulos.shared
    @Query private var tareas: [TaskItem]
    @Query private var vicios: [Vice]
    @Query private var eventos: [XPEvent]
    @AppStorage("inicio") private var inicio: Double = 0
    @Environment(\.dynamicTypeSize) private var tipoLetra
    @State private var elegirReto = false
    @State private var medallaElegida: Logro?

    private var logros: [Logro] {
        let p = Game.progreso(events: eventos, inicio: Date(timeIntervalSince1970: inicio))
        let hechas = tareas.filter { $0.isDone && !$0.anulada }.count
        let minutosJJ = m.d.clases.reduce(0) { $0 + $1.minutos }
        let finalizaciones = m.d.clases.reduce(0) { $0 + $1.finalizaciones }
        let minutosFamilia = m.d.momentos.reduce(0) { $0 + $1.minutos }
        let limpio = vicios.filter { !$0.archivado }.map(\.diasLimpio).max() ?? 0
        let cumplidos = m.d.plazos.reduce(0) { $0 + $1.cumplidos.count }
        return [
            Logro(id: "Primer paso", icono: "shoeprints.fill", detalle: "Completa tu primera tarea", valor: hechas, meta: 1),
            Logro(id: "Constante", icono: "flame", detalle: "Racha de 7 días", valor: p.racha, meta: 7),
            Logro(id: "Imparable", icono: "flame.fill", detalle: "Racha de 30 días", valor: p.racha, meta: 30),
            Logro(id: "Mil", icono: "bolt.fill", detalle: "1.000 XP", valor: p.xpTotal, meta: 1_000),
            Logro(id: "Cinco mil", icono: "bolt.circle.fill", detalle: "5.000 XP", valor: p.xpTotal, meta: 5_000),
            Logro(id: "Planificador", icono: "checklist", detalle: "100 tareas completadas", valor: hechas, meta: 100),
            Logro(id: "Tatami", icono: "figure.martial.arts", detalle: "10 clases de jiu jitsu", valor: m.d.clases.count, meta: 10),
            Logro(id: "Cien horas", icono: "clock.badge.checkmark.fill", detalle: "100 horas de tatami", valor: minutosJJ / 60, meta: 100),
            Logro(id: "Finalizador", icono: "hand.raised.fill", detalle: "25 finalizaciones", valor: finalizaciones, meta: 25),
            Logro(id: "Papá presente", icono: "figure.2.and.child.holdinghands", detalle: "20 momentos en familia", valor: m.d.momentos.count, meta: 20),
            Logro(id: "Tiempo de calidad", icono: "heart.fill", detalle: "50 horas en familia", valor: minutosFamilia / 60, meta: 50),
            Logro(id: "Mente clara", icono: "moon.stars", detalle: "7 reflexiones", valor: m.d.reflexiones.count, meta: 7),
            Logro(id: "Diario de guerrero", icono: "moon.stars.fill", detalle: "30 reflexiones", valor: m.d.reflexiones.count, meta: 30),
            Logro(id: "Libre", icono: "shield.lefthalf.filled", detalle: "30 días limpio", valor: limpio, meta: 30),
            Logro(id: "Libre de verdad", icono: "shield.fill", detalle: "100 días limpio", valor: limpio, meta: 100),
            Logro(id: "Al día", icono: "building.columns.fill", detalle: "12 vencimientos cumplidos", valor: cumplidos, meta: 12),
            Logro(id: "Retador", icono: "trophy.fill", detalle: "Completa 3 retos", valor: m.d.retos.filter(\.completado).count, meta: 3)
        ]
    }

    var body: some View {
        let lista = logros
        let ganados = lista.filter(\.logrado)
        let destacado = ganados.last ?? lista.first
        ScrollView {
            LazyVStack(spacing: Tema.separacion) {
                vitrina(destacado, ganados: ganados.count, total: lista.count)

                TituloSeccion(texto: "Medallas")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8),
                                         count: tipoLetra.isAccessibilitySize ? 2 : 3), spacing: 8) {
                    ForEach(lista) { logro in
                        Button {
                            medallaElegida = logro
                        } label: {
                            MedallaLogro(logro: logro)
                                .contentShape(RoundedRectangle(cornerRadius: Tema.radio))
                        }
                        .buttonStyle(PresionDojo())
                    }
                }

                TituloSeccion(texto: "Retos activos")
                let activos = m.d.retos.filter { !$0.completado && !$0.vencido }
                if activos.isEmpty {
                    Tarjeta {
                        Text("Un reto tiene meta, plazo y premio de \(TipoReto.reflexion21.premio) XP. Elige uno.")
                            .font(.subheadline).foregroundStyle(Tema.tenue)
                    }
                }
                ForEach(activos) { r in
                    let v = m.progreso(r, tareas: tareas, vicios: vicios, eventos: eventos)
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: r.tipo.icono).foregroundStyle(Tema.dorado)
                                Text(r.tipo.nombre).font(.headline)
                                Spacer()
                                Text("\(min(v, r.tipo.meta))/\(r.tipo.meta)").font(.subheadline.monospacedDigit().weight(.bold))
                            }
                            BarraProgreso(valor: Double(v) / Double(r.tipo.meta), color: Tema.dorado)
                            Text("\(r.tipo.detalle) Termina el \(r.fin.formatted(.dateTime.day().month())).")
                                .font(.caption).foregroundStyle(Tema.tenue)
                        }
                    }
                }
                Button {
                    elegirReto = true
                } label: {
                    Label("Empezar un reto", systemImage: "flag.checkered").frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonPrincipalDojo())

                let pasados = m.d.retos.filter { $0.completado || $0.vencido }
                if !pasados.isEmpty {
                    TituloSeccion(texto: "Historial de retos")
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(pasados.reversed()) { r in
                                Label("\(r.tipo.nombre) · \(r.completado ? "cumplido" : "no alcanzado")",
                                      systemImage: r.completado ? "checkmark.seal.fill" : "xmark.seal")
                                    .font(.subheadline)
                                    .foregroundStyle(r.completado ? Color.green : Tema.tenue)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Tema.fondo.ignoresSafeArea())
        .navigationTitle("Logros y retos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    elegirReto = true
                } label: {
                    Image(systemName: "flag.checkered")
                }
                .accessibilityLabel("Empezar un reto")
            }
        }
        .sheet(item: $medallaElegida) { logro in DetalleMedallaDojo(logro: logro) }
        .onAppear { m.revisarRetos(en: context) }
        .confirmationDialog("Elige un reto", isPresented: $elegirReto, titleVisibility: .visible) {
            ForEach(TipoReto.allCases.filter { t in !m.d.retos.contains { $0.tipo == t && !$0.completado && !$0.vencido } }) { t in
                Button("\(t.nombre) (\(t.plazoDias) días)") {
                    m.d.retos.append(RetoActivo(tipo: t, inicio: Date()))
                }
            }
        }
    }

    private func vitrina(_ destacado: Logro?, ganados: Int, total: Int) -> some View {
        let ganado = destacado?.logrado ?? false
        return PortadaModulo(imagen: "ModuloLogros") {
            VStack(spacing: 6) {
                Image("DragonLogroCinematico")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 138, height: 138)
                    .saturation(ganado ? 1 : 0.20)
                    .brightness(ganado ? 0 : -0.18)
                    .shadow(color: Tema.bronce.opacity(ganado ? 0.72 : 0.28), radius: 16)
                    .overlay(alignment: .bottom) {
                        if !ganado {
                            Image(systemName: "lock.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Tema.luzOro)
                                .padding(6)
                                .background(Tema.fondo, in: Circle())
                        }
                    }
                    .accessibilityHidden(true)

                if let destacado {
                    Text(destacado.id).font(.title2.weight(.semibold))
                    Text(destacado.detalle).font(.footnote).foregroundStyle(Tema.tenue)
                    Button("Ver detalle") { medallaElegida = destacado }
                        .buttonStyle(BotonPrincipalDojo())
                }
                Text("\(ganados) de \(total) medallas")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Tema.luzOro)
                BarraProgreso(valor: Double(ganados) / Double(max(1, total)))
                    .frame(maxWidth: 140)
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
    }

}

struct MedallaLogro: View {
    let logro: Logro

    var body: some View {
        VStack(spacing: 6) {
            MedallonDojo(icono: logro.icono, desbloqueado: logro.logrado)
                .frame(width: 69, height: 69)
                .shadow(color: logro.logrado ? Tema.bronce.opacity(0.55) : .clear, radius: 8)
            Text(logro.id).font(.subheadline.weight(.semibold))
                .foregroundStyle(.white).multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.78)
            Text(logro.detalle)
                .font(.caption2).foregroundStyle(Tema.tenue).multilineTextAlignment(.center)
            if !logro.logrado {
                Text("\(min(logro.valor, logro.meta))/\(logro.meta)")
                    .font(.caption2.weight(.medium).monospacedDigit())
                    .foregroundStyle(Tema.dorado)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .modifier(SuperficieDojo(destacada: logro.logrado))
        .accessibilityElement(children: .combine)
        .accessibilityHint(logro.logrado ? "Desbloqueada" : "Bloqueada")
    }
}

private struct DetalleMedallaDojo: View {
    @Environment(\.dismiss) private var dismiss
    let logro: Logro

    var body: some View {
        NavigationStack {
            ScrollView {
                Tarjeta(destacada: logro.logrado) {
                    VStack(spacing: 12) {
                        MedallonDojo(icono: logro.icono, desbloqueado: logro.logrado)
                            .frame(width: 126, height: 126)
                        Text(logro.id).font(.title2.weight(.semibold))
                        Text(logro.detalle).font(.subheadline).foregroundStyle(Tema.tenue)
                        Text(logro.logrado ? "Desbloqueada" : "\(min(logro.valor, logro.meta)) de \(logro.meta)")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(logro.logrado ? Tema.jade : Tema.luzOro)
                        BarraProgreso(valor: Double(logro.valor) / Double(max(1, logro.meta)))
                            .frame(maxWidth: 220)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                }
                .padding(Tema.margen)
            }
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Medalla")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Piezas comunes

struct AnilloMeta: View {
    let valor: Double
    let meta: Double
    let color: Color
    let titulo: String
    let subtitulo: String

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.15), lineWidth: 14)
            Circle()
                .trim(from: 0, to: min(1, valor / meta))
                .stroke(AngularGradient(colors: [color.opacity(0.6), color], center: .center),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.6), radius: 8)
                .animation(.spring(duration: 0.8), value: valor)
            VStack(spacing: 2) {
                Text(titulo).font(.title2.weight(.bold).monospacedDigit()).foregroundStyle(.white)
                Text(subtitulo).font(.caption).foregroundStyle(Tema.tenue)
            }
        }
        .padding(6)
    }
}

/// Chips que se acomodan en varias líneas.
struct FlujoChips: View {
    let items: [String]
    let seleccion: Set<String>
    var alTocar: ((String) -> Void)?
    var alQuitar: ((String) -> Void)?

    var body: some View {
        DisposicionFlujo(espacio: 8) {
            ForEach(items, id: \.self) { item in
                let activo = seleccion.contains(item)
                Text(item)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(activo ? Tema.dorado : Color.white.opacity(0.1), in: Capsule())
                    .foregroundStyle(activo ? Color.black : Color.white)
                    .onTapGesture { alTocar?(item) }
                    .onLongPressGesture { alQuitar?(item) }
            }
        }
    }
}

struct DisposicionFlujo: Layout {
    var espacio: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ancho = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, alto: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x + t.width > ancho && x > 0 { x = 0; y += alto + espacio; alto = 0 }
            x += t.width + espacio
            alto = max(alto, t.height)
        }
        return CGSize(width: ancho, height: y + alto)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, alto: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x + t.width > bounds.maxX && x > bounds.minX { x = bounds.minX; y += alto + espacio; alto = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(t))
            x += t.width + espacio
            alto = max(alto, t.height)
        }
    }
}
