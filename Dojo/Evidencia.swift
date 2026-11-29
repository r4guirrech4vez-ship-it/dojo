import SwiftUI
import SwiftData
import UIKit
import CoreLocation

// MARK: - Cámara (solo en el momento, nunca galería)

struct CamaraView: UIViewControllerRepresentable {
    var alTomar: (UIImage) -> Void
    var alCerrar: () -> Void

    func makeCoordinator() -> Coordinador { Coordinador(alTomar: alTomar, alCerrar: alCerrar) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinador: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let alTomar: (UIImage) -> Void
        let alCerrar: () -> Void

        init(alTomar: @escaping (UIImage) -> Void, alCerrar: @escaping () -> Void) {
            self.alTomar = alTomar
            self.alCerrar = alCerrar
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let imagen = info[.originalImage] as? UIImage {
                alTomar(imagen)
            }
            alCerrar()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            alCerrar()
        }
    }
}

extension UIImage {
    /// Reduce la foto (lado mayor 1280 px) y la comprime para no llenar el teléfono.
    func evidenciaJPEG(lado: CGFloat = 1280) -> Data? {
        let mayor = max(size.width, size.height)
        let escala = mayor > 0 ? min(1, lado / mayor) : 1
        let nuevo = CGSize(width: size.width * escala, height: size.height * escala)
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        let imagen = UIGraphicsImageRenderer(size: nuevo, format: formato).image { _ in
            draw(in: CGRect(origin: .zero, size: nuevo))
        }
        return imagen.jpegData(compressionQuality: 0.6)
    }
}

// MARK: - Ubicación GPS (una lectura cada vez que se pide)

@MainActor
final class Ubicador: NSObject, CLLocationManagerDelegate {
    static let shared = Ubicador()

    private let manager = CLLocationManager()
    private var esperando: [CheckedContinuation<CLLocation?, Never>] = []
    private var ronda = 0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    var permitido: Bool {
        let estado = manager.authorizationStatus
        return estado == .authorizedWhenInUse || estado == .authorizedAlways
    }

