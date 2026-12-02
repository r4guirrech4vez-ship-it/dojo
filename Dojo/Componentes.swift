import SwiftUI

enum Tema {
    static let fondo = Color(red: 0.039, green: 0.035, blue: 0.031)
    static let grafito = Color(red: 0.105, green: 0.093, blue: 0.082)
    static let dorado = Color(red: 0.91, green: 0.75, blue: 0.50)
    static let luzOro = Color(red: 1, green: 0.91, blue: 0.70)
    static let bronce = Color(red: 0.58, green: 0.36, blue: 0.16)
    static let jade = Color(red: 0.42, green: 0.84, blue: 0.64)
    static let tenue = Color(red: 0.78, green: 0.74, blue: 0.69)
    static let tarjeta = Color.white.opacity(0.06)
    static let borde = Color.white.opacity(0.08)
    static let radio: CGFloat = 18
    static let margen: CGFloat = 16
    static let separacion: CGFloat = 12
}

struct SuperficieDojo: ViewModifier {
    var destacada = false

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: Tema.radio, style: .continuous)
        content
            .background(
                LinearGradient(colors: [Tema.grafito.opacity(0.90), Tema.fondo.opacity(0.97)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: forma
            )
            .overlay {
                forma.strokeBorder(
                    LinearGradient(colors: [Tema.dorado.opacity(destacada ? 0.56 : 0.25),
                                            Tema.borde, Tema.bronce.opacity(destacada ? 0.37 : 0.20)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.32), radius: 12, y: 6)
    }
}

struct PresionDojo: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.98 : 1)
            .brightness(configuration.isPressed ? 0.10 : 0)
            .animation(reducirMovimiento ? nil : .snappy(duration: 0.22), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pulsado in pulsado }
    }
}

struct BotonPrincipalDojo: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Tema.fondo)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(LinearGradient(colors: [Tema.luzOro, Tema.dorado, Color(red: 0.72, green: 0.48, blue: 0.24)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .brightness(configuration.isPressed ? 0.08 : 0)
            }
            .opacity(habilitado ? 1 : 0.46)
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.98 : 1)
            .animation(reducirMovimiento ? nil : .snappy(duration: 0.22), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pulsado in pulsado }
    }
}

struct Tarjeta<Contenido: View>: View {
    let destacada: Bool
    let contenido: Contenido

    init(destacada: Bool = false, @ViewBuilder contenido: () -> Contenido) {
        self.destacada = destacada
        self.contenido = contenido()
    }

    var body: some View {
        contenido
            .padding(Tema.margen)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SuperficieDojo(destacada: destacada))
    }
}

struct BarraProgreso: View {
    var valor: Double
    var color: Color = Tema.dorado
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private var fraccion: CGFloat {
        guard valor.isFinite else { return 0 }
        return CGFloat(min(1, max(0, valor)))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.62), color],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * fraccion)
                    .animation(reducirMovimiento ? nil : .smooth(duration: 0.35), value: fraccion)
            }
        }
        .frame(height: 8)
    }
}

struct Requisito: View {
    let titulo: String
    let detalle: String
    let valor: Double
    var color: Color = Tema.dorado

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(titulo).font(.subheadline.weight(.medium))
                Spacer()
                Text(detalle).font(.footnote.monospacedDigit()).foregroundStyle(Tema.tenue)
                if valor >= 1 {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.footnote)
                }
            }
            BarraProgreso(valor: valor, color: valor >= 1 ? .green : color)
        }
    }
}

struct TituloSeccion: View {
    let texto: String

    var body: some View {
        Text(texto.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(Tema.tenue)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
    }
}

struct FilaTarea: View {
    let tarea: TaskItem
    let alCompletar: () -> Void

    @Environment(\.dynamicTypeSize) private var tipoLetra

    private var estado: (icono: String, color: Color) {
        if tarea.anulada { return ("arrow.uturn.backward.circle.fill", .red) }
        if tarea.noRealizada { return ("xmark.circle.fill", .orange) }
        if tarea.isDone { return ("checkmark.circle.fill", Tema.jade) }
        return ("circle", tarea.area.color)
    }

    private var fecha: Date? { tarea.pendiente ? tarea.dueDate : nil }

    private var textoXP: String {
        if tarea.noRealizada { return "—" }
        if tarea.isDone || tarea.anulada { return "+\(tarea.xpOtorgada) XP" }
        return "hasta +\(Game.xpTarea(tarea, conFoto: true)) XP"
    }

