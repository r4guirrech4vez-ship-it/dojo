import SwiftUI
import SwiftData

struct PerfilView: View {
    @Query(sort: \XPEvent.date, order: .reverse) private var eventos: [XPEvent]
    @AppStorage("inicio") private var inicio: Double = 0
    @AppStorage("rango") private var rangoGuardado: Int = 0
    @State private var ceremonia: Rango?

    private var recientes: [XPEvent] { Array(eventos.prefix(25)) }

    var body: some View {
        Group {
            ScrollView {
                LazyVStack(spacing: Tema.separacion) {
                    TarjetaIdentidad()

                    resumen

                    TituloSeccion(texto: "Tu perfil de disciplina")
                    Tarjeta {
                        RadarAtributos(eventos: eventos)
                    }

                    camino

                    TituloSeccion(texto: "Consistencia · últimas 12 semanas")
                    Tarjeta {
                        MapaConsistencia(porDia: Game.xpPorDia(eventos))
                    }

                    TituloSeccion(texto: "XP por día · últimos 14 días")
                    Tarjeta {
                        GraficoXP(porDia: Game.xpPorDia(eventos))
                    }

                    TituloSeccion(texto: "Atributos")
                    Tarjeta {
                        VStack(spacing: 14) {
                            ForEach(Area.allCases) { area in
                                FilaAtributo(area: area, xp: Game.xp(de: area, en: eventos))
                            }
                        }
                    }

                    TituloSeccion(texto: "Bitácora de experiencia (nada se borra)")
                    Tarjeta {
                        if recientes.isEmpty {
                            Text("Todavía no ganas experiencia. Completa una tarea o registra tu tiempo.")
                                .font(.subheadline)
                                .foregroundStyle(Tema.tenue)
                        } else {
                            VStack(spacing: 10) {
                                ForEach(recientes) { evento in
                                    FilaEvento(evento: evento)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Perfil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        ScrollView { ajustes.padding(Tema.margen) }
                            .background(Tema.fondo.ignoresSafeArea())
                            .navigationTitle("Ajustes y conexiones")
                            .navigationBarTitleDisplayMode(.inline)
                    } label: {
                        Image(systemName: "gearshape")
                            .accessibilityLabel("Ajustes y conexiones")
                    }
                }
            }
        }
        .fullScreenCover(item: $ceremonia) { r in
            AscensoView(rango: r, vistaPrevia: true)
        }
    }

    private var resumen: some View {
        let progreso = Game.progreso(events: eventos, inicio: Date(timeIntervalSince1970: inicio))
        return HStack(spacing: 4) {
            Dato(valor: Formato.numero(progreso.diasEnCamino + 1), titulo: "Día en el camino", icono: "calendar", integrado: true)
            Dato(valor: Formato.numero(progreso.xpTotal), titulo: "XP total", icono: "star.fill", arte: "EstadisticaXP")
            Dato(valor: Formato.numero(progreso.racha), titulo: "Racha", icono: "flame.fill", arte: "EstadisticaRacha")
        }
        .padding(.horizontal, 4)
        .modifier(SuperficieDojo(destacada: true))
    }

    private var camino: some View {
        Tarjeta(destacada: true) {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Toca un cinturón para ver su ceremonia.")
                        .font(.caption).foregroundStyle(Tema.tenue)
                    ForEach(Cinturon.allCases, id: \.rawValue) { cinturon in
                        Button {
                            ceremonia = Rango(indice: cinturon.rawValue * 5)
                        } label: {
                            FilaCamino(cinturon: cinturon, rangoActual: rangoGuardado)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PresionDojo())
                    }
                }
                .padding(.top, 10)
            } label: {
                Label("El camino", systemImage: "point.bottomleft.forward.to.point.topright.scurvepath")
                    .font(.headline)
                    .foregroundStyle(Tema.luzOro)
            }
        }
    }

    private var ajustes: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 0) {
                enlace("XP día por día", icono: "list.bullet.rectangle.fill") { XPPorDiaView() }
                Divider()
                enlace("Revisión semanal", icono: "chart.line.text.clipboard") { RevisionSemanalView() }
                Divider()
                enlace("Registro automático (Salud, lugares, Siri)", icono: "wand.and.stars") { AutomaticoView() }
                Divider()
                enlace("Mis lugares (casa, academia, oficina)", icono: "mappin.and.ellipse") { LugaresView() }
                Divider()
                enlace("Avisos y alarmas", icono: "alarm.waves.left.and.right.fill") { AvisosView() }
                Divider()
                enlace("Respaldo automático diario", icono: "externaldrive.fill.badge.icloud") { RespaldoView() }
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Label(DatosWidget.grupoFunciona ? "Widgets conectados" : "Widgets sin conexión",
                          systemImage: DatosWidget.grupoFunciona ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(DatosWidget.grupoFunciona ? Tema.jade : .orange)
                    Text("Grupo: \(DatosWidget.grupo)").font(.caption2).foregroundStyle(Tema.tenue)
                    let perfil = DatosWidget.gruposDelPerfil()
                    Text(perfil.isEmpty ? "El perfil de instalación no trae grupos." : "Perfil: \(perfil.joined(separator: ", "))")
                        .font(.caption2).foregroundStyle(Tema.tenue)
                }
                .padding(.top, 12)
            }
        }
    }

    private func enlace<Destino: View>(_ titulo: String, icono: String,
                                       @ViewBuilder destino: () -> Destino) -> some View {
        NavigationLink(destination: destino) {
            HStack(spacing: 10) {
                Image(systemName: icono)
                    .foregroundStyle(Tema.dorado)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(titulo).font(.subheadline).foregroundStyle(.white)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption).foregroundStyle(Tema.tenue)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PresionDojo())
    }

}

