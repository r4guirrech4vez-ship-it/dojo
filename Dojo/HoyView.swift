import SwiftUI
import SwiftData

struct HoyView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("perfilNombre") private var nombrePerfil = ""
    @AppStorage("perfilFoto") private var fotoPerfil = Data()
    @Query(sort: \XPEvent.date, order: .reverse) private var eventos: [XPEvent]
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tareas: [TaskItem]
    @Query private var registros: [TimeEntry]
    @Query private var vicios: [Vice]

    @AppStorage("inicio") private var inicio: Double = 0
    @AppStorage("rango") private var rangoGuardado: Int = 0

    @State private var mostrarAscenso = false
    @State private var categoriaRapida: CategoriaTiempo?
    @State private var tareaACompletar: TaskItem?

    private var progreso: Progreso {
        Game.progreso(events: eventos, inicio: Date(timeIntervalSince1970: inicio))
    }

    private var rango: Rango { Rango(indice: rangoGuardado) }

    private var pendientes: [TaskItem] {
        Array(tareas.filter { $0.pendiente }
            .sorted { ($0.dueDate ?? Date.distantFuture) < ($1.dueDate ?? Date.distantFuture) }
            .prefix(5))
    }

    var body: some View {
        let p = progreso
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    encabezado(p)

                    AvisoFirma()

                    AnilloXP(xpHoy: p.xpHoy).girable3D().paralaje(6)
                        .padding(.vertical, 6)

                    CheckinVicios(vicios: vicios)

                    TarjetaNoche()

                    TarjetaVencimientos()

                    AccesosModulos()

                    HStack(spacing: 10) {
                        Dato(valor: "\(p.racha)", titulo: "Racha", icono: "flame.fill",
                             color: Color(red: 1.0, green: 0.55, blue: 0.20))
                        Dato(valor: Formato.numero(p.xpTotal), titulo: "XP total", icono: "bolt.fill")
                        Dato(valor: "\(p.diasCumplidos30)/30", titulo: "Consistencia", icono: "calendar",
                             color: Color(red: 0.35, green: 0.78, blue: 0.62))
                    }

                    TarjetaSensei(datos: DatosSensei(eventos: eventos, tareas: tareas, registros: registros,
                                                     vicios: vicios, progreso: p))

                    NavigationLink {
                        PlanMananaView()
                    } label: {
                        Tarjeta {
                            HStack(spacing: 14) {
                                Image(systemName: "calendar.badge.plus").font(.title2).foregroundStyle(Tema.dorado).frame(width: 36)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Planificar mañana").font(.headline).foregroundStyle(.white)
                                    Text("El Sensei arma tu día; lo que anotes hoy vale el 100%").font(.caption).foregroundStyle(Tema.tenue)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        DeporteView()
                    } label: {
                        Tarjeta {
                            let rec = Entrenador.recomendado()
                            HStack(spacing: 14) {
                                Image(systemName: rec.plan.icono)
                                    .font(.title2)
                                    .foregroundStyle(Tema.dorado)
                                    .frame(width: 36)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Entrenamiento de hoy").font(.caption.weight(.bold)).foregroundStyle(Tema.dorado)
                                    Text(rec.plan.nombre).font(.headline).foregroundStyle(.white)
                                    Text("\(rec.plan.minutos) min · \(CatalogoEjercicios.todos.count) ejercicios en la biblioteca")
                                        .font(.caption)
                                        .foregroundStyle(Tema.tenue)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    TarjetaCinturon(rango: rango, progreso: p)

                    TarjetaSesion()

                    TituloSeccion(texto: "Anotar a mano (vale 25%)")
                    registroRapido

                    TituloSeccion(texto: "Tareas pendientes")
                    tarjetaTareas
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(FondoAnimado(color: rango.cinturon == .negro ? Color.red : (rango.cinturon == .blanco ? Tema.dorado : rango.cinturon.color)))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $tareaACompletar) { tarea in
                CompletarTareaView(tarea: tarea)
            }
        }
        .sheet(item: $categoriaRapida) { categoria in
            NuevoTiempoView(categoriaInicial: categoria)
        }
        .fullScreenCover(isPresented: $mostrarAscenso) {
            AscensoView(rango: rango)
        }
        .sensoryFeedback(.success, trigger: p.xpTotal)
        .onAppear(perform: revisarAscenso)
        .onChange(of: eventos.count) { _, _ in
            revisarAscenso()
            Game.actualizarWidgets(en: context)
        }
    }

    private func encabezado(_ p: Progreso) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text((nombrePerfil.isEmpty ? "" : "Oss, \(nombrePerfil) · ") + Date().formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalized)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Tema.tenue)
                    .lineLimit(1)
                Text(rango.titulo)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer()
            NavigationLink {
                PerfilView()
            } label: {
                AvatarPerfil(datos: fotoPerfil, lado: 34)
            }
            .padding(.trailing, 10)
            VStack(alignment: .trailing, spacing: 2) {
                Text("DÍA")
                    .font(.caption2.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(Tema.tenue)
                Text("\(p.diasEnCamino + 1)")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Tema.dorado)
                    .monospacedDigit()
            }
        }
        .padding(.top, 8)
    }

    private var registroRapido: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(CategoriaTiempo.allCases) { categoria in
                Button {
                    categoriaRapida = categoria
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: categoria.icono)
                            .font(.title3)
                            .foregroundStyle(categoria.color)
                        Text(categoria.nombre)
                            .font(.caption2)
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var tarjetaTareas: some View {
        Tarjeta {
            if pendientes.isEmpty {
                Text("Sin tareas pendientes. Agrega una en la pestaña Tareas.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.tenue)
            } else {
                VStack(spacing: 14) {
                    ForEach(pendientes) { tarea in
                        FilaTarea(tarea: tarea) {
                            tareaACompletar = tarea
                        }
                    }
                }
            }
        }
    }

    private func revisarAscenso() {
        var r = rangoGuardado
        let p = progreso
        while r < Rango.maximo, Game.cumple(Rango(indice: r + 1), p) {
            r += 1
        }
        if r != rangoGuardado {
            rangoGuardado = r
            mostrarAscenso = true
        }
    }
}

struct TarjetaCinturon: View {
    let rango: Rango
    let progreso: Progreso

    private var siguiente: Rango? {
        rango.indice < Rango.maximo ? Rango(indice: rango.indice + 1) : nil
    }

    var body: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                ZStack {
                    Brasas(color: rango.cinturon.aura, cantidad: 22, velocidad: 0.8)
                        .frame(height: 90)
                        .offset(y: -18)
                    CinturonView(rango: rango, alto: 44, brilla: true).girable3D(maximo: 30)
                }

                if let sig = siguiente {
                    HStack {
                        Text("Camino a")
                            .font(.footnote)
                            .foregroundStyle(Tema.tenue)
                        Text(sig.titulo)
                            .font(.footnote.weight(.semibold))
                    }
                    Requisito(
                        titulo: "Experiencia comprobada",
                        detalle: "\(Formato.numero(progreso.xpExamen)) / \(Formato.numero(sig.xpRequerida))",
                        valor: Double(progreso.xpExamen) / Double(max(1, sig.xpRequerida))
                    )
                    Requisito(
                        titulo: "Evidencia",
                        detalle: "\(Int((progreso.evidencia * 100).rounded()))% / \(Int(Game.evidenciaMinima * 100))%",
                        valor: progreso.evidencia / Game.evidenciaMinima,
                        color: Color(red: 0.35, green: 0.85, blue: 0.55)
                    )
                    Requisito(
                        titulo: "Tiempo en el camino",
                        detalle: "\(progreso.diasEnCamino) / \(sig.diasMinimos) días",
                        valor: Double(progreso.diasEnCamino) / Double(max(1, sig.diasMinimos)),
                        color: Color(red: 0.35, green: 0.62, blue: 0.98)
                    )
                    Requisito(
                        titulo: "Consistencia (30 días)",
                        detalle: "\(progreso.diasCumplidos30) / \(Int((sig.consistenciaRequerida * 30).rounded())) días",
                        valor: progreso.consistencia / max(0.01, sig.consistenciaRequerida),
                        color: Color(red: 0.68, green: 0.52, blue: 0.98)
                    )
                } else {
                    Text("Llegaste al rango máximo. Ahora toca mantenerlo.")
                        .font(.footnote)
                        .foregroundStyle(Tema.tenue)
                }
            }
        }
    }
}
