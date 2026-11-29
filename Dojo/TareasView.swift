import SwiftUI
import SwiftData

struct TareasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tareas: [TaskItem]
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
                    Text("Con foto: planificada el día anterior 100%, creada el mismo día 50%. Sin foto: 25%. Nada se borra: desliza para anular.")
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
    @State private var recordar = true

    private var tituloLimpio: String {
        titulo.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tarea") {
                    TextField("¿Qué tienes que hacer?", text: $titulo)
                    Picker("Área", selection: $area) {
                        ForEach(Area.allCases) { a in
                            Label(a.nombre, systemImage: a.icono).tag(a)
                        }
                    }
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

                Section("Cuándo") {
                    Toggle("Con fecha y hora", isOn: $conFecha)
                    if conFecha {
                        DatePicker("Fecha", selection: $fecha)
                        Toggle("Avisarme", isOn: $recordar)
                    }
                }
            }
            .navigationTitle("Nueva tarea")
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
            remind: conFecha && recordar
        )
        context.insert(tarea)
        try? context.save()
        if tarea.remind {
            Notifier.programar(id: tarea.notificationID, titulo: "Tarea pendiente", cuerpo: tarea.title, fecha: fecha)
        }
        dismiss()
    }
}
