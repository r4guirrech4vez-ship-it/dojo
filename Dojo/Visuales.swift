import SwiftUI
import SwiftData
import Charts
import CoreLocation

// MARK: - Fondo con luces en movimiento

struct FondoAnimado: View {
    var color: Color = Tema.dorado
    @State private var mover = false
    @ObservedObject private var inc = Inclinacion.shared

    var body: some View {
        ZStack {
            Tema.fondo
            VStack {
                Spacer()
                TatamiPerspectiva(color: color)
                    .frame(height: 420)
                    .offset(x: inc.x * 14)
            }
            BrasasDojo(color: color)
                .offset(x: inc.x * -22, y: inc.y * -12)
            Circle()
                .fill(color.opacity(0.26))
                .frame(width: 340, height: 340)
                .blur(radius: 100)
                .offset(x: mover ? 130 : -130, y: mover ? -300 : -200)
            Circle()
                .fill(Color(red: 0.28, green: 0.36, blue: 0.98).opacity(0.28))
                .frame(width: 380, height: 380)
                .blur(radius: 120)
                .offset(x: mover ? -150 : 110, y: mover ? 300 : 210)
            Circle()
                .fill(Color(red: 0.70, green: 0.30, blue: 0.95).opacity(0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 100)
                .offset(x: mover ? 90 : -60, y: mover ? 40 : -40)
        }
        .ignoresSafeArea()
        .onAppear {
            Inclinacion.shared.empezar()
            withAnimation(.easeInOut(duration: 10).repeatForever(autoreverses: true)) {
                mover = true
            }
        }
        .onDisappear { Inclinacion.shared.parar() }
    }
}

// MARK: - Anillo grande de XP del día

struct AnilloXP: View {
    let xpHoy: Int

    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.scenePhase) private var fase
    @ScaledMetric(relativeTo: .largeTitle) private var tamano: CGFloat = 172
    @State private var celebracion = 0
    @State private var visible = false

    private var avance: Double {
        min(1, Double(max(0, xpHoy)) / Double(Game.metaDiaria))
    }

    private var cumplido: Bool { xpHoy >= Game.metaDiaria }

    var body: some View {
        let lado = min(tamano, 220)
        let arco = Circle().trim(from: 0, to: avance)
        let luz = AngularGradient(stops: [
            .init(color: Tema.luzOro, location: 0),
            .init(color: Color(red: 1, green: 0.69, blue: 0.30), location: 0.30),
            .init(color: Tema.luzOro, location: 0.57),
            .init(color: Tema.dorado, location: 0.80),
            .init(color: Tema.luzOro, location: 1)
        ], center: .center)
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Tema.fondo.opacity(0.78))
                    .blur(radius: 18)
                    .padding(-19)
                Circle()
                    .strokeBorder(Tema.bronce.opacity(0.85), lineWidth: 7)
                    .blur(radius: 11)
                    .padding(-3)
                Circle()
                    .fill(RadialGradient(colors: [Tema.fondo.opacity(0.96), Tema.fondo],
                                         center: .center, startRadius: 10, endRadius: lado / 2))
                Circle().strokeBorder(Tema.dorado.opacity(0.20), lineWidth: 1)
                    .padding(10)
                Circle().strokeBorder(Tema.bronce.opacity(0.56), lineWidth: 2)
                Image("AroXPCinematico")
                    .resizable()
                    .scaledToFit()
                    .frame(width: lado * 1.22, height: lado * 1.22)
                    .opacity(0.30 + avance * 0.62)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                ZStack {
                    arco.stroke(Tema.bronce, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        .blur(radius: 10)
                    arco.stroke(Tema.dorado, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .blur(radius: 4)
                    arco.stroke(luz, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    arco.stroke(Tema.luzOro.opacity(0.9), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                }
                .rotationEffect(.degrees(-90))
                .opacity(avance == 0 ? 0 : 1)

                ReflejoAnilloXP(activo: visible && fase == .active && !reducirMovimiento)

                ParticulasAnillo(avance: avance)
                    .padding(-26)

                ZStack {
                    Capsule().fill(Tema.luzOro).frame(width: 28, height: 1.5)
                    Capsule().fill(Tema.luzOro).frame(width: 1.5, height: 19)
                    Circle().fill(.white).frame(width: 5, height: 5)
                }
                .shadow(color: Tema.dorado, radius: 7)
                .offset(y: -lado / 2)
                .rotationEffect(.degrees(360 * avance))
                .opacity(avance == 0 ? 0 : 1)
                .accessibilityHidden(true)

                if !reducirMovimiento {
                    CelebracionXP(disparo: celebracion)
                }

                VStack(spacing: 2) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Tema.luzOro)
                        .accessibilityHidden(true)
                    Text(Formato.numero(xpHoy))
                        .font(.system(size: lado * 0.35, weight: .bold))
                        .foregroundStyle(Tema.luzOro)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.37)
                        .contentTransition(.numericText())
                    HStack(spacing: 4) {
                        Text("XP de hoy")
                        Image(systemName: "chevron.right").font(.caption2)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    Text("Meta \(Game.metaDiaria)")
                        .font(.caption)
                        .foregroundStyle(Tema.tenue)
                }
                .padding(18)
            }
            .frame(width: lado, height: lado)

            if cumplido {
                Label("Día cumplido", systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Tema.jade)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Tema.fondo, in: Capsule())
            }
        }
        .animation(reducirMovimiento ? nil : .spring(response: 0.65, dampingFraction: 0.79), value: xpHoy)
        .onAppear { visible = true }
        .onDisappear { visible = false }
        .onChange(of: cumplido) { anterior, actual in
            if !anterior && actual && !reducirMovimiento { celebracion += 1 }
        }
        .sensoryFeedback(trigger: xpHoy) { anterior, actual in
            guard actual > anterior else { return nil }
            return anterior < Game.metaDiaria && actual >= Game.metaDiaria ? .success : .impact(weight: .light)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("XP de hoy")
        .accessibilityValue(cumplido
            ? "\(xpHoy) de \(Game.metaDiaria). Día cumplido"
            : "\(xpHoy) de \(Game.metaDiaria)")
    }
}

