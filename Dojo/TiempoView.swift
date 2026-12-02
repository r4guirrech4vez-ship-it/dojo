import SwiftUI
import SwiftData

struct TiempoView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TimeEntry.date, order: .reverse) private var registros: [TimeEntry]
    @State private var mostrarNuevo = false
    @State private var registroAAnular: TimeEntry?
    @State private var motivo = ""

    private var deHoy: [TimeEntry] {
        registros.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var minutosHoy: Int {
        Game.minutosRegistrados(registros)
    }

    private func minutos(_ categoria: CategoriaTiempo) -> Int {
        deHoy.filter { !$0.anulada && $0.categoriaRaw == categoria.rawValue }.reduce(0) { $0 + $1.minutes }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: Tema.separacion) {
                    PortadaModulo(imagen: "ModuloTiempo") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tiempo registrado hoy")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Tema.luzOro)
                            Text(Formato.duracion(minutosHoy))
                                .font(.largeTitle.weight(.bold).monospacedDigit())
                                .cifraAnimada(minutosHoy)
                            Text("de 24 horas").font(.caption).foregroundStyle(Tema.tenue)
                        }
                    }
                    TarjetaSesion()
                    resumen

                    TituloSeccion(texto: "Registros de hoy")
                    Tarjeta {
                        if deHoy.isEmpty {
                            Text("Aún no registras nada hoy.")
                                .font(.subheadline)
                                .foregroundStyle(Tema.tenue)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(deHoy) { registro in
                                    if registro.id != deHoy.first?.id { Divider().overlay(Tema.borde) }
                                    FilaRegistro(registro: registro) {
                                        motivo = ""
                                        registroAAnular = registro
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Tiempo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Tema.grafito, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        DeporteView()
                    } label: {
                        Label("Deporte", systemImage: "figure.run")
                            .labelStyle(.titleAndIcon)
                            .font(.subheadline)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarNuevo = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                }
            }
            .sheet(isPresented: $mostrarNuevo) {
                NuevoTiempoView(categoriaInicial: .trabajo)
            }
            .alert("Anular registro", isPresented: Binding(
                get: { registroAAnular != nil },
                set: { if !$0 { registroAAnular = nil } }
            )) {
                TextField("Motivo", text: $motivo)
                Button("Anular", role: .destructive) {
                    if let r = registroAAnular {
                        Game.anular(r, motivo: motivo.trimmingCharacters(in: .whitespacesAndNewlines), en: context)
                    }
                    registroAAnular = nil
                }
                Button("Cancelar", role: .cancel) { registroAAnular = nil }
            } message: {
                Text("No se borra: queda tachado y se registra un asiento de corrección que devuelve la XP.")
            }
        }
    }

    private var resumen: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 12) {
                Text("Distribución del día").font(.headline)
                BarraProgreso(valor: Double(minutosHoy) / 1440.0,
                              color: minutosHoy >= 1440 ? .green : Tema.dorado)
                Text(textoCierre)
                    .font(.caption)
                    .foregroundStyle(minutosHoy >= 1440 ? Color.green : Color.orange)
                ForEach(CategoriaTiempo.allCases) { categoria in
                    FilaCategoria(categoria: categoria, minutos: minutos(categoria))
                }
            }
        }
    }
}

extension TiempoView {
    fileprivate var textoCierre: String {
        let horas = (1440 - minutosHoy) / 60
        if horas <= 0 { return "Tu día cuadra: 24 horas registradas." }
        return "Faltan \(horas) h por registrar. Al cerrar el día, cada hora sin registrar resta \(Game.castigoHoraSinRegistro) XP (−\(horas * Game.castigoHoraSinRegistro) XP)."
    }
}

struct FilaCategoria: View {
    let categoria: CategoriaTiempo
    let minutos: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label(categoria.nombre, systemImage: categoria.icono)
                    .font(.subheadline)
                    .foregroundStyle(categoria.color)
                Spacer()
                Text(Formato.duracion(minutos))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Tema.tenue)
            }
            // Barra relativa a 8 horas.
            BarraProgreso(valor: Double(minutos) / 480.0, color: categoria.color)
        }
    }
}

struct FilaRegistro: View {
    let registro: TimeEntry
    let alAnular: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: registro.categoria.icono)
                .foregroundStyle(registro.categoria.color)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(registro.categoria.nombre) · \(Formato.duracion(registro.minutes))")
                        .font(.subheadline)
                        .strikethrough(registro.anulada, color: .red)
                    if registro.verified && registro.conGPS {
                        Image(systemName: "checkmark.seal.fill").font(.caption).foregroundStyle(.green)
                    } else if registro.verified {
                        Image(systemName: "location.slash.fill").font(.caption).foregroundStyle(.orange)
                    }
                }
                Text(registro.note.isEmpty
                     ? registro.date.formatted(date: .omitted, time: .shortened)
                     : "\(registro.date.formatted(date: .omitted, time: .shortened)) · \(registro.note)")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
                if !registro.lugarInicio.isEmpty || !registro.lugarFin.isEmpty {
                    Label("\(registro.lugarInicio.isEmpty ? "?" : registro.lugarInicio) → \(registro.lugarFin.isEmpty ? "?" : registro.lugarFin)",
                          systemImage: "mappin.and.ellipse")
                        .font(.caption2)
                        .foregroundStyle(Tema.tenue)
                }
                if registro.anulada {
                    Text("Anulado: \(registro.motivoAnulacion)")
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }
            Spacer()
            if registro.xpOtorgada != 0 {
                Text(registro.xpOtorgada > 0 ? "+\(registro.xpOtorgada) XP" : "\(registro.xpOtorgada) XP")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(registro.anulada ? Tema.tenue : (registro.xpOtorgada > 0 ? Tema.dorado : Color.red))
                    .strikethrough(registro.anulada)
            }
            if !registro.anulada {
                Button(action: alAnular) {
                    Image(systemName: "arrow.uturn.backward.circle")
                        .font(.footnote).foregroundStyle(Tema.tenue)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Anular registro")
            }
        }
    }
}

struct NuevoTiempoView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var categoria: CategoriaTiempo
    @State private var minutos = 60
    @State private var fecha = Date()
    @State private var nota = ""

    init(categoriaInicial: CategoriaTiempo) {
        _categoria = State(initialValue: categoriaInicial)
    }

    private var xp: Int {
        let base = categoria.xpPorHora * minutos / 60
        return base < 0 ? base : base / 4
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Actividad") {
                    Picker("Categoría", selection: $categoria) {
                        ForEach(CategoriaTiempo.allCases) { c in
                            Label(c.nombre, systemImage: c.icono).tag(c)
                        }
                    }
                    Stepper(value: $minutos, in: 15...960, step: 15) {
                        Text("Duración: \(Formato.duracion(minutos))")
                    }
                    DatePicker("Cuándo", selection: $fecha, in: ...Date())
                    TextField("Nota (opcional)", text: $nota)
                }

                Section {
                    Text(xp == 0 ? "No suma ni resta XP." : (xp > 0 ? "Suma \(xp) XP en \(categoria.area.nombre)." : "Resta \(-xp) XP en \(categoria.area.nombre)."))
                        .foregroundStyle(xp < 0 ? Color.red : Tema.dorado)
                } footer: {
                    Text("Anotado a mano vale solo el 25% y no cuenta para el examen. Para la XP completa y comprobada usa el cronómetro en vivo con GPS.")
                }
            }
            .navigationTitle("Registrar tiempo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Game.registrarTiempo(categoria, minutos: minutos, nota: nota, fecha: fecha, en: context)
                        dismiss()
                    }
                }
            }
        }
    }
}
