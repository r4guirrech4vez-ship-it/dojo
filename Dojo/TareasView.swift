import SwiftUI
import SwiftData

struct TareasView: View {
    private enum Estado: String, CaseIterable {
        case todas = "Todas"
        case pendientes = "Pendientes"
        case completadas = "Completadas"
        case noRealizadas = "No realizadas"
        case anuladas = "Anuladas"
    }

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var estado = Estado.todas
    @State private var busqueda = ""
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tareas: [TaskItem]
    @Query private var rutinas: [Rutina]
    @State private var mostrarNueva = false
    @State private var tareaACompletar: TaskItem?
    @State private var tareaDetalle: TaskItem?
    @State private var tareaAAnular: TaskItem?
    @State private var motivo = ""
    @State private var tareaNoRealizada: TaskItem?
    @State private var tareaAEliminar: TaskItem?

    private var consulta: String { busqueda.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var controlaResultados: Bool { estado != .todas || !consulta.isEmpty }

    private func coincide(_ tarea: TaskItem, con texto: String) -> Bool {
        texto.isEmpty || tarea.title.localizedStandardContains(texto)
            || tarea.area.nombre.localizedStandardContains(texto)
    }

    private var pendientes: [TaskItem] {
        tareas.filter(\.pendiente).sorted { a, b in
            (a.dueDate ?? Date.distantFuture) < (b.dueDate ?? Date.distantFuture)
        }
    }

    private var completadas: [TaskItem] {
        tareas.filter { $0.isDone && !$0.anulada }
            .sorted { ($0.completedAt ?? Date.distantPast) > ($1.completedAt ?? Date.distantPast) }
    }

    private var noRealizadas: [TaskItem] {
        tareas.filter { $0.noRealizada && !$0.anulada }
            .sorted { ($0.fechaNoRealizada ?? .distantPast) > ($1.fechaNoRealizada ?? .distantPast) }
    }

    private func resultados(_ tareas: [TaskItem], estado grupo: Estado) -> [TaskItem] {
        guard estado == .todas || estado == grupo else { return [] }
        let texto = consulta
        let encontrados = tareas.filter { coincide($0, con: texto) }
        if !texto.isEmpty || estado == grupo || grupo == .pendientes { return encontrados }
        return Array(encontrados.prefix(30))
    }

    var body: some View {
        let pendientesVisibles = resultados(pendientes, estado: .pendientes)
        let hechas = resultados(completadas, estado: .completadas)
        let noHechas = resultados(noRealizadas, estado: .noRealizadas)
        let anuladas = resultados(tareas.filter(\.anulada), estado: .anuladas)
        let hayResultados = !pendientesVisibles.isEmpty || !hechas.isEmpty || !noHechas.isEmpty || !anuladas.isEmpty
        return NavigationStack {
            List {
                portada
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                filtros
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 5, trailing: 0))

                if controlaResultados && !hayResultados {
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Sin tareas con estos filtros", systemImage: "magnifyingglass")
                                .font(.subheadline.weight(.semibold))
                            Button("Limpiar filtros") {
                                estado = .todas
                                busqueda = ""
                            }
                            .buttonStyle(PresionDojo())
                            .font(.footnote.weight(.semibold))
                            .frame(minHeight: 44)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }

                if !controlaResultados || !pendientesVisibles.isEmpty {
                    Section {
                        if pendientesVisibles.isEmpty {
                            Text("Nada pendiente.").foregroundStyle(Tema.tenue)
                        }
                        ForEach(pendientesVisibles) { tarea in
                            FilaTarea(tarea: tarea) {
                                tareaACompletar = tarea
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button { tareaACompletar = tarea } label: { Label("Hecha", systemImage: "checkmark") }
                                    .tint(.green)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button { tareaNoRealizada = tarea } label: { Label("No la hice", systemImage: "xmark.circle") }
                                    .tint(.orange)
                                if tarea.rutinaClave.isEmpty {
                                    Button { tareaAEliminar = tarea } label: { Label("Eliminar", systemImage: "trash") }
                                        .tint(.red)
                                }
                            }
                            .contextMenu {
                                Button { tareaACompletar = tarea } label: { Label("Completar", systemImage: "checkmark.circle") }
                                Button { tareaNoRealizada = tarea } label: { Label("No la hice (con motivo)", systemImage: "xmark.circle") }
                                if tarea.rutinaClave.isEmpty {
                                    Button(role: .destructive) { tareaAEliminar = tarea } label: { Label("Eliminar (me equivoqué)", systemImage: "trash") }
                                }
                            }
                        }
                    } header: {
                        Text("Pendientes")
                            .foregroundStyle(Tema.luzOro)
                    } footer: {
                        Text("Con foto o con prueba privada (cronómetro + GPS): planificada el día anterior 100%, creada el mismo día 50%. Sin prueba: 25%. Desliza a la derecha para completar; a la izquierda para «No la hice» (con motivo) o eliminar si la creaste por error. También puedes mantener presionada.")
                    }
                    .listRowBackground(Tema.grafito)

                }

                if !controlaResultados {
                    SeccionHabitos(tareas: tareas, rutinas: rutinas)
                }

                if !hechas.isEmpty {
                    Section("Completadas") {
                        ForEach(hechas) { tarea in
                            FilaTarea(tarea: tarea) {}
                                .contentShape(Rectangle())
                                .onTapGesture { tareaDetalle = tarea }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    botonAnular(tarea)
                                }
                        }
                    }
                    .listRowBackground(Tema.grafito)
                }

                if !noHechas.isEmpty {
                    Section("No realizadas") {
                        ForEach(noHechas) { tarea in
                            FilaTarea(tarea: tarea) {}
                        }
                    }
                    .listRowBackground(Tema.grafito)
                }

                if !anuladas.isEmpty {
                    Section("Anuladas (quedan en la bitácora)") {
                        ForEach(anuladas) { tarea in
                            FilaTarea(tarea: tarea) {}
                                .contentShape(Rectangle())
                                .onTapGesture { tareaDetalle = tarea }
                        }
                    }
                    .listRowBackground(Tema.grafito)
                }
            }
            .animation(reducirMovimiento ? nil : .smooth(duration: 0.24), value: estado)
            .scrollContentBackground(.hidden)
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Tareas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Tema.grafito, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        RutinasView()
                    } label: {
                        Label("Horarios fijos", systemImage: "repeat.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.subheadline)
                    }
                }
            }
            .sheet(isPresented: $mostrarNueva) {
                NuevaTareaView()
            }
            .sheet(item: $tareaACompletar) { tarea in
                CompletarTareaView(tarea: tarea)
            }
            .sheet(item: $tareaDetalle) { tarea in
                DetalleTareaView(tarea: tarea)
            }
            .sheet(item: $tareaNoRealizada) { tarea in
                NoRealizadaView(tarea: tarea)
                    .presentationDetents([.medium, .large])
            }
            .confirmationDialog("¿Eliminar esta tarea?", isPresented: Binding(
                get: { tareaAEliminar != nil }, set: { if !$0 { tareaAEliminar = nil } }), titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let t = tareaAEliminar { Game.eliminar(t, en: context) }
                    tareaAEliminar = nil
                }
            } message: {
                Text("Úsalo solo si la creaste por error. Si no la hiciste, mejor marca \"No la hice\" con el motivo: así Dojo aprende.")
            }
            .alert("Anular tarea", isPresented: Binding(
                get: { tareaAAnular != nil },
                set: { if !$0 { tareaAAnular = nil } }
            )) {
                TextField("Motivo", text: $motivo)
                Button("Anular", role: .destructive) {
                    if let t = tareaAAnular {
                        Game.anular(t, motivo: motivo.trimmingCharacters(in: .whitespacesAndNewlines), en: context)
                    }
                    tareaAAnular = nil
                }
                Button("Cancelar", role: .cancel) { tareaAAnular = nil }
            } message: {
                Text("No se borra: queda tachada en la bitácora y, si ya dio XP, se registra un asiento de corrección que la descuenta.")
            }
        }
    }

    private var filtros: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                buscador.frame(minWidth: 150)
                filtroEstado.fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 8) {
                buscador
                filtroEstado
            }
        }
    }

    private var buscador: some View {
        CampoBusquedaDojo(titulo: "Buscar por tarea o área", texto: $busqueda)
    }

    private var filtroEstado: some View {
        MenuFiltroDojo(titulo: "Estado de la tarea", seleccion: $estado, valores: Estado.allCases) { $0.rawValue }
    }

    private var portada: some View {
        let total = tareas.filter(\.pendiente).count
        return PortadaModulo(imagen: "ModuloTareas") {
            VStack(alignment: .leading, spacing: 7) {
                Text("Misiones pendientes")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Tema.luzOro)
                Text(Formato.numero(total))
                    .font(.largeTitle.weight(.bold).monospacedDigit())
                    .cifraAnimada(total)
                Button {
                    mostrarNueva = true
                } label: {
                    Label("Nueva tarea", systemImage: "plus")
                }
                .buttonStyle(BotonPrincipalDojo())
            }
        }
        .foregroundStyle(.white)
    }

    private func botonAnular(_ tarea: TaskItem) -> some View {
        Button {
            motivo = ""
            tareaAAnular = tarea
        } label: {
            Label("Anular", systemImage: "arrow.uturn.backward")
        }
        .tint(.red)
    }
}

