import SwiftUI
import SwiftData

@main
struct DojoApp: App {
    init() {
        // Fecha de inicio del camino: se fija la primera vez que se abre la app.
        if UserDefaults.standard.double(forKey: "inicio") == 0 {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "inicio")
        }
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

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var vicios: [Vice]

    var body: some View {
        TabView {
            HoyView()
                .tabItem { Label("Hoy", systemImage: "sun.max.fill") }
            TareasView()
                .tabItem { Label("Tareas", systemImage: "checklist") }
            TiempoView()
                .tabItem { Label("Tiempo", systemImage: "clock.fill") }
            ViciosView()
                .tabItem { Label("Vicios", systemImage: "shield.fill") }
            PerfilView()
                .tabItem { Label("Perfil", systemImage: "person.crop.circle.fill") }
        }
        .onAppear {
            Notifier.pedirPermiso()
            Notifier.programarCierreDiario()
            Ubicador.shared.pedirPermiso()
            Game.cierreDiario(en: context)
            Game.premiarDiasLimpios(vicios, en: context)
        }
        .onChange(of: scenePhase) { _, nueva in
            if nueva == .active {
                Game.cierreDiario(en: context)
                Game.premiarDiasLimpios(vicios, en: context)
            }
        }
    }
}
