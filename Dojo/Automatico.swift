import SwiftUI
import SwiftData
import CoreLocation
import HealthKit
import UserNotifications
#if canImport(ActivityKit)
import ActivityKit
#endif

// MARK: - Sesión del cronómetro (compartida por la tarjeta, Siri y los lugares automáticos)

enum Sesion {
    private static var d: UserDefaults { .standard }

    static var activa: Bool { d.double(forKey: "sesionInicio") > 0 }
    static var categoria: CategoriaTiempo { CategoriaTiempo(rawValue: d.string(forKey: "sesionCategoria") ?? "") ?? .deporte }
    static var inicio: Date { Date(timeIntervalSince1970: d.double(forKey: "sesionInicio")) }
    static var lugarAuto: String { d.string(forKey: "sesionLugarAuto") ?? "" }

    /// Empieza el cronómetro. Si viene de un lugar automático, el GPS de inicio es el del lugar.
    @MainActor
    static func iniciar(_ c: CategoriaTiempo, lat: Double? = nil, lon: Double? = nil, lugar: String = "", auto: Bool = false) {
        d.set(Date().timeIntervalSince1970, forKey: "sesionInicio")
        d.set(c.rawValue, forKey: "sesionCategoria")
        d.set(lat ?? 999, forKey: "sesionLat")
        d.set(lon ?? 999, forKey: "sesionLon")
        d.set(lugar, forKey: "sesionLugar")
        d.set(auto ? lugar : "", forKey: "sesionLugarAuto")
        ActividadVivo.empezar(c, lugar: lugar)
    }

    /// Termina y registra. Devuelve los minutos registrados.
    @MainActor @discardableResult
    static func terminar(latFin: Double?, lonFin: Double?, lugarFin: String, en context: ModelContext) -> Int {
        guard activa else { return 0 }
        let inicioMedido = inicio
        let fecha = Date()
        let minutos = min(960, max(1, Int(fecha.timeIntervalSince(inicioMedido) / 60)))
        let lat = d.double(forKey: "sesionLat"), lon = d.double(forKey: "sesionLon")
        Game.registrarTiempo(categoria, minutos: minutos, nota: lugarAuto.isEmpty ? "Cronometrado" : "Automático en \(lugarAuto)",
                             fecha: fecha, comprobado: true,
                             latInicio: lat == 999 ? nil : lat, lonInicio: lon == 999 ? nil : lon,
                             lugarInicio: d.string(forKey: "sesionLugar") ?? "",
                             latFin: latFin, lonFin: lonFin, lugarFin: lugarFin,
                             inicioMedido: inicioMedido, en: context)
        descartar()
        return minutos
    }

    static func descartar() {
        d.set(0, forKey: "sesionInicio")
        d.set(999, forKey: "sesionLat")
        d.set(999, forKey: "sesionLon")
        d.set("", forKey: "sesionLugar")
        d.set("", forKey: "sesionLugarAuto")
        Task { @MainActor in ActividadVivo.terminar() }
    }
}

// MARK: - Actividad en vivo (Isla Dinámica)

enum ActividadVivo {
    @MainActor
    static func empezar(_ c: CategoriaTiempo, lugar: String) {
        #if canImport(ActivityKit)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        terminar()
        let atr = SesionAtributos(categoria: c.nombre, icono: c.icono, xpPorHora: c.xpPorHora)
        let estado = SesionAtributos.ContentState(inicio: Sesion.inicio, lugar: lugar)
        _ = try? Activity.request(attributes: atr, content: .init(state: estado, staleDate: nil))
        #endif
    }

    @MainActor
    static func terminar() {
        #if canImport(ActivityKit)
        for a in Activity<SesionAtributos>.activities {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
        #endif
    }
}

// MARK: - Lugares automáticos (llegar = empieza, salir = se registra)

@MainActor
final class LugaresAuto: NSObject, CLLocationManagerDelegate {
    static let shared = LugaresAuto()
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
    }

