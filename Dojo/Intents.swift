import AppIntents
import SwiftData

// Acciones disponibles para Siri y la app Atajos.
// Ejemplos: "Oye Siri, agregar tarea en Dojo" / "Oye Siri, registrar tiempo en Dojo".

extension CategoriaTiempo: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Categoría"

    static var caseDisplayRepresentations: [CategoriaTiempo: DisplayRepresentation] = [
        .trabajo: "Trabajo",
        .deporte: "Deporte",
        .familia: "Familia",
        .hogar: "Hogar",
        .estudio: "Estudio",
        .ocio: "Ocio",
        .flojeo: "Flojeo",
        .sueno: "Sueño"
    ]
}

struct AgregarTareaIntent: AppIntent {
    static var title: LocalizedStringResource = "Agregar tarea"
    static var description = IntentDescription("Crea una tarea nueva en Dojo.")

    @Parameter(title: "Tarea")
    var titulo: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = DataStore.container.mainContext
        context.insert(TaskItem(title: titulo))
        try context.save()
        let texto = "Listo, agregué \(titulo) a tus tareas."
        return .result(dialog: IntentDialog(stringLiteral: texto))
    }
}

struct RegistrarTiempoIntent: AppIntent {
    static var title: LocalizedStringResource = "Registrar tiempo"
    static var description = IntentDescription("Registra minutos dedicados a una categoría del día.")

    @Parameter(title: "Categoría")
    var categoria: CategoriaTiempo

    @Parameter(title: "Minutos")
    var minutos: Int

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let m = max(1, minutos)
        Game.registrarTiempo(categoria, minutos: m, en: DataStore.container.mainContext)
        let texto = "Registré \(m) minutos de \(categoria.nombre)."
        return .result(dialog: IntentDialog(stringLiteral: texto))
    }
}

struct DojoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AgregarTareaIntent(),
            phrases: [
                "Agregar tarea en \(.applicationName)",
                "Nueva tarea en \(.applicationName)"
            ],
            shortTitle: "Agregar tarea",
            systemImageName: "plus.circle.fill"
        )
        AppShortcut(
            intent: RegistrarTiempoIntent(),
            phrases: [
                "Registrar tiempo en \(.applicationName)",
                "Registrar horas en \(.applicationName)"
            ],
            shortTitle: "Registrar tiempo",
            systemImageName: "clock.fill"
        )
        AppShortcut(
            intent: AlternarCronometroIntent(),
            phrases: ["Cronómetro en \(.applicationName)", "Iniciar o terminar en \(.applicationName)"],
            shortTitle: "Cronómetro",
            systemImageName: "stopwatch.fill"
        )
        AppShortcut(
            intent: EmpezarCronometroIntent(),
            phrases: ["Empezar cronómetro en \(.applicationName)", "Empezar sesión en \(.applicationName)"],
            shortTitle: "Empezar cronómetro",
            systemImageName: "play.circle.fill"
        )
        AppShortcut(
            intent: TerminarCronometroIntent(),
            phrases: ["Terminar cronómetro en \(.applicationName)", "Terminar sesión en \(.applicationName)"],
            shortTitle: "Terminar cronómetro",
            systemImageName: "stop.circle.fill"
        )
        AppShortcut(
            intent: DiaLimpioIntent(),
            phrases: ["Día limpio en \(.applicationName)", "Sigo limpio en \(.applicationName)"],
            shortTitle: "Día limpio",
            systemImageName: "checkmark.shield.fill"
        )
    }
}

// MARK: - Cronómetro, día limpio (fase 2)

struct EmpezarCronometroIntent: AppIntent {
    static var title: LocalizedStringResource = "Empezar cronómetro"
    static var description = IntentDescription("Empieza una sesión cronometrada en Dojo.")

    @Parameter(title: "Categoría", default: .deporte)
    var categoria: CategoriaTiempo

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        if Sesion.activa {
            return .result(dialog: IntentDialog(stringLiteral: "Ya tienes un cronómetro de \(Sesion.categoria.nombre) corriendo."))
        }
        let u = await Ubicador.shared.ubicacionActual()
        Sesion.iniciar(categoria, lat: u?.coordinate.latitude, lon: u?.coordinate.longitude)
        return .result(dialog: IntentDialog(stringLiteral: "Empezó el cronómetro de \(categoria.nombre). Oss."))
    }
}

struct TerminarCronometroIntent: AppIntent {
    static var title: LocalizedStringResource = "Terminar cronómetro"
    static var description = IntentDescription("Termina la sesión y la registra con su XP.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard Sesion.activa else { return .result(dialog: "No hay ningún cronómetro corriendo.") }
        let c = Sesion.categoria
        let u = await Ubicador.shared.ubicacionActual()
        let m = Sesion.terminar(latFin: u?.coordinate.latitude, lonFin: u?.coordinate.longitude, lugarFin: "",
                                en: DataStore.container.mainContext)
        return .result(dialog: IntentDialog(stringLiteral: "Registré \(Formato.duracion(m)) de \(c.nombre)."))
    }
}

/// Para el Botón de Acción: si no hay cronómetro, empieza; si hay, termina.
struct AlternarCronometroIntent: AppIntent {
    static var title: LocalizedStringResource = "Cronómetro (iniciar o terminar)"
    static var description = IntentDescription("Un toque empieza el cronómetro con la última categoría; otro toque lo termina y registra.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let u = await Ubicador.shared.ubicacionActual()
        if Sesion.activa {
            let c = Sesion.categoria
            let m = Sesion.terminar(latFin: u?.coordinate.latitude, lonFin: u?.coordinate.longitude, lugarFin: "",
                                    en: DataStore.container.mainContext)
            return .result(dialog: IntentDialog(stringLiteral: "Registré \(Formato.duracion(m)) de \(c.nombre)."))
        }
        let c = Sesion.categoria
        Sesion.iniciar(c, lat: u?.coordinate.latitude, lon: u?.coordinate.longitude)
        return .result(dialog: IntentDialog(stringLiteral: "Empezó el cronómetro de \(c.nombre)."))
    }
}

struct DiaLimpioIntent: AppIntent {
    static var title: LocalizedStringResource = "Día limpio"
    static var description = IntentDescription("Confirma que hoy sigues limpio de tus vicios.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = DataStore.container.mainContext
        let vicios = ((try? context.fetch(FetchDescriptor<Vice>())) ?? []).filter { !$0.archivado }
        guard !vicios.isEmpty else { return .result(dialog: "No tienes vicios registrados en Dojo.") }
        var n = 0
        for v in vicios where !Game.confirmado(v, el: Date()) {
            Game.confirmarLimpio(v, el: Date(), en: context)
            n += 1
        }
        let texto = n == 0 ? "Hoy ya estaba confirmado. Sigue así." : "Confirmado. +\(Game.xpPorDiaLimpio * n) XP. Por los tuyos."
        return .result(dialog: IntentDialog(stringLiteral: texto))
    }
}
