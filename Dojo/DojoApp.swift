import SwiftUI
import SwiftData
import UIKit
import Combine

@main
struct DojoApp: App {
    init() {
        // Fecha de inicio del camino: se fija la primera vez que se abre la app.
        if UserDefaults.standard.double(forKey: "inicio") == 0 {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "inicio")
        }
        // Debe existir desde el arranque para recibir las llegadas y salidas de los lugares automáticos.
        _ = LugaresAuto.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .tint(Tema.dorado)
        }
        .modelContainer(DataStore.container)
    }
}

enum PestanaDojo: Hashable {
    case hoy, tareas, tiempo, vicios, casa
}

private struct MovimientoAmbientalDojo: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var movimientoAmbientalDojo: Bool {
        get { self[MovimientoAmbientalDojo.self] }
        set { self[MovimientoAmbientalDojo.self] = newValue }
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Query private var vicios: [Vice]
    @State private var vieneDeFondo = false
    @State private var pestana = PestanaDojo.hoy
    @State private var fechaActual = Date()
    @State private var ahorroEnergia = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        TabView(selection: $pestana) {
            HoyView(fechaActual: fechaActual, alVerTareas: { pestana = .tareas })
                .tabItem { Label("Hoy", systemImage: pestana == .hoy ? "house.fill" : "house") }
                .tag(PestanaDojo.hoy)
            TareasView()
                .tabItem { Label("Tareas", systemImage: "checklist") }
                .tag(PestanaDojo.tareas)
            TiempoView()
                .tabItem { Label("Tiempo", systemImage: pestana == .tiempo ? "clock.fill" : "clock") }
                .tag(PestanaDojo.tiempo)
            ViciosView()
                .tabItem { Label("Vicios", systemImage: pestana == .vicios ? "shield.fill" : "shield") }
                .tag(PestanaDojo.vicios)
            CasaView()
                .tabItem { Label("Casa", systemImage: pestana == .casa ? "basket.fill" : "basket") }
                .tag(PestanaDojo.casa)
        }
        .environment(\.movimientoAmbientalDojo, scenePhase == .active && !reducirMovimiento && !ahorroEnergia)
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: RunLoop.main)) { _ in
            ahorroEnergia = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onAppear {
            fechaActual = Date()
            Candado.shared.bloquear()
            Candado.shared.desbloquear()
            Notifier.programarCierreDiario()
            Game.corregirBitacora(en: context)
            Game.cerrarVencidas(en: context)
            Game.cierreDiario(en: context)
            Game.generarRutinas(en: context)
            Game.premiarDiasLimpios(vicios, en: context)
            Respaldo.automatico(context, forzar: (Firma.horasRestantes ?? 999) < 48)
            Game.reponerAvisos(en: context)
            LugaresAuto.shared.actualizar()
            RevisionSemanalView.programarAviso()
            Modulos.shared.alAbrir(en: context)
            for v in vicios { Detonantes.programarRiesgo(v) }
            Task { @MainActor in await Salud.importar(en: context) }
            Libertad.programarRecordatorios(vicios)
            Game.actualizarWidgets(en: context)
            Notifier.programarPeligro(xpHoy: Game.xpDeHoy(en: context))
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            fechaActual = Date()
            Game.actualizarWidgets(en: context)
        }
        .onChange(of: scenePhase) { _, nueva in
            if nueva == .background {
                Game.actualizarWidgets(en: context)
                Respaldo.automatico(context)
                Notifier.programarPeligro(xpHoy: Game.xpDeHoy(en: context))
                Candado.shared.bloquear()
                vieneDeFondo = true
            }
            if nueva == .active && vieneDeFondo {
                vieneDeFondo = false
                Candado.shared.desbloquear()
            }
            if nueva == .active {
                fechaActual = Date()
                Task { @MainActor in await Salud.importar(en: context) }
                Game.cerrarVencidas(en: context)
                Game.reponerAvisos(en: context)
                Libertad.programarRecordatorios(vicios)
                Game.cierreDiario(en: context)
                Game.generarRutinas(en: context)
                Game.premiarDiasLimpios(vicios, en: context)
                Modulos.shared.alAbrir(en: context)
            }
        }
    }
}
