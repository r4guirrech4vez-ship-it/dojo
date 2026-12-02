import SwiftUI

enum Tema {
    static let fondo = Color(red: 0.055, green: 0.065, blue: 0.10)
    static let tarjeta = Color.white.opacity(0.06)
    static let borde = Color.white.opacity(0.08)
    static let dorado = Color(red: 0.95, green: 0.75, blue: 0.25)
    static let tenue = Color.white.opacity(0.55)
}

struct Tarjeta<Contenido: View>: View {
    let contenido: Contenido

    init(@ViewBuilder contenido: () -> Contenido) {
        self.contenido = contenido()
    }

    var body: some View {
        contenido
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(
                        LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1
                    )
            )
            .entrada3D()
    }
}

struct BarraProgreso: View {
    var valor: Double
    var color: Color = Tema.dorado

    private var fraccion: CGFloat {
        guard valor.isFinite else { return 0 }
        return CGFloat(min(1, max(0, valor)))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule().fill(color).frame(width: geo.size.width * fraccion)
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

    var body: some View {
        HStack(spacing: 12) {
            Button(action: alCompletar) {
                Image(systemName: tarea.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(tarea.isDone ? Color.green : tarea.area.color)
            }
            .buttonStyle(.plain)
            .disabled(!tarea.pendiente)

            VStack(alignment: .leading, spacing: 3) {
                Text(tarea.title)
                    .strikethrough(!tarea.pendiente, color: tarea.anulada ? .red : (tarea.noRealizada ? .orange : nil))
                    .foregroundStyle(!tarea.pendiente ? Tema.tenue : Color.white)
                HStack(spacing: 8) {
                    Label(tarea.area.nombre, systemImage: tarea.area.icono)
                    if tarea.anulada {
                        Text("Anulada: \(tarea.motivoAnulacion)").foregroundStyle(.red)
                    } else if tarea.noRealizada {
                        Text("No realizada: \(tarea.motivoNoRealizada)").foregroundStyle(.orange).lineLimit(1)
                    } else if tarea.isDone {
                        Image(systemName: tarea.foto != nil ? "camera.fill" : (tarea.pruebaMinutos > 0 ? "lock.shield.fill" : "camera.metering.unknown"))
                            .foregroundStyle(tarea.foto != nil || tarea.pruebaMinutos > 0 ? Color.green : Color.orange)
                    } else if let inicio = tarea.pruebaInicio {
                        Label { Text(inicio, style: .timer) } icon: { Image(systemName: "stopwatch.fill") }
                            .foregroundStyle(.green)
                    } else if tarea.planificada() {
                        Label("Planificada", systemImage: "calendar.badge.checkmark").foregroundStyle(.green)
                    }
                    if let fecha = tarea.dueDate, tarea.pendiente {
                        Text(fecha.formatted(date: .abbreviated, time: .shortened))
                    }
                }
                .font(.caption)
                .foregroundStyle(Tema.tenue)
            }
            Spacer()
            Text(tarea.noRealizada ? "—" : (tarea.isDone || tarea.anulada ? "+\(tarea.xpOtorgada) XP" : "hasta +\(Game.xpTarea(tarea, conFoto: true)) XP"))
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(tarea.anulada ? Tema.tenue : Tema.dorado)
                .strikethrough(tarea.anulada)
        }
    }
}
