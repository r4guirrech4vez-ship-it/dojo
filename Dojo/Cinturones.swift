import SwiftUI

// MARK: - Colores de efectos por cinturón

extension Cinturon {
    /// Color del brillo, las brasas y el aura.
    var aura: Color {
        switch self {
        case .blanco: return Color(red: 1.0, green: 0.95, blue: 0.80)
        case .azul: return Color(red: 0.30, green: 0.60, blue: 1.0)
        case .morado: return Color(red: 0.75, green: 0.45, blue: 1.0)
        case .cafe: return Color(red: 1.0, green: 0.62, blue: 0.25)
        case .negro: return Color(red: 1.0, green: 0.80, blue: 0.30)
        }
    }

    var imagenTela: String {
        switch self {
        case .blanco: return "CinturonBlanco"
        case .azul: return "CinturonAzul"
        case .morado: return "CinturonMorado"
        case .cafe: return "CinturonCafe"
        case .negro: return "CinturonNegro"
        }
    }

    /// Colores del estallido de la ceremonia.
    var confeti: [Color] {
        switch self {
        case .negro: return [Color(red: 1.0, green: 0.80, blue: 0.30), Color(red: 0.85, green: 0.10, blue: 0.12), .white]
        case .blanco: return [.white, Tema.dorado, Color(red: 1.0, green: 0.90, blue: 0.55)]
        default: return [color, aura, Tema.dorado, .white]
        }
    }
}

extension Rango: Identifiable {
    var id: Int { indice }
}

/// Parte fraccionaria: base de los números pseudoaleatorios estables de las partículas.
private func frac(_ x: Double) -> Double { x - floor(x) }
private func azar(_ i: Int, _ semilla: Double) -> Double {
    frac(sin(Double(i) * semilla) * 43758.5453)
}

// MARK: - Cinturón textil

struct CinturonView: View {
    let rango: Rango
    var alto: CGFloat = 34
    var brilla = false

    var body: some View {
        Image(rango.cinturon.imagenTela)
            .resizable()
            .scaledToFit()
            .overlay {
                GeometryReader { tela in
                    let ancho = tela.size.width
                    let alto = tela.size.height
                    HStack(spacing: ancho * 0.012) {
                        ForEach(0..<rango.grados, id: \.self) { _ in
                            Rectangle()
                                .fill(Color(white: 0.91))
                                .frame(width: ancho * 0.026)
                        }
                    }
                    .frame(width: ancho * 0.17, height: alto * 0.29)
                    .background {
                        LinearGradient(colors: [rango.cinturon.barra, rango.cinturon.barra.opacity(0.8), .black],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .clipShape(.rect(cornerRadius: 1))
                    .overlay { Rectangle().strokeBorder(.white.opacity(0.16), lineWidth: 0.5) }
                    .rotationEffect(.degrees(23))
                    .position(x: ancho * 0.85, y: alto * 0.75)
                }
            }
            .frame(height: alto)
            .shadow(color: .black.opacity(0.8), radius: 5, y: 4)
            .shadow(color: rango.cinturon.aura.opacity(brilla ? 0.30 : 0), radius: 11)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rango.titulo)
    }
}

// MARK: - Brasas que suben (partículas continuas)

struct Brasas: View {
    var color: Color
    var cantidad: Int = 36
    var velocidad: Double = 1

