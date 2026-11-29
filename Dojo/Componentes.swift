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

/// Dibujo del cinturón con sus grados.
struct CinturonView: View {
    let rango: Rango
    var alto: CGFloat = 34
    var brilla: Bool = false

    @State private var barrido = false

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(rango.cinturon.color)
            HStack(spacing: 6) {
                ForEach(0..<rango.grados, id: \.self) { _ in
                    Rectangle().fill(Color.white).frame(width: 6)
                }
            }
            .padding(.horizontal, 10)
            .frame(width: 78, alignment: .trailing)
            .frame(maxHeight: .infinity)
            .background(rango.cinturon.barra)
            Rectangle().fill(rango.cinturon.color).frame(width: 20)
        }
        .frame(height: alto)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            GeometryReader { geo in
                LinearGradient(colors: [Color.clear, Color.white.opacity(0.55), Color.clear],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: 70)
                    .offset(x: barrido ? geo.size.width + 70 : -140)
                    .opacity(brilla ? 1 : 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .allowsHitTesting(false)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: rango.cinturon.color.opacity(brilla ? 0.45 : 0), radius: 14, y: 4)
        .onAppear {
            guard brilla else { return }
            withAnimation(.linear(duration: 2.8).repeatForever(autoreverses: false)) {
                barrido = true
            }
        }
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
            .disabled(tarea.isDone)

            VStack(alignment: .leading, spacing: 3) {
                Text(tarea.title)
                    .strikethrough(tarea.isDone)
                    .foregroundStyle(tarea.isDone ? Tema.tenue : Color.white)
                HStack(spacing: 8) {
                    Label(tarea.area.nombre, systemImage: tarea.area.icono)
                    if let fecha = tarea.dueDate {
                        Text(fecha.formatted(date: .abbreviated, time: .shortened))
                    }
                }
                .font(.caption)
                .foregroundStyle(Tema.tenue)
            }
            Spacer()
            Text("+\(tarea.dificultad.xp) XP")
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(Tema.dorado)
        }
    }
}