struct NuevaTareaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var titulo = ""
    @State private var area: Area = .disciplina
    @State private var dificultad: Dificultad = .media
    @State private var conFecha = false
    @State private var fecha = Date().addingTimeInterval(3600)
    @State private var aviso: TipoAviso = .insistente
    @State private var areaManual = false
    @State private var areaDetectada = false
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var anteriores: [TaskItem]

    private var tituloLimpio: String {
        titulo.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("¿Qué tienes que hacer?", text: $titulo)
                    Picker("Área", selection: Binding(get: { area }, set: { area = $0; areaManual = true })) {
                        ForEach(Area.allCases) { a in
                            Label(a.nombre, systemImage: a.icono).tag(a)
                        }
                    }
                } header: {
                    Text("Tarea")
                } footer: {
                    if areaDetectada && !areaManual {
                        Text("Área elegida sola según lo que escribiste. Puedes cambiarla.")
                    }
                }

                ListaSugerencias(
                    sugerencias: Sugerencias.para(texto: titulo, area: areaManual ? area : nil, tareas: anteriores),
                    titulo: tituloLimpio.isEmpty ? "Tareas de \(area.nombre)" : "¿Es alguna de estas?"
                ) { s in
                    titulo = s.titulo
                    area = s.area
                    dificultad = s.dificultad
                    areaManual = true
                }

                Section {
                    Picker("Dificultad", selection: $dificultad) {
                        ForEach(Dificultad.allCases) { d in
                            Text(d.nombre).tag(d)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Dificultad")
                } footer: {
                    Text("Hasta \(dificultad.xp) XP. Creada hoy para hoy vale la mitad: planifica el día anterior. Sé honesto: inflar la dificultad es hacerte trampa a ti mismo.")
                }

                Section {
                    Toggle("Con fecha y hora", isOn: $conFecha)
                    if conFecha {
                        DatePicker("Fecha", selection: $fecha)
                        Picker("Aviso", selection: $aviso) {
                            ForEach(TipoAviso.allCases) { t in
                                Text(t.nombre).tag(t)
                            }
                        }
                    }
                } header: {
                    Text("Cuándo")
                } footer: {
                    if conFecha {
                        Text(aviso.detalle)
                    }
                }
            }
            .navigationTitle("Nueva tarea")
            .onChange(of: titulo) { _, nuevo in
                guard !areaManual, let r = Sugerencias.areaProbable(para: nuevo, tareas: anteriores) else { return }
                area = r.0
                if let d = r.1 { dificultad = d }
                areaDetectada = true
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: guardar)
                        .disabled(tituloLimpio.isEmpty)
                }
            }
        }
    }

    private func guardar() {
        let tarea = TaskItem(
            title: tituloLimpio,
            area: area,
            dificultad: dificultad,
            dueDate: conFecha ? fecha : nil,
            remind: conFecha && aviso != .ninguno
        )
        context.insert(tarea)
        try? context.save()
        if tarea.remind {
            Notifier.programar(id: tarea.notificationID, titulo: "Tarea pendiente", cuerpo: tarea.title, fecha: fecha)
        }
        if conFecha && aviso == .alarma {
            let titulo = tarea.title
            let cuando = fecha
            Task { @MainActor in
                if let id = await Alarmas.programar(titulo: titulo, fecha: cuando) {
                    tarea.alarmaID = id
                    try? context.save()
                }
            }
        }
        dismiss()
    }
}

