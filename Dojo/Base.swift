import SwiftUI
import SwiftData
import UserNotifications

// MARK: - Firma de AltStore (7 días)

enum Firma {
    /// Fecha en que vence la firma de esta instalación (sale del perfil que AltStore mete en la app).
    static let vence: Date? = {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let datos = try? Data(contentsOf: url),
              let texto = String(data: datos, encoding: .isoLatin1),
              let ini = texto.range(of: "<?xml"),
              let fin = texto.range(of: "</plist>", range: ini.upperBound..<texto.endIndex),
              let plistDatos = String(texto[ini.lowerBound..<fin.upperBound]).data(using: .isoLatin1),
              let plist = try? PropertyListSerialization.propertyList(from: plistDatos, format: nil) as? [String: Any]
        else { return nil }
        return plist["ExpirationDate"] as? Date
    }()

    static var horasRestantes: Int? { vence.map { Int($0.timeIntervalSinceNow / 3600) } }

    /// Avisos: el día anterior a las 10:00 y 6 horas antes de que venza.
    static func programarAvisos() {
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: ["firma-1", "firma-2"])
        guard let vence else { return }
        let cal = Calendar.current
        let diaAntes = cal.date(byAdding: .day, value: -1, to: vence).flatMap { cal.date(bySettingHour: 10, minute: 0, second: 0, of: $0) }
        let seisAntes = vence.addingTimeInterval(-6 * 3600)
        for (id, cuando, cuerpo) in [("firma-1", diaAntes, "Mañana vence la firma de Dojo. Conecta el iPhone al PC con AltServer y renueva en AltStore."),
                                    ("firma-2", Optional(seisAntes), "En 6 horas Dojo deja de abrir hasta que lo renueves en AltStore. Tus datos no se pierden.")] {
            guard let cuando, cuando > Date() else { continue }
            let c = UNMutableNotificationContent()
            c.title = "Renueva Dojo"
            c.body = cuerpo
            c.sound = .default
            c.interruptionLevel = .timeSensitive
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
            centro.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }
}

struct AvisoFirma: View {
    var body: some View {
        if let h = Firma.horasRestantes, h < 48 {
            Tarjeta {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.arrow.triangle.2.circlepath")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(h <= 0 ? "La firma venció" : "La firma vence en \(h) h").font(.headline)
                        Text("Conecta el iPhone al PC con AltServer abierto y renueva Dojo en AltStore. Ya se hizo un respaldo de tus datos.")
                            .font(.caption)
                            .foregroundStyle(Tema.tenue)
                    }
                }
            }
        }
    }
}

// MARK: - Avisos: cupo de iOS (máximo 64 pendientes)

extension Game {
    /// Solo se programan los avisos de las próximas 48 h; al abrir la app se reponen.
    static let ventanaAvisos: TimeInterval = 48 * 3600

    @MainActor
    static func reponerAvisos(en context: ModelContext) {
        let limite = Date().addingTimeInterval(ventanaAvisos)
        let tareas = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        for t in tareas where t.pendiente && t.remind {
            guard let d = t.dueDate, d > Date().addingTimeInterval(-20 * 60), d < limite else { continue }
            Notifier.programar(id: t.notificationID, titulo: t.rutinaClave.isEmpty ? "Tarea pendiente" : "Rutina: \(t.title)",
                               cuerpo: t.title, fecha: d)
        }
        Firma.programarAvisos()
    }

    // MARK: Tareas vencidas

    /// Las tareas con hora de un día ya pasado que nadie marcó quedan como "No realizada · vencida" (−5 XP).
    @MainActor
    static func cerrarVencidas(en context: ModelContext) {
        let hoy = Calendar.current.startOfDay(for: Date())
        let tareas = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        var cambio = false
        for t in tareas where t.pendiente {
            guard let d = t.dueDate, d < hoy, t.pruebaInicio == nil else { continue }
            t.noRealizada = true
            t.motivoNoRealizada = "Vencida: no se marcó"
            t.fechaNoRealizada = Date()
            Notifier.cancel(id: t.notificationID)
            let fecha = Calendar.current.date(bySettingHour: 23, minute: 59, second: 0, of: d) ?? d
            context.insert(XPEvent(amount: -castigoNoRealizada, area: .disciplina,
                                   reason: "Vencida sin marcar: \(t.title)", date: fecha, evidencia: .neutra))
            cambio = true
        }
        if cambio { try? context.save() }
    }