    var body: some View {
        TimelineView(.animation) { linea in
            let t = linea.date.timeIntervalSinceReferenceDate * velocidad
            Canvas { ctx, size in
                ctx.blendMode = .plusLighter
                let ancho = Double(size.width)
                let largo = Double(size.height)
                for i in 0..<cantidad {
                    let r1 = azar(i, 12.9898)
                    let r2 = azar(i, 78.233)
                    let r3 = azar(i, 39.425)
                    let ciclo = 3.0 + r3 * 4.0
                    let fase = frac(t / ciclo + r1)
                    let x = ancho * r2 + sin(t * 1.3 + Double(i)) * 10
                    let y = largo * (1 - fase)
                    let tam = 1.5 + r3 * 3.5
                    let alfa = sin(fase * Double.pi)
                    ctx.opacity = alfa * 0.35
                    ctx.fill(Path(ellipseIn: CGRect(x: x - tam * 1.5, y: y - tam * 1.5, width: tam * 4, height: tam * 4)),
                             with: .color(color))
                    ctx.opacity = alfa
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: tam, height: tam)), with: .color(color))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Estallido de confeti (una vez, desde `inicio`)

struct Estallido: View {
    var colores: [Color]
    var inicio: Date
    var cantidad: Int = 110

    var body: some View {
        TimelineView(.animation) { linea in
            let t = linea.date.timeIntervalSince(inicio)
            Canvas { ctx, size in
                guard t >= 0, t < 4, !colores.isEmpty else { return }
                let cx = Double(size.width) / 2
                let cy = Double(size.height) * 0.45
                let alfa = max(0, 1 - t / 3.4)
                for i in 0..<cantidad {
                    let angulo = azar(i, 12.9898) * 2 * Double.pi
                    let rapidez = 160 + azar(i, 78.233) * 380
                    let x = cx + cos(angulo) * rapidez * t
                    let y = cy + sin(angulo) * rapidez * t + 300 * t * t
                    var c = ctx
                    c.opacity = alfa
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(t * (4 + azar(i, 39.425) * 6) + Double(i)))
                    let color = colores[i % colores.count]
                    if i % 3 == 0 {
                        c.fill(Path(ellipseIn: CGRect(x: -3, y: -3, width: 6, height: 6)), with: .color(color))
                    } else {
                        c.fill(Path(CGRect(x: -5, y: -2, width: 10, height: 4)), with: .color(color))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Rayos de luz giratorios

struct RayosLuz: View {
    var color: Color
    @State private var giro = false

    var body: some View {
        AngularGradient(
            gradient: Gradient(colors: (0..<28).map { $0 % 2 == 0 ? color.opacity(0.32) : Color.clear }),
            center: .center
        )
        .mask(
            RadialGradient(colors: [Color.white, Color.white.opacity(0.4), Color.clear],
                           center: .center, startRadius: 20, endRadius: 360)
        )
        .frame(width: 900, height: 900)
        .rotationEffect(.degrees(giro ? 360 : 0))
        .onAppear {
            withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) {
                giro = true
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Ondas expansivas

struct OndaExpansiva: View {
    var color: Color
    var activa: Bool

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(color, lineWidth: 4)
                    .scaleEffect(activa ? 4.5 : 0.05)
                    .opacity(activa ? 0 : 0.95)
                    .animation(.easeOut(duration: 1.5).delay(Double(i) * 0.2), value: activa)
            }
        }
        .frame(width: 160, height: 160)
        .allowsHitTesting(false)
    }
}

// MARK: - Ceremonia de ascenso

/// Secuencia: oscuridad → destello y ondas → el cinturón anterior aparece girando en 3D →
/// se transforma en el nuevo (o se pega el grado nuevo) con estallido → rayos, brasas y título.
struct AscensoView: View {
    let rango: Rango
    var vistaPrevia: Bool = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var fase = 0
    @State private var mostrado: Rango
    @State private var destello = 0.0
    @State private var inicioEstallido = Date.distantFuture
    @State private var flota = false

    init(rango: Rango, vistaPrevia: Bool = false) {
        self.rango = rango
        self.vistaPrevia = vistaPrevia
        _mostrado = State(initialValue: Rango(indice: max(0, rango.indice - 1)))
    }

    private var cinturon: Cinturon { rango.cinturon }
    private var esCinturonNuevo: Bool { rango.grados == 0 && rango.indice > 0 }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if reducirMovimiento {
                EscenarioDojo().ignoresSafeArea()
            } else if fase >= 3 {
                RayosLuz(color: cinturon.aura)
                    .transition(.opacity)
                FondoAnimado(color: cinturon == .negro ? Color.red : cinturon.aura)
                    .opacity(0.55)
                    .transition(.opacity)
                Brasas(color: cinturon.aura, cantidad: cinturon == .negro ? 70 : 46)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            if !reducirMovimiento {
                OndaExpansiva(color: cinturon.aura, activa: fase >= 1)
                    .offset(y: -40)
            }

            VStack(spacing: 22) {
                Spacer()

                HStack(spacing: 0) {
                    ForEach(Array(titular.enumerated()), id: \.offset) { i, letra in
                        Text(String(letra))
                            .opacity(fase >= 3 ? 1 : 0)
                            .offset(y: fase >= 3 ? 0 : 18)
                            .animation(reducirMovimiento ? nil : .spring(response: 0.45, dampingFraction: 0.55).delay(Double(i) * 0.06), value: fase)
                    }
                }
                .font(.caption.weight(.heavy))
                .tracking(6)
                .foregroundStyle(cinturon == .negro ? Color(red: 1.0, green: 0.80, blue: 0.30) : Tema.dorado)

                CinturonView(rango: mostrado, alto: 64, brilla: fase >= 3)
                    .padding(.horizontal, 32)
                    .scaleEffect(fase >= 2 ? 1 : 2.6)
                    .blur(radius: fase >= 2 ? 0 : 18)
                    .opacity(fase >= 2 ? 1 : 0)
                    .rotation3DEffect(.degrees(fase >= 2 ? 0 : 100), axis: (x: 0.2, y: 1, z: 0), perspective: 0.6)
                    .offset(y: reducirMovimiento ? 0 : (flota ? -5 : 5))

                Text(rango.titulo)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 24)
                    .scaleEffect(fase >= 3 ? 1 : 0.6)
                    .blur(radius: fase >= 3 ? 0 : 10)
                    .opacity(fase >= 3 ? 1 : 0)
                    .shadow(color: cinturon.aura.opacity(0.8), radius: 12)

                Text(frase)
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .opacity(fase >= 4 ? 1 : 0)
                    .offset(y: fase >= 4 ? 0 : 12)

                if vistaPrevia {
                    Text("Vista previa · no cambia tu rango")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.45))
                        .opacity(fase >= 4 ? 1 : 0)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Text("Oss")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Tema.dorado, in: Capsule())
                        .shadow(color: Tema.dorado.opacity(0.6), radius: 14)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 36)
                .padding(.bottom, 30)
                .opacity(fase >= 4 ? 1 : 0)
                .disabled(fase < 4)
            }

            if !reducirMovimiento {
                Estallido(colores: cinturon.confeti, inicio: inicioEstallido, cantidad: cinturon == .negro ? 160 : 110)
                    .ignoresSafeArea()
            }

            Color.white
                .opacity(destello)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.impact(weight: .heavy), trigger: fase)
        .sensoryFeedback(.success, trigger: inicioEstallido)
        .task { await secuencia() }
    }

    private var titular: String {
        if cinturon == .negro && esCinturonNuevo { return "CINTURÓN NEGRO" }
        return esCinturonNuevo ? "NUEVO CINTURÓN" : "ASCENSO"
    }

    private var frase: String {
        switch cinturon {
        case .blanco: return "Cada grado es una promesa cumplida contigo mismo."
        case .azul: return "Ya no eres principiante. Nadie te lo regaló."
        case .morado: return "Disciplina de verdad: años de días cumplidos."
        case .cafe: return "Casi nadie llega hasta aquí."
        case .negro: return "Ocho años de constancia. Te lo ganaste día a día."
        }
    }

    @MainActor
    private func esperar(_ segundos: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(segundos * 1_000_000_000))
    }

    @MainActor
    private func secuencia() async {
        if reducirMovimiento {
            mostrado = rango
            fase = 4
            return
        }
        await esperar(0.25)
        // 1. Destello y ondas.
        destello = 0.9
        withAnimation(.easeOut(duration: 0.6)) { destello = 0 }
        fase = 1
        await esperar(0.35)
        // 2. Entra el cinturón anterior girando.
        withAnimation(.spring(response: 0.9, dampingFraction: 0.7)) { fase = 2 }
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { flota = true }
        await esperar(1.2)
        // 3. Transformación: grado nuevo o cinturón nuevo, con estallido.
        destello = esCinturonNuevo ? 1 : 0.6
        withAnimation(.easeOut(duration: 0.8)) { destello = 0 }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) {
            mostrado = rango
            fase = 3
        }
        inicioEstallido = Date()
        await esperar(1.0)
        // 4. Frase y botón.
        withAnimation(.easeOut(duration: 0.6)) { fase = 4 }
    }
}