    var body: some View {
        HStack(spacing: 8) {
            Button(action: alCompletar) {
                Image(systemName: estado.icono)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(estado.color)
                    .frame(width: 32, height: 32)
                    .background(estado.color.opacity(0.10), in: Circle())
                    .overlay { Circle().strokeBorder(estado.color.opacity(0.24)) }
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!tarea.pendiente)
            .accessibilityLabel("Completar \(tarea.title)")
            .accessibilityHidden(!tarea.pendiente)

            VStack(alignment: .leading, spacing: 4) {
                if tipoLetra.isAccessibilitySize {
                    titulo
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        titulo.layoutPriority(1)
                        Spacer(minLength: 0)
                        xp.fixedSize(horizontal: true, vertical: false)
                    }
                }
                metadatos
                detalleEstado
                if tipoLetra.isAccessibilitySize { xp }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .listRowInsets(EdgeInsets(top: 5, leading: 12, bottom: 5, trailing: 12))
    }

    private var titulo: some View {
        Text(tarea.title)
            .font(.subheadline.weight(.semibold))
            .strikethrough(!tarea.pendiente, color: tarea.anulada ? .red : (tarea.noRealizada ? .orange : nil))
            .foregroundStyle(tarea.pendiente ? Color.white : Tema.tenue)
    }

    private var xp: some View {
        Text(textoXP)
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(tarea.anulada ? Tema.tenue : Tema.dorado)
            .strikethrough(tarea.anulada)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(Tema.dorado.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))
            .accessibilityHint(tarea.pendiente ? "Con evidencia" : "")
    }

    private var area: some View {
        Label(tarea.area.nombre, systemImage: tarea.area.icono)
            .labelStyle(.titleAndIcon)
    }

    private var metadatos: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                area
                if let fecha {
                    Text("·").accessibilityHidden(true)
                    Text(fecha.formatted(date: .abbreviated, time: .shortened))
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            VStack(alignment: .leading, spacing: 3) {
                area
                if let fecha { Text(fecha.formatted(date: .abbreviated, time: .shortened)) }
            }
        }
        .font(.caption)
        .foregroundStyle(Tema.tenue)
    }

    @ViewBuilder
    private var detalleEstado: some View {
        Group {
            if tarea.anulada {
                Text("Anulada: \(tarea.motivoAnulacion)").foregroundStyle(.red)
            } else if tarea.noRealizada {
                Text("No realizada: \(tarea.motivoNoRealizada)").foregroundStyle(.orange)
            } else if tarea.isDone {
                if tarea.foto != nil {
                    Label("Con foto", systemImage: "camera.fill").foregroundStyle(Tema.jade)
                } else if tarea.pruebaMinutos > 0 {
                    Label("Prueba privada", systemImage: "lock.shield.fill").foregroundStyle(Tema.jade)
                } else {
                    Label("Sin evidencia", systemImage: "camera.metering.unknown").foregroundStyle(.orange)
                }
            } else if let inicio = tarea.pruebaInicio {
                Label { Text(inicio, style: .timer) } icon: { Image(systemName: "stopwatch.fill") }
                    .foregroundStyle(Tema.jade)
            } else if tarea.planificada() {
                Label("Planificada", systemImage: "calendar.badge.checkmark").foregroundStyle(Tema.jade)
            }
        }
        .labelStyle(.titleAndIcon)
        .font(.caption2)
    }
}

struct CampoBusquedaDojo: View {
    let titulo: String
    @Binding var texto: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Tema.dorado)
                .accessibilityHidden(true)
            TextField(titulo, text: $texto)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .frame(minHeight: 44)
            if !texto.isEmpty {
                Button {
                    texto = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Tema.tenue)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Borrar búsqueda")
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, texto.isEmpty ? 12 : 4)
        .modifier(SuperficieDojo())
    }
}

struct MenuFiltroDojo<Valor: Hashable>: View {
    let titulo: String
    @Binding var seleccion: Valor
    let valores: [Valor]
    let nombre: (Valor) -> String

    var body: some View {
        Menu {
            Picker(titulo, selection: $seleccion) {
                ForEach(valores, id: \.self) { valor in
                    Text(nombre(valor)).tag(valor)
                }
            }
        } label: {
            Label(nombre(seleccion), systemImage: "line.3.horizontal.decrease.circle")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Tema.luzOro)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PresionDojo())
        .modifier(SuperficieDojo())
        .accessibilityLabel(titulo)
        .accessibilityValue(nombre(seleccion))
    }
}

private struct CifraAnimadaDojo<Valor: Equatable>: ViewModifier {
    let valor: Valor
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func body(content: Content) -> some View {
        content
            .contentTransition(reducirMovimiento ? .identity : .numericText())
            .animation(reducirMovimiento ? nil : .smooth(duration: 0.28), value: valor)
    }
}

extension View {
    func cifraAnimada<Valor: Equatable>(_ valor: Valor) -> some View {
        modifier(CifraAnimadaDojo(valor: valor))
    }
}
