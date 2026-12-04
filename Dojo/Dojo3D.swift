import SwiftUI

// MARK: - Piso de tatami en perspectiva

struct TatamiPerspectiva: View {
    var color: Color = Tema.dorado

    var body: some View {
        Canvas { ctx, size in
            let filas = 14, columnas = 8
            let w = size.width / CGFloat(columnas)
            let h = size.height / CGFloat(filas)
            for f in 0..<filas {
                for c in 0..<columnas {
                    let r = CGRect(x: CGFloat(c) * w, y: CGFloat(f) * h, width: w, height: h).insetBy(dx: 1.5, dy: 1.5)
                    let par = (f + c) % 2 == 0
                    ctx.fill(Path(roundedRect: r, cornerRadius: 3),
                             with: .color(par ? Color(red: 0.32, green: 0.36, blue: 0.20).opacity(0.22)
                                              : Color(red: 0.25, green: 0.29, blue: 0.15).opacity(0.18)))
                    ctx.stroke(Path(roundedRect: r, cornerRadius: 3), with: .color(color.opacity(0.10)), lineWidth: 0.8)
                }
            }
        }
        .rotation3DEffect(.degrees(62), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.55)
        .mask(LinearGradient(colors: [.clear, .black.opacity(0.9)], startPoint: .top, endPoint: .bottom))
    }
}

// MARK: - Efecto 3D al tocar y arrastrar (con vuelta elástica)

struct Girable3D: ViewModifier {
    var maximo: Double = 25
    @State private var arrastre: CGSize = .zero
    @State private var presionado = false

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(Double(-arrastre.height) / 6), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(Double(arrastre.width) / 6), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .scaleEffect(presionado ? 1.04 : 1)
            .shadow(color: Tema.dorado.opacity(presionado ? 0.45 : 0), radius: 24)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let lim = maximo * 6
                        arrastre = CGSize(width: max(-lim, min(lim, v.translation.width)),
                                          height: max(-lim, min(lim, v.translation.height)))
                        if !presionado { presionado = true }
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.45)) {
                            arrastre = .zero
                            presionado = false
                        }
                    }
            )
            .sensoryFeedback(.impact(weight: .light), trigger: presionado)
            .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.8), value: arrastre)
    }
}

extension View {
    func girable3D(maximo: Double = 25) -> some View { modifier(Girable3D(maximo: maximo)) }
}