struct Dato: View {
    let valor: String
    let titulo: String
    let icono: String
    var color: Color = Tema.dorado
    var arte: String? = nil
    var integrado = false

    var body: some View {
        VStack(spacing: 4) {
            if let arte {
                Image(arte)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .shadow(color: Tema.bronce.opacity(0.8), radius: 6, y: 2)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: icono).font(.subheadline).foregroundStyle(color)
            }
            Text(valor)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .cifraAnimada(valor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(titulo).font(.caption2).foregroundStyle(Tema.tenue)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background {
            if arte == nil && !integrado {
                Color.clear.modifier(SuperficieDojo())
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titulo)
        .accessibilityValue(valor)
    }
}

// MARK: - Radar de atributos

struct RadarShape: Shape {
    var valores: [Double]

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let n = valores.count
        guard n > 2 else { return p }
        let centro = CGPoint(x: rect.midX, y: rect.midY)
        let radio = Double(min(rect.width, rect.height)) / 2
        for i in 0..<n {
            let angulo = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(n)
            let v = max(0.05, min(1, valores[i]))
            let punto = CGPoint(x: Double(centro.x) + cos(angulo) * v * radio,
                                y: Double(centro.y) + sin(angulo) * v * radio)
            if i == 0 {
                p.move(to: punto)
            } else {
                p.addLine(to: punto)
            }
        }
        p.closeSubpath()
        return p
    }
}

struct RadarAtributos: View {
    let eventos: [XPEvent]

    private var niveles: [Int] {
        Area.allCases.map { Game.nivel(xp: Game.xp(de: $0, en: eventos)) }
    }

    private var valores: [Double] {
        let tope = Double(max(5, niveles.max() ?? 5))
        return niveles.map { Double($0) / tope }
    }

    private func posicion(_ i: Int, factor: Double, lado: CGFloat) -> CGPoint {
        let n = Double(Area.allCases.count)
        let angulo = -Double.pi / 2 + 2 * Double.pi * Double(i) / n
        let r = Double(lado) / 2 * factor
        return CGPoint(x: Double(lado) / 2 + cos(angulo) * r, y: Double(lado) / 2 + sin(angulo) * r)
    }

