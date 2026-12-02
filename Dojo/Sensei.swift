import SwiftUI
import SwiftData
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - Consejos calculados con tus datos (funciona siempre, sin internet)

struct Consejo: Identifiable {
    let id = UUID()
    let icono: String
    let color: Color
    let titulo: String
    let texto: String
    let prioridad: Int
    /// Tarea sugerida que se puede agregar con un toque (queda planificada para mañana).
    var sugerencia: (titulo: String, area: Area, dificultad: Dificultad)?
}

struct DatosSensei {
    let eventos: [XPEvent]
    let tareas: [TaskItem]
    let registros: [TimeEntry]
    let vicios: [Vice]
    let progreso: Progreso
}

enum Sensei {
    static func idea(para area: Area) -> (titulo: String, texto: String, dificultad: Dificultad) {
        switch area {
        case .disciplina: return ("Planificar el día de mañana", "10 minutos esta noche para dejar listas las tareas de mañana: valen el doble.", .facil)
        case .salud: return ("Entrenar 45 minutos", "Una sesión de deporte cronometrada con GPS da 30 XP comprobada.", .media)
        case .familia: return ("Una hora con la familia sin celular", "Cronométrala: 30 XP por hora, y es lo que más se agradece.", .media)
        case .hogar: return ("Ordenar y limpiar una pieza", "30 minutos de hogar cronometrados más la foto del antes y después.", .media)
        case .trabajo: return ("Bloque de 2 horas de trabajo profundo", "Sin redes ni correo. Cronométralo para que quede comprobado.", .dificil)
        case .finanzas: return ("Revisar gastos de la semana", "Cuadra lo gastado contra lo presupuestado. Un contador al día no se sorprende a fin de mes.", .media)
        case .mente: return ("Leer 30 minutos", "Estudio cronometrado: 35 XP por hora.", .facil)
        }
    }

