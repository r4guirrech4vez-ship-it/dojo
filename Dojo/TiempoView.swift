import SwiftUI
import SwiftData

struct TiempoView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TimeEntry.date, order: .reverse) private var registros: [TimeEntry]
    @State private var mostrarNuevo = false

    private var deHoy: [TimeEntry] {
        registros.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var minutosHoy: Int {
        deHoy.reduce(0) { $0 + $1.minutes }
    }

    private func minutos(_ categoria: CategoriaTiempo) -> Int {
        deHoy.filter { $0.categoriaRaw == categoria.rawValue }.reduce(0) { $0 + $1.minutes }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    TarjetaSesion()
                    resumen

                    TituloSeccion(texto: "Registros de hoy")
                    Tarjeta {
                        if deHoy.isEmpty {
                            Text("Aún no registras nada hoy.")
                                .font(.subheadline)
                                .foregroundStyle(Tema.tenue)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(deHoy) { registro in
                                    FilaRegistro(registro: registro) {
                                        context.delete(registro)
                                        try? context.save()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(FondoAnimado())
            .navigationTitle("Tiempo")
            .toolbar {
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
        }
    }

    private var resumen: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Tu día").font(.headline)
                    Spacer()
                    Text("\(Formato.duracion(minutosHoy)) de 24 h")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Tema.tenue)
                }
                ForEach(CategoriaTiempo.allCases) { categoria in
                    FilaCategoria(categoria: categoria, minutos: minutos(categoria))
                }
            }
        }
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
    let alBorrar: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: registro.categoria.icono)
                .foregroundStyle(registro.categoria.color)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(registro.categoria.nombre) · \(Formato.duracion(registro.minutes))")
                        .font(.subheadline)
                    if registro.verified {
                        Image(systemName: "checkmark.seal.fill").font(.caption).foregroundStyle(.green)
                    }
                }
                Text(registro.note.isEmpty
                     ? registro.date.formatted(date: .omitted, time: .shortened)
                     : "\(registro.date.formatted(date: .omitted, time: .shortened)) · \(registro.note)")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
            }
            Spacer()
            if registro.xp != 0 {
                Text(registro.xp > 0 ? "+\(registro.xp) XP" : "\(registro.xp) XP")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(registro.xp > 0 ? Tema.dorado : Color.red)
            }
            Button(action: alBorrar) {
                Image(systemName: "trash").font(.footnote).foregroundStyle(Tema.tenue)
            }
            .buttonStyle(.plain)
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
                    Text("Anotado a mano vale solo el 25%. Para ganar la XP completa usa el cronómetro en vivo.")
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