    func pedirPermiso() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    /// Devuelve la ubicación actual, o nil si no hay permiso o no responde en 10 segundos.
    func ubicacionActual() async -> CLLocation? {
        let estado = manager.authorizationStatus
        if estado == .denied || estado == .restricted { return nil }
        ronda += 1
        let mia = ronda
        return await withCheckedContinuation { (continuacion: CheckedContinuation<CLLocation?, Never>) in
            esperando.append(continuacion)
            if estado == .notDetermined {
                manager.requestWhenInUseAuthorization()
            } else {
                manager.requestLocation()
            }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                if self.ronda == mia { self.responder(nil) }
            }
        }
    }

    private func responder(_ ubicacion: CLLocation?) {
        let pendientes = esperando
        esperando = []
        for c in pendientes { c.resume(returning: ubicacion) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let ultima = locations.last
        Task { @MainActor in self.responder(ultima) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.responder(nil) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let estado = manager.authorizationStatus
        Task { @MainActor in
            guard !self.esperando.isEmpty else { return }
            if estado == .authorizedWhenInUse || estado == .authorizedAlways {
                self.manager.requestLocation()
            } else if estado == .denied || estado == .restricted {
                self.responder(nil)
            }
        }
    }
}

enum Lugares {
    /// Nombre del lugar guardado más cercano que contenga la ubicación, o "" si no hay ninguno.
    static func nombre(para ubicacion: CLLocation, en lugares: [Lugar]) -> String {
        var mejor: (nombre: String, distancia: Double)?
        for l in lugares {
            let d = ubicacion.distance(from: CLLocation(latitude: l.latitud, longitude: l.longitud))
            if d <= l.radio, d < (mejor?.distancia ?? Double.greatestFiniteMagnitude) {
                mejor = (l.nombre, d)
            }
        }
        return mejor?.nombre ?? ""
    }
}

// MARK: - Completar tarea con evidencia

struct CompletarTareaView: View {
    let tarea: TaskItem

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var lugares: [Lugar]

    @State private var foto: UIImage?
    @State private var mostrarCamara = false
    @State private var guardando = false
    @State private var errorPrueba: String?

    private var camaraDisponible: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }
    private var planificada: Bool { tarea.planificada() }
    private var privadaPrimero: Bool { tarea.pruebaInicio != nil || PruebaPrivada.parece(tarea.title) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(tarea.title, systemImage: tarea.area.icono)
                                .font(.headline)
                                .foregroundStyle(tarea.area.color)
                            Text(planificada
                                 ? "La planificaste con anticipación: con foto vale el 100%."
                                 : "La creaste hoy: con foto vale el 50%. Planifícala el día anterior para ganar el 100%.")
                                .font(.subheadline)
                                .foregroundStyle(Tema.tenue)
                        }
                    }

                    if privadaPrimero { seccionPrivada }

                    if let foto {
                        Image(uiImage: foto)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 280)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(alignment: .topTrailing) {
                                Label("Tomada ahora", systemImage: "checkmark.seal.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(8)
                                    .background(.ultraThinMaterial, in: Capsule())
                                    .padding(10)
                            }
                    }

                    Button {
                        mostrarCamara = true
                    } label: {
                        Label(foto == nil ? "Tomar foto ahora" : "Repetir foto", systemImage: "camera.fill")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Tema.dorado, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!camaraDisponible || guardando)

                    Text(camaraDisponible
                         ? "Solo se acepta una foto tomada en este momento, nunca de la galería."
                         : "Este equipo no tiene cámara disponible.")
                        .font(.caption)
                        .foregroundStyle(Tema.tenue)
                        .multilineTextAlignment(.center)

                    Button {
                        completar(conFoto: true)
                    } label: {
                        Text("Completar con foto · +\(Game.xpTarea(tarea, conFoto: true)) XP")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green.opacity(foto == nil ? 0.25 : 0.8), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(foto == nil || guardando)

                    if !privadaPrimero { seccionPrivada }

                    Button {
                        completar(conFoto: false)
                    } label: {
                        Text("Completar sin foto · +\(Game.xpTarea(tarea, conFoto: false)) XP (25%, no cuenta para el examen)")
                            .font(.footnote)
                            .foregroundStyle(Tema.tenue)
                            .multilineTextAlignment(.center)
                    }
                    .buttonStyle(.plain)
                    .disabled(guardando)

                    if guardando {
                        ProgressView("Guardando evidencia y ubicación…")
                            .tint(Tema.dorado)
                    }
                }
                .padding(16)
            }
            .background(FondoAnimado())
            .navigationTitle("Completar tarea")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $mostrarCamara) {
                CamaraView(alTomar: { foto = $0 }, alCerrar: { mostrarCamara = false })
                    .ignoresSafeArea()
            }
            .alert("La prueba no se pudo validar", isPresented: Binding(get: { errorPrueba != nil }, set: { if !$0 { errorPrueba = nil } })) {
                Button("Seguir con el cronómetro", role: .cancel) { errorPrueba = nil }
                Button("Completar sin prueba (25%)") {
                    errorPrueba = nil
                    tarea.pruebaInicio = nil
                    completar(conFoto: false)
                }
            } message: {
                Text(errorPrueba ?? "")
            }
        }
    }

    private var seccionPrivada: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 10) {
                Label("Prueba privada, sin foto", systemImage: "lock.shield.fill")
                    .font(.headline)
                    .foregroundStyle(.green)
                if let inicio = tarea.pruebaInicio {
                    HStack(alignment: .firstTextBaseline) {
                        Text("En curso").foregroundStyle(Tema.tenue)
                        Spacer()
                        Text(inicio, style: .timer)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                    Label(tarea.pruebaLat == nil ? "Buscando GPS de inicio…" : "GPS de inicio guardado",
                          systemImage: tarea.pruebaLat == nil ? "location.slash.fill" : "location.fill")
                        .font(.caption)
                        .foregroundStyle(tarea.pruebaLat == nil ? Color.orange : Color.green)
                    Button(action: terminarPrueba) {
                        Text("Terminar y completar · +\(Game.xpTarea(tarea, conFoto: true)) XP")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green.opacity(0.8), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(guardando)
                    Button("Cancelar el cronómetro", role: .destructive) {
                        tarea.pruebaInicio = nil
                        tarea.pruebaLat = nil
                        tarea.pruebaLon = nil
                        try? context.save()
                    }
                    .font(.footnote)
                } else {
                    Text("Para tareas donde no corresponde una foto, como bañar a tu hija. Toca Empezar al partir y Terminar al final, en el mismo lugar. Dojo guarda la hora y el GPS de ambos momentos; si duró al menos \(PruebaPrivada.minimo) minutos y no te moviste del lugar, vale igual que una foto. Puedes cerrar esta pantalla mientras tanto.")
                        .font(.footnote)
                        .foregroundStyle(Tema.tenue)
                    Button(action: empezarPrueba) {
                        Label("Empezar ahora", systemImage: "stopwatch.fill")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.green, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(guardando)
                }
            }
        }
    }

    private func empezarPrueba() {
        tarea.pruebaInicio = Date()
        tarea.pruebaLat = nil
        tarea.pruebaLon = nil
        try? context.save()
        Task { @MainActor in
            if let u = await Ubicador.shared.ubicacionActual() {
                tarea.pruebaLat = u.coordinate.latitude
                tarea.pruebaLon = u.coordinate.longitude
                try? context.save()
            }
        }
    }

    private func terminarPrueba() {
        guard let inicio = tarea.pruebaInicio else { return }
        let minutos = Int(Date().timeIntervalSince(inicio) / 60)
        if minutos < PruebaPrivada.minimo {
            errorPrueba = "Lleva \(minutos) min. El mínimo para que cuente como comprobada es \(PruebaPrivada.minimo) min."
            return
        }
        guardando = true
        Task { @MainActor in
            let fin = await Ubicador.shared.ubicacionActual()
            guardando = false
            guard let lat = tarea.pruebaLat, let lon = tarea.pruebaLon, let fin else {
                errorPrueba = "Falta el GPS de inicio o de término. Revisa que Dojo tenga permiso de ubicación."
                return
            }
            let distancia = fin.distance(from: CLLocation(latitude: lat, longitude: lon))
            if distancia > PruebaPrivada.distanciaMaxima {
                errorPrueba = "Terminaste a \(Int(distancia)) m de donde empezaste. Para que cuente, empieza y termina en el mismo lugar."
                return
            }
            Game.completar(tarea, latitud: fin.coordinate.latitude, longitud: fin.coordinate.longitude,
                           lugar: Lugares.nombre(para: fin, en: lugares), minutosPrueba: minutos, en: context)
            tarea.pruebaInicio = nil
            try? context.save()
            dismiss()
        }
    }

    private func completar(conFoto: Bool) {
        guardando = true
        let datos = conFoto ? foto?.evidenciaJPEG() : nil
        Task { @MainActor in
            let ubicacion = await Ubicador.shared.ubicacionActual()
            let nombre = ubicacion.map { Lugares.nombre(para: $0, en: lugares) } ?? ""
            Game.completar(tarea, foto: datos,
                           latitud: ubicacion?.coordinate.latitude,
                           longitud: ubicacion?.coordinate.longitude,
                           lugar: nombre, en: context)
            dismiss()
        }
    }
}

