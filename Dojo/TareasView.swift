import SwiftUI
import SwiftData

struct TareasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tareas: [TaskItem]
    @State private var mostrarNueva = false

    private var pendientes: [TaskItem] {
        tareas.filter { !$0.isDone }.sorted { a, b in
            (a.dueDate ?? Date.distantFuture) < (b.dueDate ?? Date.distantFuture)
        }
    }

    private var completadas: [TaskItem] {
        Array(tareas.filter { $0.isDone }
            .sorted { ($0.completedAt ?? Date.distantPast) > ($1.completedAt ?? Date.distantPast) }
            .prefix(30))
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Pendientes") {
                    if pendientes.isEmpty {
                        Text("Nada pendiente.").foregroundStyle(Tema.tenue)
                    }
                    ForEach(pendientes) { tarea in
                        FilaTarea(tarea: tarea) {
                            withAnimation { Game.completar(tarea, en: context) }
                        }
                    }
                    .onDelete { indices in
                        borrar(indices, de: pendientes)
                    }
                }
                .listRowBackground(Tema.tarjeta)

                if !completadas.isEmpty {
                    Section("Completadas") {
                        ForEach(completadas) { tarea in
                            FilaTarea(tarea: tarea) {}
                        }
                        .onDelete { indices in
                            borrar(indices, de: completadas)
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
        }
    }

    private func borrar(_ indices: IndexSet, de lista: [TaskItem]) {
        for i in indices {
            let tarea = lista[i]
            Notifier.cancelar(id: tarea.notificationID)
            context.delete(tarea)
        }
        try? context.save()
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
                    Text("Vale \(dificultad.xp) XP. Sé honesto: inflar la dificultad es hacerte trampa a ti mismo.")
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
