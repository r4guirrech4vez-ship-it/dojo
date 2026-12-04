import Foundation
import SwiftData
import WidgetKit

extension Game {
    /// Deja el resumen del día en el App Group y pide a los widgets que se redibujen.
    @MainActor
    static func actualizarWidgets(en context: ModelContext) {
        let eventos = (try? context.fetch(FetchDescriptor<XPEvent>())) ?? []
        let tareas = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let vicios = ((try? context.fetch(FetchDescriptor<Vice>())) ?? []).filter { !$0.archivado }
        let inicio = Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: "inicio"))
        let ahora = Date()
        let p = progreso(events: eventos, inicio: inicio, ahora: ahora)
        let rango = Rango(indice: UserDefaults.standard.integer(forKey: "rango"))
        let pendientes = tareas
            .filter { $0.pendiente && ($0.dueDate.map { Calendar.current.isDateInToday($0) || $0 < Date() } ?? true) }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
            .prefix(5)
            .map(\.title)
        let vicio = vicios.max { $0.diasLimpio < $1.diasLimpio }
        let d = DatosWidget(xpHoy: p.xpHoy, meta: metaDiaria, racha: p.racha, consistencia30: p.diasCumplidos30,
                            evidencia: Int((p.evidencia * 100).rounded()), rangoTitulo: rango.titulo,
                            cinturon: rango.cinturon.rawValue, grados: rango.grados, pendientes: Array(pendientes),
                            vicio: vicio?.name.lowercased() ?? "", diasLimpio: vicio?.diasLimpio ?? 0,
                            porQue: vicio?.porQue ?? "", actualizado: Date())
        DatosWidget.guardar(d)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