    var body: some View {
        let areas = Area.allCases
        GeometryReader { espacio in
            let lado = max(1, min(210, espacio.size.width - 54))
            ZStack {
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { f in
                    RadarShape(valores: Array(repeating: f, count: areas.count))
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                }
                RadarShape(valores: valores)
                    .fill(
                        LinearGradient(colors: [Tema.dorado.opacity(0.55), Color(red: 1.0, green: 0.45, blue: 0.25).opacity(0.35)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                RadarShape(valores: valores)
                    .stroke(Tema.dorado, lineWidth: 2)
                    .shadow(color: Tema.dorado.opacity(0.7), radius: 8)
                ForEach(0..<areas.count, id: \.self) { i in
                    VStack(spacing: 1) {
                        Image(systemName: areas[i].icono)
                            .font(.caption)
                            .foregroundStyle(areas[i].color)
                        Text("\(niveles[i])")
                            .font(.caption2.weight(.bold))
                            .monospacedDigit()
                    }
                    .position(posicion(i, factor: 1.2, lado: lado))
                }
            }
            .frame(width: lado, height: lado)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 256)
    }
}

// MARK: - Mapa de consistencia (últimas 12 semanas)

struct MapaConsistencia: View {
    let porDia: [Date: Int]

    private var dias: [Date] {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        return (0..<84).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: hoy) }
    }

    private func color(_ xp: Int) -> Color {
        if xp >= Game.metaDiaria * 2 { return Color(red: 1.0, green: 0.90, blue: 0.55) }
        if xp >= Game.metaDiaria { return Tema.dorado }
        if xp > 0 { return Tema.dorado.opacity(0.30) }
        return Color.white.opacity(0.07)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { marco in
                let lado = max(1, min(18, (marco.size.width - 55) / 12))
                LazyHGrid(rows: Array(repeating: GridItem(.fixed(lado), spacing: 5), count: 7), spacing: 5) {
                    ForEach(dias, id: \.self) { dia in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(color(porDia[dia] ?? 0))
                            .frame(width: lado, height: lado)
                    }
                }
                .frame(height: 7 * lado + 30)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: 156)

            HStack(spacing: 6) {
                Text("Menos").font(.caption2).foregroundStyle(Tema.tenue)
                ForEach([0, 50, 100, 200], id: \.self) { xp in
                    RoundedRectangle(cornerRadius: 3).fill(color(xp)).frame(width: 12, height: 12)
                }
                Text("Más").font(.caption2).foregroundStyle(Tema.tenue)
                Spacer()
                Text("Dorado = día cumplido").font(.caption2).foregroundStyle(Tema.tenue)
            }
        }
    }
}

// MARK: - Gráfico de XP de los últimos 14 días

struct PuntoXP: Identifiable {
    let fecha: Date
    let xp: Int
    var id: Date { fecha }
}

struct GraficoXP: View {
    let porDia: [Date: Int]

    private var datos: [PuntoXP] {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        return (0..<14).reversed().compactMap { i in
            guard let d = cal.date(byAdding: .day, value: -i, to: hoy) else { return nil }
            return PuntoXP(fecha: d, xp: max(0, porDia[d] ?? 0))
        }
    }

    var body: some View {
        Chart {
            ForEach(datos) { punto in
                BarMark(
                    x: .value("Día", punto.fecha, unit: .day),
                    y: .value("XP", punto.xp)
                )
                .foregroundStyle(punto.xp >= Game.metaDiaria ? Tema.dorado : Tema.dorado.opacity(0.35))
                .cornerRadius(5)
            }
            RuleMark(y: .value("Meta", Game.metaDiaria))
                .foregroundStyle(Color.white.opacity(0.35))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
        }
        .frame(height: 160)
    }
}

// MARK: - Sesión en vivo con cronómetro

struct TarjetaSesion: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @AppStorage("sesionInicio") private var sesionInicio: Double = 0
    @AppStorage("sesionCategoria") private var sesionCategoria: String = CategoriaTiempo.deporte.rawValue
    @AppStorage("sesionLat") private var sesionLat: Double = 999
    @AppStorage("sesionLon") private var sesionLon: Double = 999
    @AppStorage("sesionLugar") private var sesionLugar: String = ""
    @Query private var lugares: [Lugar]

    @State private var terminando = false
    @State private var buscandoInicio = false

    private var tieneGPSInicio: Bool { sesionLat != 999 }

