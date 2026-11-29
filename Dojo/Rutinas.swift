import SwiftUI
import SwiftData

// MARK: - Modelo: rutina con horario fijo

@Model
final class Rutina {
    var clave: String = UUID().uuidString
    var nombre: String
    var areaRaw: String
    var dificultadRaw: Int
    /// Días de la semana separados por coma (1 = domingo … 7 = sábado, como Calendar).
    var diasRaw: String
    var hora: Int
    var minuto: Int
    var avisoRaw: String = TipoAviso.insistente.rawValue
    var activa: Bool = true
    var createdAt: Date = Date()

    init(nombre: String, area: Area, dificultad: Dificultad, dias: Set<Int>, hora: Int, minuto: Int, aviso: TipoAviso) {
        self.clave = UUID().uuidString
        self.nombre = nombre
        self.areaRaw = area.rawValue
        self.dificultadRaw = dificultad.rawValue
        self.diasRaw = dias.sorted().map(String.init).joined(separator: ",")
        self.hora = hora
        self.minuto = minuto
        self.avisoRaw = aviso.rawValue
        self.activa = true
        self.createdAt = Date()
    }

    var area: Area { Area(rawValue: areaRaw) ?? .disciplina }
    var dificultad: Dificultad { Dificultad(rawValue: dificultadRaw) ?? .media }
    var aviso: TipoAviso { TipoAviso(rawValue: avisoRaw) ?? .insistente }
    var dias: Set<Int> {
        get { Set(diasRaw.split(separator: ",").compactMap { Int($0) }) }
        set { diasRaw = newValue.sorted().map(String.init).joined(separator: ",") }
    }

    var textoDias: String {
        let d = dias
        if d.count == 7 { return "Todos los días" }
        if d == [2, 3, 4, 5, 6] { return "Lunes a viernes" }
        if d == [1, 7] { return "Fines de semana" }
        return Rutina.ordenSemana.filter { d.contains($0) }.map { Rutina.corto($0) }.joined(separator: ", ")
    }

    var textoHora: String { String(format: "%02d:%02d", hora, minuto) }

    /// Lunes primero, como se usa en Chile.
    static let ordenSemana = [2, 3, 4, 5, 6, 7, 1]

    static func corto(_ dia: Int) -> String {
        ["", "Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"][max(0, min(7, dia))]
    }
}

// MARK: - Generación de tareas desde las rutinas

extension Game {
    /// Crea las tareas de hoy y de mañana para cada rutina activa (una sola vez por día).
    /// Las de mañana quedan creadas hoy, así cuentan como planificadas y valen el 100% con foto.
    @MainActor
    static func generarRutinas(en context: ModelContext) {
        let rutinas = ((try? context.fetch(FetchDescriptor<Rutina>())) ?? []).filter { $0.activa }
        guard !rutinas.isEmpty else { return }
        let existentes = Set(((try? context.fetch(FetchDescriptor<TaskItem>())) ?? []).map { $0.rutinaClave }.filter { !$0.isEmpty })
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        var cambios = false
        for desplazamiento in 0...1 {
            guard let dia = cal.date(byAdding: .day, value: desplazamiento, to: hoy) else { continue }
            let diaSemana = cal.component(.weekday, from: dia)
            for r in rutinas where r.dias.contains(diaSemana) {
                let clave = "\(r.clave)-\(f.string(from: dia))"
                guard !existentes.contains(clave),
                      let cuando = cal.date(bySettingHour: r.hora, minute: r.minuto, second: 0, of: dia) else { continue }
                // Si la hora de hoy ya pasó hace más de 2 horas, no se crea (no se regala la tarea).
                if desplazamiento == 0 && cuando < Date().addingTimeInterval(-7200) { continue }
                let tarea = TaskItem(title: r.nombre, area: r.area, dificultad: r.dificultad,
                                     dueDate: cuando, remind: r.aviso != .ninguno)
                tarea.rutinaClave = clave
                context.insert(tarea)
                cambios = true
                if tarea.remind {
                    Notifier.programar(id: tarea.notificationID, titulo: "Rutina: \(r.nombre)", cuerpo: "Es la hora. Hazlo y toma la foto.", fecha: cuando)
                }
                if r.aviso == .alarma {
                    let titulo = r.nombre
                    Task { @MainActor in
                        if let id = await Alarmas.programar(titulo: titulo, fecha: cuando) {
                            tarea.alarmaID = id
                            try? context.save()
                        }
                    }
                }
            }
        }
        if cambios { try? context.save() }
    }
}

// MARK: - Pantallas

