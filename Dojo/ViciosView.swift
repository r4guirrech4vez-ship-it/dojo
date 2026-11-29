import SwiftUI
import SwiftData

struct ViciosView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Vice.createdAt) private var todos: [Vice]
    private var vicios: [Vice] { todos.filter { !$0.archivado } }

    @State private var mostrarNuevo = false
    @State private var nombreNuevo = ""
    @State private var vicioEnRecaida: Vice?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if vicios.isEmpty {
                        Tarjeta {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Sin restricciones todavía").font(.headline)
                                Text("Agrega lo que quieres dejar: fumar, alcohol, comida chatarra, redes sociales. Cada día limpio suma \(Game.xpPorDiaLimpio) XP; cada recaída resta \(Game.castigoRecaida) XP y reinicia el contador.")
                                    .font(.subheadline)
                                    .foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    ForEach(vicios) { vicio in
                        TarjetaVicio(vicio: vicio, alRecaer: { vicioEnRecaida = vicio }, alBorrar: {
                            Game.archivar(vicio, en: context)
                        })
                    }
                }
                .padding(16)
            }
            .background(FondoAnimado())
            .navigationTitle("Vicios")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        nombreNuevo = ""
                        mostrarNuevo = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                }
            }
            .alert("Nueva restricción", isPresented: $mostrarNuevo) {
                TextField("Ej: fumar", text: $nombreNuevo)
                Button("Cancelar", role: .cancel) {}
                Button("Agregar") {
                    let nombre = nombreNuevo.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !nombre.isEmpty {
                        context.insert(Vice(name: nombre))
                        try? context.save()
                        Libertad.programarRecordatorios(vicios)
                    }
                }
            } message: {
                Text("¿Qué quieres dejar? Después toca \"Mi plan\" para escribir tu por qué.")
            }
            .confirmationDialog(
                "¿Registrar recaída?",
                isPresented: Binding(
                    get: { vicioEnRecaida != nil },
                    set: { if !$0 { vicioEnRecaida = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Sí, recaí (−\(Game.castigoRecaida) XP)", role: .destructive) {
                    if let v = vicioEnRecaida {
                        Game.recaida(v, en: context)
                    }
                    vicioEnRecaida = nil
                }
                Button("Cancelar", role: .cancel) { vicioEnRecaida = nil }
            } message: {
                Text("El contador vuelve a cero. Ser honesto aquí vale más que los puntos.")
            }
        }
    }
}

struct TarjetaVicio: View {
    let vicio: Vice
    let alRecaer: () -> Void
    let alBorrar: () -> Void
    @State private var sos = false

    var body: some View {
        Tarjeta {
          VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                VStack(spacing: 0) {
                    Text("\(vicio.diasLimpio)")
                        .font(.system(size: 38, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Tema.dorado)
                    Text(vicio.diasLimpio == 1 ? "día" : "días")
                        .font(.caption)
                        .foregroundStyle(Tema.tenue)
                }
                .frame(minWidth: 70)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Sin \(vicio.name)").font(.headline)
                    Text("Desde el \(vicio.since.formatted(date: .abbreviated, time: .omitted)) · \(vicio.relapses) recaída(s)")
                        .font(.caption)
                        .foregroundStyle(Tema.tenue)
                    Button("Recaí", action: alRecaer)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.red)
                        .padding(.top, 4)
                }
                Spacer(minLength: 0)
                Menu {
                    Button("Dejar de seguir (el historial se conserva)", role: .destructive, action: alBorrar)
                } label: {
                    Image(systemName: "ellipsis").foregroundStyle(Tema.tenue).padding(8)
                }
            }
            if !vicio.porQue.isEmpty {
                Label("Por \(vicio.porQue)", systemImage: "heart.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.5))
            }
            HStack(spacing: 10) {
                Button {
                    sos = true
                } label: {
                    Label("Tengo ganas", systemImage: "lifepreserver.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.8), in: Capsule())
                }
                .buttonStyle(.plain)
                NavigationLink {
                    DetalleVicioView(vicio: vicio)
                } label: {
                    Label("Mi plan", systemImage: "list.bullet.clipboard")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }
          }
        }
        .fullScreenCover(isPresented: $sos) {
            TengoGanasView(vicio: vicio)
        }
    }
}
