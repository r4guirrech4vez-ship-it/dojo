import SwiftUI
import SwiftData

struct HoyView: View {
    let fechaActual: Date
    let alVerTareas: () -> Void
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
    @State private var mostrarRequisitos = false
    @State private var categoriaRapida: CategoriaTiempo?
    @State private var tareaACompletar: TaskItem?

    private var progreso: Progreso {
        Game.progreso(events: eventos, inicio: Date(timeIntervalSince1970: inicio), ahora: fechaActual)
    }

    private var rango: Rango { Rango(indice: rangoGuardado) }

    private var pendientes: [TaskItem] {
        tareas.filter(\.pendiente)
            .sorted { ($0.dueDate ?? Date.distantFuture) < ($1.dueDate ?? Date.distantFuture) }
    }

    var body: some View {
        let p = progreso
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: Tema.separacion) {
                    VStack(spacing: 10) {
                        portada(p)
                        AvisoFirma()
                        tarjetaTareas
                    }
                    .background {
                        EscenarioDojo(cinematico: true).padding(.horizontal, -Tema.margen)
                    }
                    TarjetaSensei(datos: DatosSensei(eventos: eventos, tareas: tareas, registros: registros,
                                                     vicios: vicios, progreso: p))

                    CheckinVicios(vicios: vicios)
                    TarjetaNoche()
                    TarjetaVencimientos()
                    planManana
                    AccesosModulos()
                    entrenamiento
                    TarjetaSesion()

                    TituloSeccion(texto: "Anotar a mano (vale 25%)")
                    registroRapido
                }
                .padding(.horizontal, Tema.margen)
                .padding(.bottom, 24)
            }
            .background(Tema.fondo.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .toolbarBackground(Tema.grafito, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .sheet(item: $tareaACompletar) { tarea in
                CompletarTareaView(tarea: tarea)
            }
        }
        .sheet(item: $categoriaRapida) { categoria in
            NuevoTiempoView(categoriaInicial: categoria)
        }
        .sheet(isPresented: $mostrarRequisitos) {
            NavigationStack {
                ScrollView {
                    TarjetaCinturon(rango: rango, progreso: p)
                        .padding(Tema.margen)
                }
                .background(Tema.fondo.ignoresSafeArea())
                .navigationTitle("Requisitos de ascenso")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Cerrar") { mostrarRequisitos = false }
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $mostrarAscenso) {
            AscensoView(rango: rango)
        }
        .onAppear(perform: revisarAscenso)
        .onChange(of: eventos.count) { _, _ in
            revisarAscenso()
            Game.actualizarWidgets(en: context)
        }
    }

    private func portada(_ p: Progreso) -> some View {
        VStack(spacing: 10) {
            encabezado(p)
            cinturonActual
            NavigationLink {
                XPPorDiaView(dia: fechaActual)
            } label: {
                AnilloXP(xpHoy: p.xpHoy)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Ver movimientos del día")
            HStack(spacing: 4) {
                datoPortada("\(p.racha)", titulo: "Racha", arte: "EstadisticaRacha")
                datoPortada(Formato.numero(p.xpTotal), titulo: "XP total", arte: "EstadisticaXP")
                datoPortada("\(p.diasCumplidos30)/30", titulo: "Consistencia", arte: "EstadisticaConsistencia")
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 7)
            .background(Tema.fondo.opacity(0.67), in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13).strokeBorder(Tema.dorado.opacity(0.24))
                    .allowsHitTesting(false)
            }
        }
        .padding(.top, 8)
    }

    private func datoPortada(_ valor: String, titulo: String, arte: String) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(arte).resizable().scaledToFit().frame(width: 19, height: 19)
                    .accessibilityHidden(true)
                Text(valor)
                    .font(.headline.monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .cifraAnimada(valor)
            }
            Text(titulo).font(.caption2).foregroundStyle(Tema.tenue)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titulo)
        .accessibilityValue(valor)
    }

    private func encabezado(_ p: Progreso) -> some View {
        let nombre = nombrePerfil.trimmingCharacters(in: .whitespacesAndNewlines)
        return HStack(spacing: 12) {
            NavigationLink {
                PerfilView()
            } label: {
                AvatarPerfil(datos: fotoPerfil, lado: 44)
            }
            .buttonStyle(PresionDojo())
            .accessibilityLabel("Mi perfil")

            VStack(alignment: .leading, spacing: 3) {
                Text(nombre.isEmpty ? "Oss" : "Oss, \(nombre)")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Día \(p.diasEnCamino + 1) en el camino")
                    .font(.subheadline)
                    .foregroundStyle(Tema.luzOro)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var cinturonActual: some View {
        Button {
            mostrarRequisitos = true
        } label: {
            HStack(spacing: 10) {
                CinturonView(rango: rango, alto: 38, brilla: true)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(rango.titulo)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(rango.indice < Rango.maximo
                         ? "Siguiente: \(Rango(indice: rango.indice + 1).titulo)"
                         : "Requisitos de ascenso")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Tema.luzOro)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Tema.dorado)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 10)
            .background(Tema.fondo.opacity(0.82), in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13).strokeBorder(Tema.dorado.opacity(0.40))
                    .allowsHitTesting(false)
            }
        }
        .buttonStyle(PresionDojo())
        .accessibilityHint("Abre los requisitos de ascenso")
    }

    private var planManana: some View {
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
        .buttonStyle(PresionDojo())
    }

    private var entrenamiento: some View {
        NavigationLink {
            DeporteView()
        } label: {
            Tarjeta {
                let rec = Entrenador.recomendado()
                HStack(spacing: 14) {
                    Image(systemName: rec.plan.icono).font(.title2).foregroundStyle(Tema.dorado).frame(width: 36)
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
        .buttonStyle(PresionDojo())
    }

    private var registroRapido: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 10)], spacing: 10) {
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
                    .modifier(SuperficieDojo())
                }
                .buttonStyle(PresionDojo())
            }
        }
    }

    private var tarjetaTareas: some View {
        let misiones = pendientes.prefix(3)
        return Tarjeta(destacada: true) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Misiones prioritarias")
                        .font(.headline)
                        .foregroundStyle(Tema.luzOro)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    Button("Ver tareas", action: alVerTareas)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Tema.dorado)
                        .frame(minHeight: 44)
                        .buttonStyle(PresionDojo())
                }
                if misiones.isEmpty {
                    Text("Sin tareas pendientes.")
                        .font(.subheadline)
                        .foregroundStyle(Tema.tenue)
                        .padding(.bottom, 6)
                }
                ForEach(misiones) { tarea in
                    Divider().overlay(Tema.borde)
                    Button {
                        tareaACompletar = tarea
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "circle")
                                .font(.title3)
                                .foregroundStyle(Tema.dorado)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tarea.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white)
                                if let fecha = tarea.dueDate {
                                    Text(fecha.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(Tema.tenue)
                                } else {
                                    Text(tarea.area.nombre)
                                        .font(.caption)
                                        .foregroundStyle(Tema.tenue)
                                }
                            }
                            Spacer(minLength: 6)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Tema.dorado)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 5)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PresionDojo())
                    .accessibilityHint("Abre las opciones para completar la tarea")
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
                CinturonView(rango: rango, alto: 44, brilla: true)
                    .frame(maxWidth: .infinity)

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
