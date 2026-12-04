import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Tu nombre y foto de perfil

struct TarjetaIdentidad: View {
    @AppStorage("perfilNombre") private var nombre = ""
    @AppStorage("perfilLema") private var lema = ""
    @AppStorage("perfilFoto") private var fotoDatos = Data()
    @AppStorage("rango") private var rango: Int = 0
    @State private var editando = false

    var body: some View {
        Button { editando = true } label: {
            PortadaModulo(imagen: "ModuloPerfil") {
                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 11) {
                        AvatarPerfil(datos: fotoDatos, lado: 65)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(nombre.isEmpty ? "Ponte un nombre" : nombre)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.white)
                            Label("Editar perfil", systemImage: "pencil")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Tema.luzOro)
                        }
                    }
                    if !lema.isEmpty {
                        Text("“\(lema)”")
                            .font(.footnote.italic())
                            .foregroundStyle(Tema.tenue)
                            .lineLimit(2)
                    }
                    HStack(spacing: 8) {
                        CinturonView(rango: Rango(indice: rango), alto: 27)
                            .accessibilityHidden(true)
                        Text(Rango(indice: rango).titulo)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Tema.luzOro)
                    }
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: Tema.radio))
        }
        .buttonStyle(PresionDojo())
        .sheet(isPresented: $editando) { EditarIdentidadView() }
    }
}

struct AvatarPerfil: View {
    let datos: Data
    var lado: CGFloat = 64

    var body: some View {
        Group {
            if let img = UIImage(data: datos) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Image(systemName: "figure.martial.arts")
                    .font(.system(size: lado * 0.45))
                    .foregroundStyle(Tema.dorado)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.08))
            }
        }
        .frame(width: lado, height: lado)
        .clipShape(Circle())
        .overlay(Circle().stroke(Tema.dorado, lineWidth: 2))
    }
}

struct EditarIdentidadView: View {
    @AppStorage("perfilNombre") private var nombre = ""
    @AppStorage("perfilLema") private var lema = ""
    @AppStorage("perfilFoto") private var fotoDatos = Data()
    @Environment(\.dismiss) private var dismiss
    @State private var item: PhotosPickerItem?
    @State private var nombreTmp = ""
    @State private var lemaTmp = ""
    @State private var fotoTmp = Data()
    @State private var cargado = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        AvatarPerfil(datos: fotoTmp, lado: 110)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    PhotosPicker(selection: $item, matching: .images) {
                        Label(fotoTmp.isEmpty ? "Elegir foto" : "Cambiar foto", systemImage: "photo")
                    }
                    if !fotoTmp.isEmpty {
                        Button("Quitar foto", role: .destructive) { fotoTmp = Data() }
                    }
                }
                Section("Nombre") {
                    TextField("Tu nombre o apodo de guerrero", text: $nombreTmp)
                        .textInputAutocapitalization(.words)
                }
                Section {
                    TextField("Ej.: Por mis hijos y mi esposa", text: $lemaTmp, axis: .vertical)
                } header: {
                    Text("Tu lema")
                } footer: {
                    Text("Aparece en tu perfil y en el saludo de Hoy.")
                }
            }
            .navigationTitle("Tu perfil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        nombre = nombreTmp.trimmingCharacters(in: .whitespacesAndNewlines)
                        lema = lemaTmp.trimmingCharacters(in: .whitespacesAndNewlines)
                        fotoDatos = fotoTmp
                        dismiss()
                    }
                }
            }
            .onAppear {
                guard !cargado else { return }
                cargado = true
                nombreTmp = nombre
                lemaTmp = lema
                fotoTmp = fotoDatos
            }
            .onChange(of: item) { _, nuevo in
                guard let nuevo else { return }
                Task { @MainActor in
                    if let d = try? await nuevo.loadTransferable(type: Data.self),
                       let img = UIImage(data: d),
                       let chica = img.evidenciaJPEG(lado: 500) {
                        fotoTmp = chica
                    }
                }
            }
        }
    }
}

// MARK: - XP día por día (para ver de dónde sale cada punto)

struct XPPorDiaView: View {
    var dia: Date? = nil

    @Query(sort: \XPEvent.date, order: .reverse) private var eventos: [XPEvent]

    private var dias: [(Date, [XPEvent])] {
        let cal = Calendar.current
        if let dia {
            return [(cal.startOfDay(for: dia), eventos.filter { cal.isDate($0.date, inSameDayAs: dia) })]
        }
        let grupos = Dictionary(grouping: eventos) { cal.startOfDay(for: $0.date) }
        return grupos.keys.sorted(by: >).prefix(30).map { ($0, grupos[$0] ?? []) }
    }

    var body: some View {
        List {
            ForEach(dias, id: \.0) { par in
                let total = par.1.reduce(0) { $0 + $1.amount }
                Section {
                    if par.1.isEmpty {
                        Text("Sin movimientos de XP en esta fecha.").foregroundStyle(Tema.tenue)
                    }
                    ForEach(par.1) { e in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.reason).font(.subheadline)
                                Text(e.date.formatted(date: .omitted, time: .shortened) + (e.esCorreccion ? " · corrección" : ""))
                                    .font(.caption2).foregroundStyle(Tema.tenue)
                            }
                            Spacer()
                            Text(e.amount > 0 ? "+\(e.amount)" : "\(e.amount)")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(e.amount >= 0 ? Color.green : Color.red)
                        }
                    }
                } header: {
                    HStack {
                        Text(par.0.formatted(.dateTime.weekday(.wide).day().month()).capitalized)
                        Spacer()
                        Text("\(total) XP")
                            .foregroundStyle(total >= Game.metaDiaria ? Color.green : Color.orange)
                    }
                }
                .listRowBackground(Tema.tarjeta)
            }
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle(dia == nil ? "XP por día" : "Movimientos de XP")
        .navigationBarTitleDisplayMode(.inline)
    }
}