    // MARK: Check-in de vicios

    static func claveDia(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d%02d%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func confirmado(_ v: Vice, el dia: Date) -> Bool {
        v.checkins.split(separator: ",").contains(Substring(claveDia(dia)))
    }

    /// Confirmas que ese día estuviste limpio: +15 XP en ese día.
    @MainActor
    static func confirmarLimpio(_ v: Vice, el dia: Date, en context: ModelContext) {
        let cal = Calendar.current
        guard !confirmado(v, el: dia), cal.startOfDay(for: dia) >= cal.startOfDay(for: v.since) else { return }
        v.checkins = (v.checkins.isEmpty ? "" : v.checkins + ",") + claveDia(dia)
        let fecha = cal.isDateInToday(dia) ? Date() : (cal.date(bySettingHour: 23, minute: 59, second: 0, of: dia) ?? dia)
        context.insert(XPEvent(amount: xpPorDiaLimpio, area: .disciplina, reason: "Día limpio confirmado: sin \(v.name)",
                               date: fecha, evidencia: .neutra))
        try? context.save()
    }
}

/// Tarjeta de Hoy: un toque para confirmar el día limpio (hoy, y ayer si quedó sin confirmar).
struct CheckinVicios: View {
    let vicios: [Vice]
    @Environment(\.modelContext) private var context
    @State private var recaer: Vice?

    var body: some View {
        let cal = Calendar.current
        let ayer = cal.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let activos = vicios.filter { !$0.archivado }
        let faltan = activos.filter { !Game.confirmado($0, el: Date()) }
        if !faltan.isEmpty {
            Tarjeta {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Check-in de libertad", systemImage: "shield.lefthalf.filled")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Tema.dorado)
                    ForEach(faltan) { v in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("¿Hoy sigues limpio de \(v.name.lowercased())?").font(.headline)
                            if !v.porQue.isEmpty {
                                Text("Por \(v.porQue)").font(.caption).foregroundStyle(Color(red: 1.0, green: 0.55, blue: 0.6))
                            }
                            HStack(spacing: 10) {
                                Button {
                                    Game.confirmarLimpio(v, el: Date(), en: context)
                                } label: {
                                    Label("Sí, limpio · +\(Game.xpPorDiaLimpio)", systemImage: "checkmark.shield.fill")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.green)
                                Button { recaer = v } label: { Text("Recaí").frame(maxWidth: 90) }
                                    .buttonStyle(.bordered)
                                    .tint(.red)
                            }
                            if cal.startOfDay(for: v.since) <= cal.startOfDay(for: ayer), !Game.confirmado(v, el: ayer) {
                                Button("Ayer también estuve limpio (+\(Game.xpPorDiaLimpio))") {
                                    Game.confirmarLimpio(v, el: ayer, en: context)
                                }
                                .font(.footnote)
                            }
                        }
                    }
                    Text("Cada día limpio vale solo si lo confirmas. Ser honesto aquí es parte del entrenamiento.")
                        .font(.caption2)
                        .foregroundStyle(Tema.tenue)
                }
            }
            .sensoryFeedback(.success, trigger: activos.map(\.checkins).joined())
            .confirmationDialog("¿Registrar recaída?", isPresented: Binding(get: { recaer != nil }, set: { if !$0 { recaer = nil } }),
                                titleVisibility: .visible) {
                Button("Sí, recaí", role: .destructive) {
                    if let v = recaer { Game.recaida(v, en: context) }
                    recaer = nil
                }
            } message: {
                Text("Resta \(Game.castigoRecaida) XP y vuelve a cero el contador. Mañana partes de nuevo.")
            }
        }
    }
}