    static func consejos(_ d: DatosSensei) -> [Consejo] {
        let cal = Calendar.current
        let ahora = Date()
        let hoy = cal.startOfDay(for: ahora)
        let hora = cal.component(.hour, from: ahora)
        var lista: [Consejo] = []

        // 1. Lo que falta para cumplir el día.
        let falta = Game.metaDiaria - d.progreso.xpHoy
        if falta > 0 {
            let horasDeporte = Double(falta) / Double(CategoriaTiempo.deporte.xpPorHora)
            let minutos = Int((horasDeporte * 60).rounded(.up))
            lista.append(Consejo(
                icono: "target", color: Tema.dorado,
                titulo: "Te faltan \(falta) XP para cumplir hoy",
                texto: minutos <= 120
                    ? "Con \(Formato.duracion(minutos)) de deporte cronometrado lo logras. También sirve una tarea difícil con foto (+50)."
                    : "Combina: una tarea difícil con foto (+50) y una sesión de deporte o estudio cronometrada.",
                prioridad: hora >= 17 ? 100 : 70))
        } else {
            lista.append(Consejo(icono: "checkmark.seal.fill", color: .green,
                                 titulo: "Día cumplido",
                                 texto: "Llevas \(d.progreso.xpHoy) XP. Lo que sumes ahora acelera tu cinturón; no aflojes.",
                                 prioridad: 20))
        }

        // 2. Racha en riesgo.
        if d.progreso.racha >= 3 && falta > 0 && hora >= 18 {
            lista.append(Consejo(icono: "flame.fill", color: .orange,
                                 titulo: "Tu racha de \(d.progreso.racha) días está en riesgo",
                                 texto: "Si hoy no llegas a \(Game.metaDiaria) XP, vuelve a cero.",
                                 prioridad: 95))
        }

        // 3. Área abandonada (menos XP en 14 días).
        let hace14 = cal.date(byAdding: .day, value: -14, to: hoy) ?? hoy
        let recientes = d.eventos.filter { $0.date >= hace14 && $0.amount > 0 }
        let porArea = Dictionary(grouping: recientes, by: { $0.areaRaw }).mapValues { $0.reduce(0) { $0 + $1.amount } }
        if let peor = Area.allCases.min(by: { (porArea[$0.rawValue] ?? 0) < (porArea[$1.rawValue] ?? 0) }) {
            let xp = porArea[peor.rawValue] ?? 0
            let ultimo = d.eventos.filter { $0.areaRaw == peor.rawValue && $0.amount > 0 }.map(\.date).max()
            let dias = ultimo.map { cal.dateComponents([.day], from: cal.startOfDay(for: $0), to: hoy).day ?? 0 }
            let propuesta = Sensei.idea(para: peor)
            lista.append(Consejo(
                icono: peor.icono, color: peor.color,
                titulo: dias.map { "\(peor.nombre): \($0) días sin sumar" } ?? "\(peor.nombre) está abandonada",
                texto: "Es tu área más débil de las últimas dos semanas (\(xp) XP). Propuesta: \(propuesta.titulo.lowercased()). \(propuesta.texto)",
                prioridad: 80,
                sugerencia: (propuesta.titulo, peor, propuesta.dificultad)))
        }

        // 4. Tareas atrasadas.
        let atrasadas = d.tareas.filter { $0.pendiente && ($0.dueDate ?? .distantFuture) < ahora }
        if !atrasadas.isEmpty {
            let nombres = atrasadas.prefix(2).map { "«\($0.title)»" }.joined(separator: " y ")
            lista.append(Consejo(icono: "exclamationmark.triangle.fill", color: .red,
                                 titulo: "\(atrasadas.count) tarea(s) atrasada(s)",
                                 texto: "\(nombres). Hazla hoy o anúlala con un motivo honesto: postergar sin decidir es lo que más frena.",
                                 prioridad: 85))
        }

        // 5. Planificación de mañana.
        let manana = cal.date(byAdding: .day, value: 1, to: hoy) ?? hoy
        let paraManana = d.tareas.filter { $0.pendiente && cal.isDate($0.createdAt, inSameDayAs: ahora)
            && ($0.dueDate.map { cal.isDate($0, inSameDayAs: manana) } ?? true) }
        if hora >= 19 && paraManana.isEmpty {
            lista.append(Consejo(icono: "calendar.badge.plus", color: Color(red: 0.35, green: 0.62, blue: 0.98),
                                 titulo: "Planifica mañana antes de dormir",
                                 texto: "Las tareas creadas hoy para mañana valen el 100% con foto; si las creas mañana, solo el 50%.",
                                 prioridad: 90,
                                 sugerencia: ("Planificar el día de mañana", .disciplina, .facil)))
        }

        // 6. Evidencia baja.
        if d.progreso.evidencia < Game.evidenciaMinima && d.progreso.xpTotal > 200 {
            lista.append(Consejo(icono: "camera.fill", color: .green,
                                 titulo: "Evidencia al \(Int((d.progreso.evidencia * 100).rounded()))%",
                                 texto: "Necesitas más de 90% para ascender. Usa la cámara al completar tareas y el cronómetro con GPS en vez de anotar a mano.",
                                 prioridad: 75))
        }

        // 7. Hora en que más flojeas (últimos 30 días).
        let hace30 = cal.date(byAdding: .day, value: -30, to: hoy) ?? hoy
        let flojeo = d.registros.filter { !$0.anulada && $0.categoria == .flojeo && $0.date >= hace30 }
        if flojeo.count >= 3 {
            let porHora = Dictionary(grouping: flojeo, by: { cal.component(.hour, from: $0.date) }).mapValues { $0.reduce(0) { $0 + $1.minutes } }
            if let top = porHora.max(by: { $0.value < $1.value }) {
                let h = top.key
                let m = top.value
                lista.append(Consejo(icono: "tv.fill", color: .gray,
                                     titulo: "Tu hora de flojeo: cerca de las \(h):00",
                                     texto: "Acumulas \(Formato.duracion(m)) de flojeo en ese horario este mes. Pon ahí un horario fijo de algo que te sume.",
                                     prioridad: 60))
            }
        }

        // 8. Horas sin registrar hoy.
        let registrado = Game.minutosRegistrados(d.registros)
        let transcurrido = cal.dateComponents([.minute], from: hoy, to: ahora).minute ?? 0
        let hueco = transcurrido - registrado
        if hueco >= 180 {
            lista.append(Consejo(icono: "clock.badge.exclamationmark", color: .orange,
                                 titulo: "\(hueco / 60) h de hoy sin registrar",
                                 texto: "Anótalas ahora que te acuerdas (incluye el sueño). Al cierre, cada hora vacía resta \(Game.castigoHoraSinRegistro) XP.",
                                 prioridad: 65))
        }

        // 9. Vicios: hitos.
        for v in d.vicios where !v.archivado {
            let dias = v.diasLimpio
            if [7, 30, 90, 180, 365].contains(where: { dias >= $0 - 2 && dias < $0 }) {
                let meta = [7, 30, 90, 180, 365].first { dias < $0 } ?? dias
                lista.append(Consejo(icono: "shield.fill", color: Tema.dorado,
                                     titulo: "A \(meta - dias) día(s) de \(meta) sin \(v.name)",
                                     texto: "Estás a punto de un hito. Evita hoy las situaciones que te llevan a recaer.",
                                     prioridad: 70))
            }
        }

        // Hábitos aprendidos: lo que sueles hacer mañana, para dejarlo planificado hoy.
        if let manana = cal.date(byAdding: .day, value: 1, to: hoy),
           let h = Habitos.para(manana, tareas: d.tareas).first {
            var c = Consejo(icono: "brain.head.profile", color: Color(red: 0.75, green: 0.55, blue: 1.0),
                            titulo: "Mañana sueles: \(h.titulo)",
                            texto: "\(h.explicacion) Anótala hoy y vale el 100%.",
                            prioridad: hora >= 19 ? 85 : 40)
            c.sugerencia = (h.titulo, h.area, h.dificultad)
            lista.append(c)
        }

        return lista.sorted { $0.prioridad > $1.prioridad }
    }

