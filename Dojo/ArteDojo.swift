import SwiftUI

struct EscenarioDojo: View {
    var body: some View {
        GeometryReader { marco in
            Image("DojoAtardecer")
                .resizable()
                .scaledToFill()
                .frame(width: marco.size.width, height: marco.size.height, alignment: .bottom)
                .clipped()
        }
        .overlay {
            LinearGradient(stops: [
                .init(color: Tema.fondo.opacity(0.64), location: 0),
                .init(color: Tema.fondo.opacity(0.08), location: 0.32),
                .init(color: Tema.fondo.opacity(0.16), location: 0.65),
                .init(color: Tema.fondo, location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct MedallonDojo: View {
    let icono: String
    let desbloqueado: Bool

    var body: some View {
        GeometryReader { marco in
            ZStack {
                Image("MedallonChampan")
                    .resizable()
                    .scaledToFit()
                    .saturation(desbloqueado ? 1 : 0)
                    .brightness(desbloqueado ? 0 : -0.18)
                Image(systemName: desbloqueado ? icono : "lock.fill")
                    .font(.system(size: min(marco.size.width, marco.size.height) * 0.36, weight: .semibold))
                    .foregroundStyle(desbloqueado ? Tema.luzOro : Tema.tenue)
                    .shadow(color: .black, radius: 1, y: 1)
            }
        }
        .accessibilityHidden(true)
    }
}

// Solo el halo decorativo se redibuja en el tiempo. El progreso y la cifra son SwiftUI.
struct ParticulasAnillo: View {
    let intensidad: Double
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.scenePhase) private var fase

    var body: some View {
        Group {
            if reducirMovimiento {
                chispas(tiempo: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24, paused: fase != .active)) { contexto in
                    chispas(tiempo: contexto.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 120))
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func chispas(tiempo: Double) -> some View {
        Canvas { contexto, tamano in
            let centro = CGPoint(x: tamano.width / 2, y: tamano.height / 2)
            let radio = min(tamano.width, tamano.height) * 0.42
            for i in 0..<34 {
                let fase = Double(i) * 2.39996
                let brillo = 0.50 + 0.50 * sin(tiempo * 0.8 + fase)
                let angulo = fase + 0.025 * sin(tiempo * 0.5 + fase)
                let distancia = radio + CGFloat((i * 37) % 19)
                let lado = i.isMultiple(of: 7) ? 2.7 : 1.35
                let punto = CGRect(x: centro.x + cos(angulo) * distancia,
                                   y: centro.y + sin(angulo) * distancia,
                                   width: lado, height: lado)
                contexto.fill(Path(ellipseIn: punto), with: .color(Tema.luzOro.opacity((0.19 + brillo * 0.65) * intensidad)))
            }
        }
    }
}
