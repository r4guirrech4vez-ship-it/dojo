import SwiftUI
import CoreMotion

// MARK: - Movimiento del teléfono (paralaje 3D)

@MainActor
final class Inclinacion: ObservableObject {
    static let shared = Inclinacion()
    @Published var x: Double = 0   // -1 … 1 (izquierda/derecha)
    @Published var y: Double = 0   // -1 … 1 (adelante/atrás)
    private let manager = CMMotionManager()
    private var usuarios = 0

    func empezar() {
        usuarios += 1
        guard usuarios == 1, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] m, _ in
            guard let self, let m else { return }
            let nx = max(-1, min(1, m.attitude.roll / 0.6))
            let ny = max(-1, min(1, (m.attitude.pitch - 0.7) / 0.6))
            // Suavizado para que no tiemble.
            self.x += (nx - self.x) * 0.15
            self.y += (ny - self.y) * 0.15
        }
    }

    func parar() {
        usuarios = max(0, usuarios - 1)
        if usuarios == 0 { manager.stopDeviceMotionUpdates() }
    }
}

// MARK: - Piso de tatami en perspectiva y brasas flotantes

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

struct BrasasDojo: View {
    var color: Color = Tema.dorado
    var cantidad = 26

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { linea in
            Canvas { ctx, size in
                let t = linea.date.timeIntervalSinceReferenceDate
                for i in 0..<cantidad {
                    let semilla = Double(i) * 12.9898
                    let vel = 18 + (sin(semilla) + 1) * 14
                    let x0 = (sin(semilla * 3.1) + 1) / 2 * size.width
                    let fase = (t * vel / Double(size.height) + Double(i) / Double(cantidad)).truncatingRemainder(dividingBy: 1)
                    let y = size.height * (1 - fase)
                    let x = x0 + sin(t * 0.8 + semilla) * 18
                    let r = 1.2 + (cos(semilla) + 1) * 1.3
                    let alfa = sin(fase * .pi) * 0.7
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                             with: .color(color.opacity(alfa)))
                }
            }
        }
        .allowsHitTesting(false)
        .blendMode(.plusLighter)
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

/// Paralaje con la inclinación del teléfono.
struct Paralaje: ViewModifier {
    var fuerza: Double = 8
    @ObservedObject private var inc = Inclinacion.shared

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(inc.y * fuerza), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
            .rotation3DEffect(.degrees(-inc.x * fuerza), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .onAppear { Inclinacion.shared.empezar() }
            .onDisappear { Inclinacion.shared.parar() }
    }
}

extension View {
    func girable3D(maximo: Double = 25) -> some View { modifier(Girable3D(maximo: maximo)) }
    func paralaje(_ fuerza: Double = 8) -> some View { modifier(Paralaje(fuerza: fuerza)) }

    /// Entrada 3D al hacer scroll: las tarjetas se inclinan al entrar y salir de la pantalla.
    func entrada3D() -> some View {
        scrollTransition(.interactive, axis: .vertical) { c, fase in
            c.rotation3DEffect(.degrees(fase.value * -14), axis: (x: 1, y: 0, z: 0), anchor: fase.value > 0 ? .top : .bottom, perspective: 0.6)
                .scaleEffect(1 - abs(fase.value) * 0.06)
                .opacity(1 - abs(fase.value) * 0.35)
        }
    }
}
