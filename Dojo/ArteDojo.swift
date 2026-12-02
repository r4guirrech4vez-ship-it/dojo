import SwiftUI

struct EscenarioDojo: View {
    var cinematico = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        let mueve = cinematico && !reducirMovimiento
        GeometryReader { marco in
            ZStack(alignment: .topTrailing) {
                Image(cinematico ? "PortadaHoyCinematica" : "DojoAtardecer")
                    .resizable()
                    .scaledToFill()
                    .frame(width: marco.size.width, height: marco.size.height + 24, alignment: .bottom)
                    .visualEffect { vista, geometria in
                        vista.offset(y: Self.paralaje(geometria, mueve: mueve, factor: 0.12))
                    }

                if cinematico {
                    ambiente
                        .visualEffect { vista, geometria in
                            vista.offset(y: Self.paralaje(geometria, mueve: mueve, factor: -0.20))
                        }

                    Image("SakuraPrimerPlano")
                        .resizable()
                        .scaledToFit()
                        .frame(width: marco.size.width * 0.39)
                        .opacity(0.59)
                        .visualEffect { vista, geometria in
                            vista.offset(y: Self.paralaje(geometria, mueve: mueve, factor: -0.32))
                        }
                }
            }
            .frame(width: marco.size.width, height: marco.size.height, alignment: .bottom)
            .clipped()
        }
        .overlay {
            LinearGradient(stops: [
                .init(color: Tema.fondo.opacity(0.63), location: 0),
                .init(color: Tema.fondo.opacity(0.10), location: 0.28),
                .init(color: Tema.fondo.opacity(0.29), location: 0.64),
                .init(color: Tema.fondo, location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private nonisolated static func paralaje(_ geometria: GeometryProxy, mueve: Bool, factor: CGFloat) -> CGFloat {
        guard mueve else { return 0 }
        let desplazamiento = geometria.frame(in: .scrollView(axis: .vertical)).minY
        return max(-12, min(18, -desplazamiento * factor))
    }

    private var ambiente: some View {
        Canvas { contexto, tamano in
            for i in 0..<16 {
                let x = tamano.width * CGFloat((i * 41 + 7) % 101) / 100
                let y = tamano.height * (0.20 + CGFloat((i * 29) % 65) / 100)
                let lado: CGFloat = i.isMultiple(of: 4) ? 3.5 : 1.6
                let punto = CGRect(x: x, y: y, width: lado, height: lado)
                contexto.fill(Path(ellipseIn: punto.insetBy(dx: -2, dy: -2)),
                              with: .color(Tema.bronce.opacity(0.32)))
                contexto.fill(Path(ellipseIn: punto), with: .color(Tema.luzOro.opacity(0.65)))
            }
        }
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
    let avance: Double
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.scenePhase) private var fase
    @State private var animando = false

    var body: some View {
        Group {
            if reducirMovimiento {
                chispas(tiempo: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24, paused: fase != .active || !animando)) { contexto in
                    chispas(tiempo: contexto.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 120))
                }
            }
        }
        .task(id: avance) {
            guard !reducirMovimiento else { return }
            animando = true
            do {
                try await Task.sleep(for: .seconds(2.4))
                animando = false
            } catch {
                // Un cambio de XP deja que la nueva tarea controle las partículas.
            }
        }
        .onDisappear { animando = false }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func chispas(tiempo: Double) -> some View {
        Canvas { contexto, tamano in
            let centro = CGPoint(x: tamano.width / 2, y: tamano.height / 2)
            let radio = (min(tamano.width, tamano.height) - 52) / 2
            for i in 0..<48 {
                let fase = Double(i) * 2.39996
                let brillo = 0.50 + 0.50 * sin(tiempo * 0.8 + fase)
                let angulo = fase + 0.024 * sin(tiempo * 0.6 + fase)
                let distancia = radio + CGFloat((i * 37) % 23) + 3 * sin(tiempo * 0.7 + fase)
                let vuelta = ((angulo + .pi / 2) / (2 * .pi))
                let encendido = vuelta - floor(vuelta) <= avance && avance > 0
                let lado: CGFloat = i.isMultiple(of: 5) ? 3.0 : 1.6
                let x = centro.x + cos(angulo) * distancia
                let y = centro.y + sin(angulo) * distancia
                let punto = CGRect(x: x - lado / 2, y: y - lado / 2, width: lado, height: lado)
                let opacidad = (encendido ? 0.54 : 0.18) + brillo * (encendido ? 0.44 : 0.36)
                contexto.fill(Path(ellipseIn: punto.insetBy(dx: -2, dy: -2)),
                              with: .color(Tema.dorado.opacity(opacidad * 0.18)))
                contexto.fill(Path(ellipseIn: punto), with: .color(Tema.luzOro.opacity(opacidad)))
            }
        }
    }
}

struct ReflejoAnilloXP: View {
    let activo: Bool

    var body: some View {
        if activo {
            TimelineView(.animation(minimumInterval: 1.0 / 24)) { contexto in
                let fase = contexto.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 7) / 7
                Circle()
                    .trim(from: 0, to: 0.17)
                    .stroke(AngularGradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: Tema.dorado.opacity(0.34), location: 0.09),
                        .init(color: Tema.luzOro, location: 0.16),
                        .init(color: .clear, location: 0.18)
                    ], center: .center), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(fase * 360))
                    .shadow(color: Tema.dorado.opacity(0.83), radius: 6)
                    .padding(-9)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

struct CelebracionXP: View {
    let disparo: Int

    var body: some View {
        ZStack {
            Circle().strokeBorder(Tema.luzOro, lineWidth: 2)
            Image(systemName: "sparkles")
                .font(.title.weight(.light))
                .foregroundStyle(Tema.luzOro)
                .offset(x: 56, y: -73)
        }
        .shadow(color: Tema.dorado, radius: 9)
        .phaseAnimator([0, 1, 2], trigger: disparo) { contenido, fase in
            contenido
                .opacity(fase == 1 ? 0.95 : 0)
                .scaleEffect(fase == 2 ? 1.55 : (fase == 1 ? 1.10 : 0.94))
        } animation: { fase in
            .easeOut(duration: fase == 1 ? 0.23 : 0.72)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct PortadaModulo<Contenido: View>: View {
    let imagen: String
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: Tema.radio, style: .continuous)
        contenido()
            .padding(Tema.margen)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .bottomLeading)
            .background {
                GeometryReader { marco in
                    Image(imagen)
                        .resizable()
                        .scaledToFill()
                        .frame(width: marco.size.width, height: marco.size.height, alignment: .trailing)
                        .overlay {
                            LinearGradient(colors: [.black.opacity(0.91), .black.opacity(0.45), .clear],
                                           startPoint: .leading, endPoint: .trailing)
                        }
                        .overlay(alignment: .bottom) {
                            LinearGradient(colors: [.clear, Tema.fondo.opacity(0.65)],
                                           startPoint: .top, endPoint: .bottom)
                        }
                        .clipped()
                }
                .accessibilityHidden(true)
            }
            .clipShape(forma)
            .overlay {
                forma.strokeBorder(
                    LinearGradient(colors: [Tema.dorado.opacity(0.58), Tema.borde, Tema.bronce.opacity(0.56)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.47), radius: 12, y: 6)
    }
}

struct IndicadorSesion: View {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.scenePhase) private var fase

    private var punto: some View {
        Circle()
            .fill(Tema.jade)
            .frame(width: 7, height: 7)
            .shadow(color: Tema.jade.opacity(0.72), radius: 4)
    }

    var body: some View {
        Group {
            if reducirMovimiento || fase != .active {
                punto
            } else {
                punto.phaseAnimator([true, false]) { vista, encendido in
                    vista.opacity(encendido ? 1 : 0.40)
                } animation: { _ in
                    .easeInOut(duration: 1.15)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct EsferaSesion: View {
    let inicio: Date
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.scenePhase) private var fase

    var body: some View {
        Group {
            if reducirMovimiento || fase != .active {
                esfera(segundos: 0)
            } else {
                TimelineView(.periodic(from: inicio, by: 1)) { contexto in
                    esfera(segundos: max(0, contexto.date.timeIntervalSince(inicio)))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func esfera(segundos: Double) -> some View {
        ZStack {
            Circle().fill(Tema.grafito)
            Circle().strokeBorder(Tema.bronce.opacity(0.8), lineWidth: 1.2)
            ForEach(0..<12) { indice in
                Capsule()
                    .fill(Tema.dorado.opacity(indice.isMultiple(of: 3) ? 0.86 : 0.34))
                    .frame(width: 1.3, height: 4)
                    .offset(y: -19)
                    .rotationEffect(.degrees(Double(indice * 30)))
            }
            Capsule().fill(Tema.luzOro)
                .frame(width: 1.6, height: 15)
                .offset(y: -6)
                .rotationEffect(.degrees(floor(segundos) * 6))
                .animation(.easeOut(duration: 0.15), value: floor(segundos))
            Circle().fill(Tema.dorado).frame(width: 4, height: 4)
        }
    }
}