    private var categoria: CategoriaTiempo {
        CategoriaTiempo(rawValue: sesionCategoria) ?? .deporte
    }

    private var activa: Bool { sesionInicio > 0 }

    var body: some View {
        Tarjeta(destacada: activa) {
            if activa {
                enCurso.transition(transicion)
            } else {
                inicio.transition(transicion)
            }
        }
        .animation(reducirMovimiento ? nil : .smooth(duration: 0.27), value: activa)
    }

    private var transicion: AnyTransition {
        reducirMovimiento ? .identity : .opacity
    }

    private var inicio: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Sesión en vivo", systemImage: "stopwatch")
                    .font(.headline)
                    .foregroundStyle(Tema.luzOro)
                Spacer()
                Text("XP completa · con GPS")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Tema.jade)
            }
            HStack(spacing: 10) {
                Menu {
                    ForEach(CategoriaTiempo.allCases) { c in
                        Button {
                            sesionCategoria = c.rawValue
                        } label: {
                            Label(c.nombre, systemImage: c.icono)
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: categoria.icono).foregroundStyle(categoria.color)
                        Text(categoria.nombre).foregroundStyle(.white)
                        Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(Tema.tenue)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                }
                Spacer()
                Button(action: iniciar) {
                    Label("Iniciar", systemImage: "play.fill")
                }
                .buttonStyle(BotonPrincipalDojo())
            }
        }
    }

    private var enCurso: some View {
        let inicio = Date(timeIntervalSince1970: sesionInicio)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                IndicadorSesion()
                Text("En curso").font(.footnote.weight(.semibold)).foregroundStyle(Tema.jade)
                Spacer(minLength: 4)
                Label(categoria.nombre, systemImage: categoria.icono)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(categoria.color)
            }

            HStack(spacing: 11) {
                EsferaSesion(inicio: inicio)
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(inicio, style: .timer)
                        .font(.system(.largeTitle, design: .monospaced).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Tema.luzOro)
                        .lineLimit(1)
                        .minimumScaleFactor(0.60)
                    Text("\(categoria.xpPorHora) XP/h")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Tema.tenue)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10)
            .background(Tema.fondo.opacity(0.7), in: RoundedRectangle(cornerRadius: 13))
            .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(Tema.dorado.opacity(0.19)) }

            HStack(spacing: 6) {
                if buscandoInicio {
                    ProgressView().controlSize(.mini)
                    Text("Buscando ubicación de inicio…")
                } else if tieneGPSInicio {
                    Image(systemName: "location.fill").foregroundStyle(Tema.jade)
                    Text(sesionLugar.isEmpty ? "Inicio registrado con GPS" : "Inicio en \(sesionLugar)")
                } else {
                    Image(systemName: "location.slash.fill").foregroundStyle(.orange)
                    Text("Sin GPS de inicio: no contará como comprobada")
                }
            }
            .font(.caption)
            .foregroundStyle(Tema.tenue)

            HStack(spacing: 10) {
                Button("Descartar") { Sesion.descartar() }
                    .buttonStyle(PresionDojo())
                    .font(.subheadline)
                    .foregroundStyle(Tema.tenue)
                    .frame(minHeight: 44)
                Spacer(minLength: 0)
                Button(action: terminar) {
                    Label(terminando ? "Guardando…" : "Terminar", systemImage: "stop.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 36)
                }
                .tint(.red)
                .buttonStyle(.borderedProminent)
                .disabled(terminando)
            }
        }
    }

    private func iniciar() {
        Sesion.iniciar(categoria)
        buscandoInicio = true
        Task { @MainActor in
            if let u = await Ubicador.shared.ubicacionActual() {
                sesionLat = u.coordinate.latitude
                sesionLon = u.coordinate.longitude
                sesionLugar = Lugares.nombre(para: u, en: lugares)
            }
            buscandoInicio = false
        }
    }

    private func terminar() {
        terminando = true
        Task { @MainActor in
            let fin = await Ubicador.shared.ubicacionActual()
            Sesion.terminar(latFin: fin?.coordinate.latitude, lonFin: fin?.coordinate.longitude,
                            lugarFin: fin.map { Lugares.nombre(para: $0, en: lugares) } ?? "", en: context)
            terminando = false
        }
    }
}