    /// Resumen de tus datos en texto, para que la inteligencia de Apple te aconseje.
    static func resumen(_ d: DatosSensei) -> String {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        let hace14 = cal.date(byAdding: .day, value: -14, to: hoy) ?? hoy
        let porArea = Area.allCases.map { a -> String in
            let xp = d.eventos.filter { $0.areaRaw == a.rawValue && $0.date >= hace14 && $0.amount > 0 }.reduce(0) { $0 + $1.amount }
            return "\(a.nombre): \(xp) XP"
        }.joined(separator: ", ")
        let hace7 = cal.date(byAdding: .day, value: -7, to: hoy) ?? hoy
        let porCategoria = CategoriaTiempo.allCases.map { c -> String in
            let m = d.registros.filter { !$0.anulada && $0.categoria == c && $0.date >= hace7 }.reduce(0) { $0 + $1.minutes }
            return "\(c.nombre) \(Formato.duracion(m))"
        }.joined(separator: ", ")
        let pendientes = d.tareas.filter { $0.pendiente }.prefix(8).map { $0.title }.joined(separator: "; ")
        let habitos = Habitos.aprender(d.tareas).prefix(8).map { "\($0.titulo) (\($0.textoDias), \($0.textoHora))" }.joined(separator: "; ")
        let vicios = d.vicios.filter { !$0.archivado }.map { "\($0.name): \($0.diasLimpio) días limpio, \($0.relapses) recaídas" }.joined(separator: "; ")
        return """
        Hora actual: \(Date().formatted(date: .complete, time: .shortened)).
        XP hoy: \(d.progreso.xpHoy) de \(Game.metaDiaria). Racha: \(d.progreso.racha) días. Consistencia 30 días: \(d.progreso.diasCumplidos30)/30.
        Evidencia comprobada: \(Int((d.progreso.evidencia * 100).rounded()))%.
        XP por área en 14 días: \(porArea).
        Tiempo registrado en 7 días: \(porCategoria).
        Tareas pendientes: \(pendientes.isEmpty ? "ninguna" : pendientes).
        Hábitos que repite: \(habitos.isEmpty ? "aún sin datos" : habitos).
        Vicios que está dejando: \(vicios.isEmpty ? "ninguno" : vicios).
        """
    }
}

// MARK: - Consejo de la inteligencia de Apple (en el teléfono, sin internet)

enum SenseiIA {
    static var disponible: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    static var motivoNoDisponible: String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: return ""
            case .unavailable(.appleIntelligenceNotEnabled):
                return "Activa Apple Intelligence en Ajustes > Apple Intelligence y Siri."
            case .unavailable(.modelNotReady):
                return "La inteligencia de Apple se está descargando. Prueba más tarde."
            default:
                return "La inteligencia de Apple no está disponible en este equipo o idioma."
            }
        }
        #endif
        return "Necesita iOS 26."
    }

    /// Texto libre con la IA del teléfono (vacío si no está disponible).
    static func escribir(instrucciones: String, pedido: String) async -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), disponible {
            let sesion = LanguageModelSession(instructions: instrucciones)
            if let r = try? await sesion.respond(to: pedido) { return r.content }
        }
        #endif
        return ""
    }

    static func aconsejar(_ resumen: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let sesion = LanguageModelSession(instructions: """
            Eres el Sensei de Dojo, un entrenador de disciplina personal estricto pero cercano, al estilo de un profesor de jiu jitsu.
            Hablas en español de Chile, de tú, sin garabatos. Respondes breve: un párrafo corto de diagnóstico y luego
            exactamente 3 acciones concretas para hoy o mañana, con hora sugerida, numeradas. No inventes datos que no te den.
            """)
            let respuesta = try await sesion.respond(to: "Estos son mis datos de Dojo. Dime qué hacer:\n\(resumen)")
            return respuesta.content
        }
        #endif
        return ""
    }
}

// MARK: - Tarjeta del Sensei en Hoy

struct TarjetaSensei: View {
    let datos: DatosSensei
    @Environment(\.modelContext) private var context
    @State private var agregados: Set<String> = []

