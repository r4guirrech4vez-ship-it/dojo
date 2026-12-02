import SwiftUI
import AVFoundation
import Vision
import SwiftData

// MARK: - Progresión por ejercicio (sobrecarga progresiva)

struct Marca: Codable {
    let fecha: Date
    let reps: Int
    let kg: Double

    var texto: String {
        let k = kg > 0 ? " · \(kg.formatted(.number.precision(.fractionLength(0...1)))) kg" : ""
        return "\(reps) reps\(k)"
    }
}

enum Progresion {
    private static let clave = "marcasEjercicios"

    static func todas() -> [String: [Marca]] {
        guard let d = UserDefaults.standard.data(forKey: clave),
              let m = try? JSONDecoder().decode([String: [Marca]].self, from: d) else { return [:] }
        return m
    }

    static func ultima(_ nombre: String) -> Marca? { todas()[nombre]?.last }

    static func guardar(_ nombre: String, reps: Int, kg: Double) {
        var m = todas()
        m[nombre, default: []].append(Marca(fecha: Date(), reps: reps, kg: kg))
        if let n = m[nombre]?.count, n > 50 { m[nombre]?.removeFirst(n - 50) }
        if let d = try? JSONEncoder().encode(m) { UserDefaults.standard.set(d, forKey: clave) }
    }

    /// Regla simple: con peso, al llegar a 12 reps sube 2,5 kg; si no, una rep más.
    static func sugerencia(_ nombre: String) -> String {
        guard let u = ultima(nombre) else { return "" }
        if u.kg > 0 && u.reps >= 12 {
            return "Hoy: \((u.kg + 2.5).formatted(.number.precision(.fractionLength(0...1)))) kg a 8 reps."
        }
        return "Hoy: \(u.reps + 1) reps\(u.kg > 0 ? " con \(u.kg.formatted(.number.precision(.fractionLength(0...1)))) kg" : "")."
    }
}

// MARK: - Contador de repeticiones con la cámara (reconocimiento de postura, en el teléfono)

enum TipoConteo {
    case sentadilla, flexion

    static func para(_ e: Ejercicio) -> TipoConteo? {
        let n = Sugerencias.normalizar(e.nombre)
        if n.contains("sentadilla") && !n.contains("isometrica") && !n.contains("sostenida") { return .sentadilla }
        if n.contains("flexion") { return .flexion }
        return nil
    }

    var nombre: String { self == .sentadilla ? "sentadillas" : "flexiones" }
    var ayuda: String {
        self == .sentadilla
            ? "Apoya el teléfono a 2 o 3 metros, de lado, que se vea todo tu cuerpo."
            : "Apoya el teléfono en el suelo, de lado, a 1,5 metros, que se vea de la cabeza a los pies."
    }
}