struct RutinasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Rutina.hora) private var rutinas: [Rutina]
    @State private var editando: Rutina?
    @State private var nueva = false

    var body: some View {
        List {
            Section {
                if rutinas.isEmpty {
                    Text("Aún no tienes horarios fijos. Agrega tu entrenamiento, el gimnasio, la lectura o lo que repitas cada semana.")
                        .foregroundStyle(Tema.tenue)
                }
                ForEach(rutinas) { r in
                    Button {
                        editando = r
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: r.area.icono)
                                .foregroundStyle(r.area.color)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(r.nombre).foregroundStyle(r.activa ? Color.white : Tema.tenue)
                                Text("\(r.textoDias) · \(r.textoHora) · \(r.aviso.nombre)")
                                    .font(.caption)
                                    .foregroundStyle(Tema.tenue)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { r.activa },
                                set: { r.activa = $0; try? context.save() }
                            ))
                            .labelsHidden()
                        }
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { indices in
                    for i in indices { context.delete(rutinas[i]) }
                    try? context.save()
                }
            } footer: {
                Text("Cada rutina crea sola su tarea el día anterior, así cuenta como planificada y con foto vale el 100%. Borrar una rutina no borra las tareas que ya creó.")
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Horarios fijos")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    nueva = true
                } label: {
                    Image(systemName: "plus.circle.fill").font(.title3)
                }
            }
        }
        .sheet(isPresented: $nueva, onDismiss: { Game.generarRutinas(en: context) }) {
            EditarRutinaView(rutina: nil)
        }
        .sheet(item: $editando, onDismiss: { Game.generarRutinas(en: context) }) { r in
            EditarRutinaView(rutina: r)
        }
    }
}

struct EditarRutinaView: View {
    let rutina: Rutina?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var nombre = ""
    @State private var area: Area = .salud
    @State private var dificultad: Dificultad = .media
    @State private var dias: Set<Int> = [2, 3, 4, 5, 6]
    @State private var hora = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var aviso: TipoAviso = .insistente
    @State private var cargado = false

    private var limpio: String { nombre.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Rutina") {
                    TextField("Ej: Jiu jitsu, gimnasio, leer", text: $nombre)
                    Picker("Área", selection: $area) {
                        ForEach(Area.allCases) { a in
                            Label(a.nombre, systemImage: a.icono).tag(a)
                        }
                    }
                    Picker("Dificultad", selection: $dificultad) {
                        ForEach(Dificultad.allCases) { d in
                            Text(d.nombre).tag(d)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Días") {
                    HStack(spacing: 6) {
                        ForEach(Rutina.ordenSemana, id: \.self) { d in
                            let activo = dias.contains(d)
                            Button {
                                if activo { dias.remove(d) } else { dias.insert(d) }
                            } label: {
                                Text(Rutina.corto(d))
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(activo ? Tema.dorado : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
                                    .foregroundStyle(activo ? Color.black : Color.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        Button("Lun a vie") { dias = [2, 3, 4, 5, 6] }
                        Spacer()
                        Button("Todos") { dias = [1, 2, 3, 4, 5, 6, 7] }
                        Spacer()
                        Button("Fin de semana") { dias = [1, 7] }
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                }

                Section {
                    DatePicker("Hora", selection: $hora, displayedComponents: .hourAndMinute)
                    Picker("Aviso", selection: $aviso) {
                        ForEach(TipoAviso.allCases) { t in
                            Text(t.nombre).tag(t)
                        }
                    }
                } footer: {
                    Text(aviso.detalle)
                }
            }
            .navigationTitle(rutina == nil ? "Nuevo horario fijo" : "Editar horario")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: guardar)
                        .disabled(limpio.isEmpty || dias.isEmpty)
                }
            }
            .onAppear(perform: cargar)
        }
    }

    private func cargar() {
        guard !cargado, let r = rutina else { return }
        cargado = true
        nombre = r.nombre
        area = r.area
        dificultad = r.dificultad
        dias = r.dias
        hora = Calendar.current.date(bySettingHour: r.hora, minute: r.minuto, second: 0, of: Date()) ?? Date()
        aviso = r.aviso
    }

    private func guardar() {
        let c = Calendar.current.dateComponents([.hour, .minute], from: hora)
        if let r = rutina {
            r.nombre = limpio
            r.areaRaw = area.rawValue
            r.dificultadRaw = dificultad.rawValue
            r.dias = dias
            r.hora = c.hour ?? 7
            r.minuto = c.minute ?? 0
            r.avisoRaw = aviso.rawValue
        } else {
            context.insert(Rutina(nombre: limpio, area: area, dificultad: dificultad, dias: dias,
                                  hora: c.hour ?? 7, minuto: c.minute ?? 0, aviso: aviso))
        }
        try? context.save()
        dismiss()
    }
}
