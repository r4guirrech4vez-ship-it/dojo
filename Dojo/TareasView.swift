import SwiftUI
import SwiftData

struct TareasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tareas: [TaskItem]
    @Query private var rutinas: [Rutina]
    @State private var mostrarNueva = false
    @State private var tareaACompletar: TaskItem?
    @State private var tareaDetalle: TaskItem?
    @State private var tareaAAnular: TaskItem?
    @State private var motivo = ""

    private var pendientes: [TaskItem] {
        tareas.filter { !$0.isDone && !$0.anulada }.sorted { a, b in
            (a.dueDate ?? Date.distantFuture) < (b.dueDate ?? Date.distantFuture)
        }
    }

    private var completadas: [TaskItem] {
        Array(tareas.filter { $0.isDone && !$0.anulada }
            .sorted { ($0.completedAt ?? Date.distantPast) > ($1.completedAt ?? Date.distantPast) }
            .prefix(30))
    }

    private var anuladas: [TaskItem] {
        Array(tareas.filter { $0.anulada }.prefix(30))
    }

    var body: some View {
        NavigationStack {
            List {
                SeccionHabitos(tareas: tareas, rutinas: rutinas)

                Section {
                    if pendientes.isEmpty {
                        Text("Nada pendiente.").foregroundStyle(Tema.tenue)
                    }
                    ForEach(pendientes) { tarea in
                        FilaTarea(tarea: tarea) {
                            tareaACompletar = tarea
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            botonAnular(tarea)
                        }
                    }
                } header: {
                    Text("Pendientes")
                } footer: {
                    Text("Con foto o con prueba privada (cronómetro + GPS): planificada el día anterior 100%, creada el mismo día 50%. Sin prueba: 25%. Nada se borra: desliza para anular.")
                }
                .listRowBackground(Tema.tarjeta)

                if !completadas.isEmpty {
                    Section("Completadas") {
                        ForEach(completadas) { tarea in
                            FilaTarea(tarea: tarea) {}
                                .contentShape(Rectangle())
                                .onTapGesture { tareaDetalle = tarea }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    botonAnular(tarea)
                                }
                        }
                    }
                    .listRowBackground(Tema.tarjeta)
                }

                if !anuladas.isEmpty {
                    Section("Anuladas (quedan en la bitácora)") {
                        ForEach(anuladas) { tarea in
                            FilaTarea(tarea: tarea) {}
                                .contentShape(Rectangle())
                                .onTapGesture { tareaDetalle = tarea }
                        }
                    }
                    .listRowBackground(Tema.tarjeta)
                }
            }
            .scrollContentBackground(.hidden)
            .background(FondoAnimado())
            .navigationTitle("Tareas")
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
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarNueva = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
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