enum TipoAviso: String, CaseIterable, Identifiable {
    case ninguno, insistente, alarma

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .ninguno: return "Ninguno"
        case .insistente: return "Aviso insistente"
        case .alarma: return "Alarma"
        }
    }

    var detalle: String {
        switch self {
        case .ninguno: return "Sin aviso."
        case .insistente: return "Avisa a la hora y se repite a los 10 y 20 minutos hasta que la completes."
        case .alarma: return Alarmas.disponibles
            ? "Suena como alarma a pantalla completa aunque el teléfono esté en silencio. Además recibes el aviso insistente."
            : "Las alarmas necesitan iOS 26. Recibirás el aviso insistente."
        }
    }
}


// MARK: - No realizada, con motivo

struct NoRealizadaView: View {
    let tarea: TaskItem
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var motivo: Game.MotivoNoRealizada = .tiempo
    @State private var detalle = ""
    @State private var reprogramar = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(tarea.title, systemImage: tarea.area.icono).foregroundStyle(tarea.area.color)
                }
                Section("¿Por qué no se hizo?") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                        ForEach(Game.MotivoNoRealizada.allCases) { m in
                            Button { motivo = m } label: {
                                Label(m.rawValue, systemImage: m.icono)
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                    .padding(.horizontal, 6)
                                    .background(motivo == m ? Tema.dorado : Color.white.opacity(0.08),
                                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .foregroundStyle(motivo == m ? Color.black : Color.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                    TextField("Detalle (opcional)", text: $detalle, axis: .vertical)
                }
                Section {
                    Toggle("Reprogramar para mañana", isOn: $reprogramar).tint(Tema.dorado)
                } footer: {
                    Text(motivo.fuerzaMayor
                         ? "Fuerza mayor: no descuenta XP. Queda registrada con su motivo."
                         : "Descuenta \(Game.castigoNoRealizada) XP de disciplina. Ser honesto cuesta poco; mentirte cuesta el cinturón.")
                }
            }
            .navigationTitle("No la hice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Game.noRealizada(tarea, motivo: motivo,
                                         detalle: detalle.trimmingCharacters(in: .whitespacesAndNewlines),
                                         reprogramar: reprogramar, en: context)
                        dismiss()
                    }
                }
            }
        }
    }
}