struct FilaAtributo: View {
    let area: Area
    let xp: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(area.nombre, systemImage: area.icono)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(area.color)
                Spacer()
                Text("Nivel \(Game.nivel(xp: xp))")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                Text("\(Formato.numero(xp)) XP")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Tema.tenue)
            }
            BarraProgreso(valor: Game.avanceNivel(xp: xp), color: area.color)
        }
    }
}

struct FilaCamino: View {
    let cinturon: Cinturon
    let rangoActual: Int

    private var alcanzado: Bool { rangoActual / 5 >= cinturon.rawValue }
    private var anios: String {
        let a = Double(cinturon.diaInicio) / 365.0
        return a == 0 ? "Inicio" : String(format: "%.1f años mín.", a).replacingOccurrences(of: ".", with: ",")
    }

    var body: some View {
        HStack(spacing: 12) {
            CinturonView(rango: Rango(indice: cinturon.rawValue * 5), alto: 20, brilla: rangoActual / 5 == cinturon.rawValue)
                .frame(width: 120)
                .opacity(alcanzado ? 1 : 0.45)
            VStack(alignment: .leading, spacing: 1) {
                Text(cinturon.nombre).font(.subheadline.weight(.medium))
                Text("\(anios) · \(Int(cinturon.consistencia * 100))% de consistencia")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
            }
            Spacer()
            if alcanzado {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            }
        }
    }
}

struct FilaEvento: View {
    let evento: XPEvent

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: evento.area.icono)
                .font(.footnote)
                .foregroundStyle(evento.area.color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    if evento.esCorreccion {
                        Text("CORRECCIÓN")
                            .font(.system(size: 9, weight: .heavy))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.red.opacity(0.7), in: Capsule())
                    }
                    Text(evento.reason).font(.subheadline).lineLimit(2)
                }
                Text(evento.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(Tema.tenue)
            }
            Spacer()
            Image(systemName: evento.evidencia.icono)
                .font(.caption)
                .foregroundStyle(evento.evidencia == .comprobada ? Color.green : (evento.evidencia == .sin ? Color.orange : Tema.tenue))
            Text(evento.amount > 0 ? "+\(evento.amount)" : "\(evento.amount)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(evento.amount > 0 ? Tema.dorado : Color.red)
        }
    }
}