    /// Vigila los lugares que tienen categoría automática (máximo 20, límite de iOS).
    func actualizar() {
        let lugares = ((try? DataStore.container.mainContext.fetch(FetchDescriptor<Lugar>())) ?? []).filter { !$0.categoriaAuto.isEmpty }
        for r in manager.monitoredRegions { manager.stopMonitoring(for: r) }
        guard !lugares.isEmpty else { return }
        if manager.authorizationStatus != .authorizedAlways { manager.requestAlwaysAuthorization() }
        for l in lugares.prefix(20) {
            let r = CLCircularRegion(center: CLLocationCoordinate2D(latitude: l.latitud, longitude: l.longitud),
                                     radius: max(100, min(l.radio, 500)), identifier: l.nombre)
            r.notifyOnEntry = true
            r.notifyOnExit = true
            manager.startMonitoring(for: r)
        }
    }

    private func lugar(_ nombre: String) -> Lugar? {
        ((try? DataStore.container.mainContext.fetch(FetchDescriptor<Lugar>())) ?? []).first { $0.nombre == nombre }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        let id = region.identifier
        Task { @MainActor in
            guard !Sesion.activa, let l = self.lugar(id), let c = CategoriaTiempo(rawValue: l.categoriaAuto) else { return }
            Sesion.iniciar(c, lat: l.latitud, lon: l.longitud, lugar: l.nombre, auto: true)
            Avisar.ahora("Llegaste a \(l.nombre)", "Empezó el cronómetro de \(c.nombre). Se registra solo al salir.")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        let id = region.identifier
        Task { @MainActor in
            guard Sesion.activa, Sesion.lugarAuto == id, let l = self.lugar(id) else { return }
            let c = Sesion.categoria
            let m = Sesion.terminar(latFin: l.latitud, lonFin: l.longitud, lugarFin: l.nombre, en: DataStore.container.mainContext)
            Avisar.ahora("Saliste de \(l.nombre)", "Registré \(Formato.duracion(m)) de \(c.nombre) con evidencia de lugar.")
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {}
}

enum Avisar {
    static func ahora(_ titulo: String, _ cuerpo: String) {
        let c = UNMutableNotificationContent()
        c.title = titulo
        c.body = cuerpo
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }
}

// MARK: - Salud: sueño y entrenamientos

enum Salud {
    static let store = HKHealthStore()
    static var disponible: Bool { HKHealthStore.isHealthDataAvailable() }
    static var activo: Bool {
        get { UserDefaults.standard.bool(forKey: "saludActivo") }
        set { UserDefaults.standard.set(newValue, forKey: "saludActivo") }
    }

    static func pedirPermiso() async -> Bool {
        guard disponible else { return false }
        let tipos: Set<HKObjectType> = [HKCategoryType(.sleepAnalysis), HKObjectType.workoutType()]
        do {
            try await store.requestAuthorization(toShare: [], read: tipos)
            activo = true
            return true
        } catch { return false }
    }

    /// Importa el sueño y los entrenamientos nuevos desde la última vez (máximo 3 días hacia atrás).
    @MainActor
    static func importar(en context: ModelContext) async {
        guard disponible, activo else { return }
        let d = UserDefaults.standard
        let tope = Date().addingTimeInterval(-3 * 86_400)
        let desde = max(tope, Date(timeIntervalSince1970: d.double(forKey: "saludHasta")))
        let ahora = Date()
        let pred = HKQuery.predicateForSamples(withStart: desde, end: ahora, options: .strictEndDate)

        // Sueño: se juntan los tramos dormidos y se parten a medianoche.
        let dormido: Set<Int> = [HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                                 HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                                 HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                                 HKCategoryValueSleepAnalysis.asleepREM.rawValue]
        let sueno = (try? await HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: pred)],
                                                         sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)) ?? []
        var tramos: [(Date, Date)] = []
        for s in sueno where dormido.contains(s.value) {
            if let ultimo = tramos.last, s.startDate <= ultimo.1.addingTimeInterval(60) {
                tramos[tramos.count - 1].1 = max(ultimo.1, s.endDate)
            } else {
                tramos.append((s.startDate, s.endDate))
            }
        }
        let cal = Calendar.current
        for t in tramos {
            var ini = t.0
            while ini < t.1 {
                let medianoche = cal.startOfDay(for: ini.addingTimeInterval(86_400))
                let fin = min(t.1, medianoche)
                let m = Int(fin.timeIntervalSince(ini) / 60)
                if m >= 10 {
                    Game.registrarTiempo(.sueno, minutos: m, nota: "Desde Salud", fecha: ini, comprobado: true,
                                         evidenciaExterna: true, en: context)
                }
                ini = fin
            }
        }

        // Entrenamientos (por ejemplo, del Apple Watch o de otra app).
        let entrenos = (try? await HKSampleQueryDescriptor(predicates: [.workout(pred)],
                                                            sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)) ?? []
        for w in entrenos {
            let m = Int(w.duration / 60)
            guard m >= 5, !w.sourceRevision.source.bundleIdentifier.hasPrefix("cl.midojo") else { continue }
            Game.registrarTiempo(.deporte, minutos: m, nota: "Entreno desde Salud", fecha: w.startDate, comprobado: true,
                                 evidenciaExterna: true, en: context)
        }
        d.set(ahora.timeIntervalSince1970, forKey: "saludHasta")
    }
}