    var body: some View {
        let consejos = Array(Sensei.consejos(datos).prefix(3))
        Tarjeta(destacada: true) {
            VStack(alignment: .leading, spacing: 8) {
                NavigationLink {
                    SenseiView(datos: datos)
                } label: {
                    HStack(spacing: 11) {
                        Image("RetratoSensei")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 61, height: 70)
                            .clipShape(.rect(cornerRadius: 8))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Sensei")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Tema.dorado)
                            Text(consejos.first?.titulo ?? "Ver consejos")
                                .font(.system(.subheadline, design: .serif).weight(.semibold))
                                .foregroundStyle(Tema.luzOro)
                        }
                        Spacer(minLength: 3)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold)).foregroundStyle(Tema.dorado)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PresionDojo())
                .accessibilityHint("Abre todos los consejos del Sensei")

                if !consejos.isEmpty {
                    DisclosureGroup("Sugerencias de hoy") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(consejos) { consejo in
                                FilaConsejo(consejo: consejo,
                                            agregado: consejo.sugerencia.map { agregados.contains($0.titulo) } ?? false) {
                                    agregar(consejo)
                                }
                            }
                        }
                        .padding(.top, 6)
                    }
                    .font(.footnote.weight(.medium))
                }
            }
        }
    }

    private func agregar(_ c: Consejo) {
        guard let s = c.sugerencia, !agregados.contains(s.titulo) else { return }
        context.insert(TaskItem(title: s.titulo, area: s.area, dificultad: s.dificultad))
        try? context.save()
        agregados.insert(s.titulo)
    }
}

struct FilaConsejo: View {
    let consejo: Consejo
    var agregado: Bool = false
    var alAgregar: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: consejo.icono)
                .font(.body)
                .foregroundStyle(consejo.color)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 4) {
                Text(consejo.titulo).font(.subheadline.weight(.semibold))
                Text(consejo.texto).font(.caption).foregroundStyle(Tema.tenue)
                if consejo.sugerencia != nil {
                    Button(action: alAgregar) {
                        Label(agregado ? "Agregada a tus tareas" : "Agregar como tarea", systemImage: agregado ? "checkmark" : "plus")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderless)
                    .disabled(agregado)
                    .padding(.top, 2)
                }
            }
        }
    }
}

// MARK: - Pantalla completa del Sensei

struct SenseiView: View {
    let datos: DatosSensei
    @Environment(\.modelContext) private var context
    @State private var respuesta: String?
    @State private var pensando = false
    @State private var error: String?
    @State private var agregados: Set<String> = []

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Tarjeta {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Consejo personalizado", systemImage: "sparkles")
                            .font(.headline)
                            .foregroundStyle(Tema.dorado)
                        if let respuesta {
                            Text(respuesta).font(.subheadline)
                        } else if pensando {
                            HStack(spacing: 10) {
                                ProgressView().tint(Tema.dorado)
                                Text("El Sensei está mirando tus datos…").font(.subheadline).foregroundStyle(Tema.tenue)
                            }
                        } else {
                            Text(SenseiIA.disponible
                                 ? "Usa la inteligencia de Apple de tu iPhone. Funciona sin internet y tus datos no salen del teléfono."
                                 : SenseiIA.motivoNoDisponible)
                                .font(.caption)
                                .foregroundStyle(Tema.tenue)
                        }
                        if let error {
                            Text(error).font(.caption).foregroundStyle(.orange)
                        }
                        Button(action: preguntar) {
                            Label(respuesta == nil ? "Pedir consejo al Sensei" : "Pedir otro consejo", systemImage: "figure.martial.arts")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Tema.dorado, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(!SenseiIA.disponible || pensando)
                        .opacity(SenseiIA.disponible ? 1 : 0.4)
                    }
                }

                TituloSeccion(texto: "Lo que veo en tus datos")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(Sensei.consejos(datos)) { c in
                            FilaConsejo(consejo: c, agregado: c.sugerencia.map { agregados.contains($0.titulo) } ?? false) {
                                if let s = c.sugerencia, !agregados.contains(s.titulo) {
                                    context.insert(TaskItem(title: s.titulo, area: s.area, dificultad: s.dificultad))
                                    try? context.save()
                                    agregados.insert(s.titulo)
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(FondoAnimado())
        .navigationTitle("Sensei")
    }

    private func preguntar() {
        pensando = true
        error = nil
        let resumen = Sensei.resumen(datos)
        Task { @MainActor in
            do {
                let texto = try await SenseiIA.aconsejar(resumen)
                respuesta = texto.isEmpty ? nil : texto
            } catch {
                self.error = "El Sensei no pudo responder ahora. Intenta de nuevo."
            }
            pensando = false
        }
    }
}