final class ContadorCamara: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    @Published var reps = 0
    @Published var veoCuerpo = false
    @Published var abajo = false

    let sesion = AVCaptureSession()
    private let cola = DispatchQueue(label: "dojo.contador")
    private var tipo: TipoConteo = .sentadilla
    private var estadoAbajo = false
    private var cuadro = 0

    func empezar(_ t: TipoConteo) {
        tipo = t
        cola.async { [weak self] in
            guard let self else { return }
            self.sesion.beginConfiguration()
            self.sesion.sessionPreset = .high
            if let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
               let entrada = try? AVCaptureDeviceInput(device: cam), self.sesion.canAddInput(entrada) {
                self.sesion.addInput(entrada)
            }
            let salida = AVCaptureVideoDataOutput()
            salida.alwaysDiscardsLateVideoFrames = true
            salida.setSampleBufferDelegate(self, queue: self.cola)
            if self.sesion.canAddOutput(salida) { self.sesion.addOutput(salida) }
            self.sesion.commitConfiguration()
            self.sesion.startRunning()
        }
    }

    func parar() {
        cola.async { [weak self] in self?.sesion.stopRunning() }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        cuadro += 1
        guard cuadro % 3 == 0, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ancho = Double(CVPixelBufferGetWidth(buffer)), alto = Double(CVPixelBufferGetHeight(buffer))
        let pedido = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .leftMirrored)
        try? handler.perform([pedido])
        guard let obs = pedido.results?.first, let puntos = try? obs.recognizedPoints(.all) else {
            DispatchQueue.main.async { self.veoCuerpo = false }
            return
        }
        // La imagen va rotada: el ancho del búfer es el alto de la foto.
        func p(_ n: VNHumanBodyPoseObservation.JointName) -> CGPoint? {
            guard let x = puntos[n], x.confidence > 0.3 else { return nil }
            return CGPoint(x: x.location.x * alto, y: x.location.y * ancho)
        }
        func angulo(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Double {
            let v1 = CGVector(dx: a.x - b.x, dy: a.y - b.y), v2 = CGVector(dx: c.x - b.x, dy: c.y - b.y)
            let coseno = Double((v1.dx * v2.dx + v1.dy * v2.dy) / max(0.001, hypot(v1.dx, v1.dy) * hypot(v2.dx, v2.dy)))
            let r: Double = Foundation.acos(Swift.max(-1.0, Swift.min(1.0, coseno)))
            return r * 180 / Double.pi
        }
        var medida: Double?
        switch tipo {
        case .sentadilla:
            for lado in [(VNHumanBodyPoseObservation.JointName.leftHip, VNHumanBodyPoseObservation.JointName.leftKnee, VNHumanBodyPoseObservation.JointName.leftAnkle),
                         (.rightHip, .rightKnee, .rightAnkle)] {
                if let a = p(lado.0), let b = p(lado.1), let c = p(lado.2) { medida = angulo(a, b, c); break }
            }
        case .flexion:
            for lado in [(VNHumanBodyPoseObservation.JointName.leftShoulder, VNHumanBodyPoseObservation.JointName.leftElbow, VNHumanBodyPoseObservation.JointName.leftWrist),
                         (.rightShoulder, .rightElbow, .rightWrist)] {
                if let a = p(lado.0), let b = p(lado.1), let c = p(lado.2) { medida = angulo(a, b, c); break }
            }
        }
        guard let m = medida else {
            DispatchQueue.main.async { self.veoCuerpo = false }
            return
        }
        let bajo = tipo == .sentadilla ? 105.0 : 95.0
        let alto2 = tipo == .sentadilla ? 155.0 : 150.0
        var sumar = false
        if !estadoAbajo && m < bajo { estadoAbajo = true }
        if estadoAbajo && m > alto2 { estadoAbajo = false; sumar = true }
        let ab = estadoAbajo
        DispatchQueue.main.async {
            self.veoCuerpo = true
            self.abajo = ab
            if sumar { self.reps += 1 }
        }
    }
}

struct VistaCamara: UIViewRepresentable {
    let sesion: AVCaptureSession

    final class Vista: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var capa: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> Vista {
        let v = Vista()
        v.capa.session = sesion
        v.capa.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: Vista, context: Context) {}
}

struct ContadorRepsView: View {
    let ejercicio: Ejercicio
    let tipo: TipoConteo
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @StateObject private var contador = ContadorCamara()

    var body: some View {
        ZStack {
            VistaCamara(sesion: contador.sesion).ignoresSafeArea()
            LinearGradient(colors: [.black.opacity(0.6), .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack {
                Text(tipo.ayuda).font(.footnote).multilineTextAlignment(.center).padding(.top, 20).padding(.horizontal)
                Label(contador.veoCuerpo ? (contador.abajo ? "Abajo… ¡sube!" : "Te veo") : "No te veo entero",
                      systemImage: contador.veoCuerpo ? "figure.stand" : "eye.slash")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(contador.veoCuerpo ? Color.green : Color.orange)
                Spacer()
                Text("\(contador.reps)")
                    .font(.system(size: 120, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.spring, value: contador.reps)
                Text(tipo.nombre).font(.title3.weight(.semibold))
                Spacer()
                HStack(spacing: 12) {
                    Button("Cancelar") { dismiss() }
                        .buttonStyle(.bordered)
                    Button {
                        guardar()
                    } label: {
                        Label("Guardar \(contador.reps)", systemImage: "checkmark.seal.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(contador.reps == 0)
                }
                .padding()
            }
            .foregroundStyle(.white)
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: contador.reps)
        .onAppear { contador.empezar(tipo) }
        .onDisappear { contador.parar() }
    }

    private func guardar() {
        let n = contador.reps
        Progresion.guardar(ejercicio.nombre, reps: n, kg: 0)
        context.insert(XPEvent(amount: min(30, max(1, n / 2)), area: .salud,
                               reason: "Contadas con la cámara: \(n) \(tipo.nombre)", evidencia: .comprobada))
        try? context.save()
        dismiss()
    }
}