// MARK: - Pantalla de ajustes de registro automático

struct AutomaticoView: View {
    @Environment(\.modelContext) private var context
    @Query private var lugares: [Lugar]
    @State private var saludActivo = Salud.activo
    @State private var importando = false

    var body: some View {
        List {
            Section {
                Toggle(isOn: Binding(get: { saludActivo }, set: { on in
                    if on {
                        Task { @MainActor in
                            saludActivo = await Salud.pedirPermiso()
                            if saludActivo { await Salud.importar(en: context) }
                        }
                    } else {
                        Salud.activo = false
                        saludActivo = false
                    }
                })) {
                    Label("Sueño y entrenamientos desde Salud", systemImage: "heart.fill")
                }
                .tint(.pink)
                if saludActivo {
                    Button(importando ? "Importando…" : "Importar ahora") {
                        importando = true
                        Task { @MainActor in
                            await Salud.importar(en: context)
                            importando = false
                        }
                    }
                }
            } footer: {
                Text("Tus horas de sueño se registran solas (así el cierre no te castiga por dormir) y los entrenamientos de Salud cuentan como deporte comprobado. Dojo solo lee; no escribe en Salud.")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                if lugares.isEmpty {
                    Text("Primero guarda tus lugares en Perfil › Mis lugares.").foregroundStyle(Tema.tenue)
                }
                ForEach(lugares) { l in
                    Picker(selection: Binding(get: { l.categoriaAuto }, set: { v in
                        l.categoriaAuto = v
                        try? context.save()
                        LugaresAuto.shared.actualizar()
                    })) {
                        Text("Nada").tag("")
                        ForEach(CategoriaTiempo.allCases.filter { $0 != .flojeo }) { c in
                            Label(c.nombre, systemImage: c.icono).tag(c.rawValue)
                        }
                    } label: {
                        Label(l.nombre, systemImage: "mappin.circle.fill")
                    }
                }
            } header: {
                Text("Lugares automáticos")
            } footer: {
                Text("Al llegar empieza solo el cronómetro de esa categoría y al salir queda registrado con evidencia de lugar. iOS te pedirá permiso de ubicación \"Siempre\".")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                Label("\"Oye Siri, empezar cronómetro en Dojo\"", systemImage: "waveform")
                Label("\"Oye Siri, terminar cronómetro en Dojo\"", systemImage: "waveform")
                Label("\"Oye Siri, día limpio en Dojo\"", systemImage: "waveform")
                Label("\"Oye Siri, agregar tarea en Dojo\"", systemImage: "waveform")
            } header: {
                Text("Siri y Botón de Acción")
            } footer: {
                Text("Botón de Acción: Configuración › Botón de Acción › Atajo › Dojo › \"Cronómetro (iniciar o terminar)\". Un toque empieza, otro termina y registra.")
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Registro automático")
        .navigationBarTitleDisplayMode(.inline)
    }
}