// MARK: - Detalle de una tarea completada o anulada

struct DetalleTareaView: View {
    let tarea: TaskItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let datos = tarea.foto, let imagen = UIImage(data: datos) {
                        Image(uiImage: imagen)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    } else if tarea.pruebaMinutos > 0 {
                        Tarjeta {
                            Label("Prueba privada: \(tarea.pruebaMinutos) min cronometrados, con GPS al empezar y al terminar en el mismo lugar.",
                                  systemImage: "lock.shield.fill")
                                .foregroundStyle(.green)
                        }
                    } else {
                        Tarjeta {
                            Label("Sin foto de evidencia", systemImage: "camera.metering.unknown")
                                .foregroundStyle(Tema.tenue)
                        }
                    }
                    Tarjeta {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(tarea.title).font(.headline)
                            fila("Creada", tarea.createdAt.formatted(date: .abbreviated, time: .shortened))
                            if let fecha = tarea.completedAt {
                                fila("Completada", fecha.formatted(date: .abbreviated, time: .shortened))
                            }
                            fila("XP otorgada", "\(tarea.xpOtorgada)")
                            if tarea.latitud != nil {
                                fila("Ubicación", tarea.lugar.isEmpty ? "Registrada (sin lugar guardado)" : tarea.lugar)
                            } else {
                                fila("Ubicación", "No registrada")
                            }
                            if tarea.anulada {
                                fila("Anulada", tarea.motivoAnulacion)
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(FondoAnimado())
            .navigationTitle("Evidencia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private func fila(_ titulo: String, _ valor: String) -> some View {
        HStack(alignment: .top) {
            Text(titulo).foregroundStyle(Tema.tenue)
            Spacer()
            Text(valor).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

// MARK: - Lugares guardados

struct LugaresView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Lugar.createdAt) private var lugares: [Lugar]

    @State private var pidiendoNombre = false
    @State private var nombre = ""
    @State private var buscando = false
    @State private var aviso: String?

    var body: some View {
        List {
            Section {
                Button {
                    nombre = ""
                    pidiendoNombre = true
                } label: {
                    Label("Guardar dónde estoy ahora", systemImage: "location.fill")
                }
                .disabled(buscando)
                if buscando {
                    ProgressView("Buscando tu ubicación…")
                }
                if let aviso {
                    Text(aviso).font(.footnote).foregroundStyle(Tema.tenue)
                }
            } footer: {
                Text("Guarda tu casa, la academia y la oficina estando físicamente ahí. Las sesiones cronometradas se marcan con el lugar donde empezaron y terminaron.")
            }
            .listRowBackground(Tema.tarjeta)

            Section("Mis lugares") {
                if lugares.isEmpty {
                    Text("Aún no guardas lugares.").foregroundStyle(Tema.tenue)
                }
                ForEach(lugares) { l in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l.nombre)
                        Text(String(format: "%.5f, %.5f · radio %.0f m", l.latitud, l.longitud, l.radio))
                            .font(.caption)
                            .foregroundStyle(Tema.tenue)
                    }
                }
                .onDelete { indices in
                    for i in indices { context.delete(lugares[i]) }
                    try? context.save()
                }
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Lugares")
        .alert("Nombre del lugar", isPresented: $pidiendoNombre) {
            TextField("Ej: Academia", text: $nombre)
            Button("Cancelar", role: .cancel) {}
            Button("Guardar") { guardar() }
        } message: {
            Text("Se guarda la ubicación donde estás en este momento.")
        }
    }

    private func guardar() {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        buscando = true
        aviso = nil
        Task { @MainActor in
            if let u = await Ubicador.shared.ubicacionActual() {
                context.insert(Lugar(nombre: limpio, latitud: u.coordinate.latitude, longitud: u.coordinate.longitude))
                try? context.save()
                aviso = "Guardado: \(limpio)."
            } else {
                aviso = "No se pudo obtener tu ubicación. Revisa que Dojo tenga permiso de ubicación en Ajustes."
            }
            buscando = false
        }
    }
}


/// Reglas de la prueba privada (para tareas donde una foto no corresponde).
enum PruebaPrivada {
    static let minimo = 5
    static let distanciaMaxima: Double = 200

    private static let claves = ["banar", "bana", "ducha", "hija", "hijo", "guagua", "bebe", "unas", "secar", "panal", "mudar",
                                 "vestir", "acostar", "dormir", "intimo", "medico", "terapia", "psicologo"]

    static func parece(_ titulo: String) -> Bool {
        let p = Sugerencias.normalizar(titulo).split(whereSeparator: { !$0.isLetter }).map(String.init)
        return p.contains { w in claves.contains { w.hasPrefix($0) } }
    }
}
