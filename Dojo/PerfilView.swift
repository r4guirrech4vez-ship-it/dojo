import SwiftUI
import SwiftData

struct PerfilView: View {
    @Query(sort: \XPEvent.date, order: .reverse) private var eventos: [XPEvent]
    @AppStorage("rango") private var rangoGuardado: Int = 0
    @State private var ceremonia: Rango?

    private var recientes: [XPEvent] { Array(eventos.prefix(25)) }

    var body: some View {
        Group {
            ScrollView {
                VStack(spacing: 14) {
                    TarjetaIdentidad()

                    NavigationLink {
                        XPPorDiaView()
                    } label: {
                        Tarjeta {
                            HStack {
                                Label("XP día por día (de dónde sale cada punto)", systemImage: "list.bullet.rectangle.fill")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        RevisionSemanalView()
                    } label: {
                        Tarjeta {
                            HStack {
                                Label("Revisión semanal", systemImage: "chart.line.text.clipboard")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        AutomaticoView()
                    } label: {
                        Tarjeta {
                            HStack {
                                Label("Registro automático (Salud, lugares, Siri)", systemImage: "wand.and.stars")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        LugaresView()
                    } label: {
                        Tarjeta {
                            HStack {
                                Label("Mis lugares (casa, academia, oficina)", systemImage: "mappin.and.ellipse")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        AvisosView()
                    } label: {
                        Tarjeta {
                            HStack {
                                Label("Avisos y alarmas", systemImage: "alarm.waves.left.and.right.fill")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        RespaldoView()
                    } label: {
                        Tarjeta {
                            HStack {
                                Label("Respaldo (automático diario)", systemImage: "externaldrive.fill.badge.icloud")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Tema.tenue)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    Tarjeta {
                        VStack(alignment: .leading, spacing: 4) {
                            Label(DatosWidget.grupoFunciona ? "Widgets conectados" : "Widgets sin conexión",
                                  systemImage: DatosWidget.grupoFunciona ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(DatosWidget.grupoFunciona ? Color.green : Color.orange)
                            Text("Grupo: \(DatosWidget.grupo)").font(.caption2).foregroundStyle(Tema.tenue)
                            let perfil = DatosWidget.gruposDelPerfil()
                            Text(perfil.isEmpty ? "El perfil de instalación no trae grupos." : "Perfil: \(perfil.joined(separator: ", "))")
                                .font(.caption2).foregroundStyle(Tema.tenue)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    TituloSeccion(texto: "Tu perfil de disciplina")
                    Tarjeta {
                        RadarAtributos(eventos: eventos)
                    }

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

                    TituloSeccion(texto: "El camino · toca un cinturón para ver su ceremonia")
                    Tarjeta {
                        VStack(spacing: 12) {
                            ForEach(Cinturon.allCases, id: \.rawValue) { cinturon in
                                Button {
                                    ceremonia = Rango(indice: cinturon.rawValue * 5)
                                } label: {
                                    FilaCamino(cinturon: cinturon, rangoActual: rangoGuardado)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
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
            .background(FondoAnimado())
            .navigationTitle("Perfil")
        }
        .fullScreenCover(item: $ceremonia) { r in
            AscensoView(rango: r, vistaPrevia: true)
        }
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
