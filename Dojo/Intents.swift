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
    }
}
