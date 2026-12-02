import SwiftUI
import SwiftData
import PhotosUI
import UserNotifications

// MARK: - Mensajes motivacionales

enum Libertad {
    /// Frases que se combinan con tu "por qué". {porque} y {vicio} se reemplazan.
    static let frases: [String] = [
        "{porque} te necesitan entero. Hoy también eliges no {vicio}.",
        "Cada día sin {vicio} es un día más que le regalas a {porque}.",
        "Las ganas duran 10 a 15 minutos. Tu decisión dura para siempre. Hazlo por {porque}.",
        "No es fuerza de voluntad, es amor: {porque}.",
        "Un cinturón negro no se rinde a la primera presión. Hoy tampoco {vicio}.",
        "Piensa en la cara de {porque} cuando cumplas un año limpio.",
        "Si hoy flaqueas, abre Dojo y aprieta \"Tengo ganas\". No estás solo.",
        "El que domina sus impulsos domina su vida. Por {porque}.",
        "Hoy no es el día en que vuelves a {vicio}. Hoy es otro día ganado.",
        "Tu ejemplo educa más que tus palabras. {porque} te están mirando.",
        "Disciplina es recordar lo que quieres de verdad: {porque}.",
        "Cada vez que dices que no, el siguiente no es más fácil.",
        "No cambies lo que más quieres por lo que quieres en este momento.",
        "Respira hondo. Lo que sientes pasa. {porque} se quedan.",
        "Oss. Otro día limpio por {porque}.",
        "Ganar el día empieza por no perderlo con {vicio}.",
        "Imagínate en 5 años, sano, con {porque} orgullosos de ti.",
        "El vicio promete alivio y entrega culpa. Tú ya sabes el final.",
        "Hoy tu tatami es la tentación. Defiéndete.",
        "Más años, más salud, más tiempo con {porque}. Esa es la apuesta.",
        "Tu cuerpo ya se está recuperando. No lo vuelvas a castigar.",
        "La racha más importante no es la de la app: es la de tu vida con {porque}.",
        "Si caes, te levantas y vuelves a empezar. Pero hoy no hace falta caer.",
        "Lo difícil no es dejarlo, es elegirlo todos los días. Y hoy lo eliges.",
        "Ser fuerte también es pedir ayuda. Habla con {porque} si lo necesitas.",
        "Cada peso que no gastas en {vicio} es un peso para {porque}.",
        "Nadie te obliga: tú decides. Y decides por {porque}.",
        "Un día a la vez. Este es el de hoy.",
        "El dolor de la disciplina pesa gramos; el del arrepentimiento, toneladas.",
        "Hoy ganas tú, no el vicio."
    ]

    static func mensaje(para v: Vice, dia: Int) -> String {
        let porque = v.porQue.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = frases[abs(dia + Int(v.createdAt.timeIntervalSince1970) % 997) % frases.count]
        return base
            .replacingOccurrences(of: "{porque}", with: porque.isEmpty ? "los que más quieres" : porque)
            .replacingOccurrences(of: "{vicio}", with: v.name.lowercased())
    }

    static let estrategias: [(icono: String, titulo: String, texto: String)] = [
        ("timer", "Espera 10 minutos", "Las ganas suben, llegan a un máximo y bajan solas. Pon el temporizador y no decidas nada hasta que termine."),
        ("wind", "Respira 4-7-8", "Inhala 4 segundos, aguanta 7, bota en 8. Tres vueltas bajan la ansiedad de verdad."),
        ("figure.walk", "Cambia de lugar", "Sal a caminar, sube y baja escaleras o haz 20 sentadillas. Mover el cuerpo corta el impulso."),
        ("drop.fill", "Toma agua fría", "Un vaso de agua helada y algo en la boca (chicle, fruta, zanahoria) reemplaza el gesto."),
        ("phone.fill", "Llama a alguien", "Habla con tu esposa, un amigo o tus hijos. Contar que tienes ganas les quita poder."),
        ("eye.slash.fill", "Evita el disparador", "Si el café, el asado o cierta gente te lleva al vicio, planifica qué harás en ese momento."),
        ("list.bullet.clipboard", "Escribe por qué", "Escribe en una línea por qué lo dejas. Leer tu propia razón funciona mejor que cualquier frase."),
        ("bed.double.fill", "Cuida el sueño y el hambre", "Cansado o con hambre las ganas se multiplican. Come algo y descansa.")
    ]

    /// Beneficios de salud conocidos por días sin fumar o sin alcohol (aproximados, de divulgación general).
    static func hitos(para v: Vice) -> [(dias: Int, texto: String)] {
        let n = v.name.lowercased()
        if n.contains("fum") || n.contains("cig") || n.contains("taba") || n.contains("vape") {
            return [(1, "El monóxido de carbono en tu sangre vuelve a lo normal."),
                    (2, "Empiezan a recuperarse el olfato y el gusto."),
                    (14, "Mejora la circulación y respiras mejor al entrenar."),
                    (90, "Tu capacidad pulmonar mejora notoriamente."),
                    (365, "Tu riesgo de infarto baja a la mitad que el de un fumador."),
                    (1825, "Tu riesgo de accidente cerebrovascular se acerca al de un no fumador.")]
        }
        if n.contains("alco") || n.contains("tomar") || n.contains("cerve") || n.contains("trago") || n.contains("vino") {
            return [(3, "Duermes más profundo y despiertas con más energía."),
                    (7, "Mejor hidratación, piel y digestión."),
                    (30, "El hígado reduce grasa y la presión arterial mejora."),
                    (90, "Más ánimo, memoria y concentración estables."),
                    (365, "Riesgos de salud a largo plazo en clara baja, y bastante plata ahorrada.")]
        }
        return [(7, "Primera semana: lo más difícil ya pasó."),
                (30, "Un mes: el hábito nuevo empieza a ser automático."),
                (90, "Tres meses: tu cerebro ya se reacomodó."),
                (365, "Un año: eres otra persona.")]
    }

    // MARK: Recordatorio supremo diario

    /// Programa 30 días de recordatorios, uno diario por vicio, cada uno con una frase distinta y tu "por qué".
    static func programarRecordatorios(_ vicios: [Vice]) {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        var nuevos: [UNNotificationRequest] = []
        for v in vicios where !v.archivado && v.recordatorioActivo {
            let clave = Int(v.createdAt.timeIntervalSince1970)
            for d in 0..<3 {
                guard let dia = cal.date(byAdding: .day, value: d, to: hoy),
                      let cuando = cal.date(bySettingHour: v.horaRecordatorio, minute: v.minutoRecordatorio, second: 0, of: dia),
                      cuando > Date() else { continue }
                let diasLimpio = v.diasLimpio + d
                let content = UNMutableNotificationContent()
                content.title = "Día \(diasLimpio + 1) sin \(v.name.lowercased())"
                content.body = mensaje(para: v, dia: diasLimpio)
                content.sound = .default
                content.interruptionLevel = .timeSensitive
                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
                nuevos.append(UNNotificationRequest(identifier: "libertad-\(clave)-\(d)", content: content,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
            }
        }
        let centro = UNUserNotificationCenter.current()
        centro.getPendingNotificationRequests { pendientes in
            let viejos = pendientes.map(\.identifier).filter { $0.hasPrefix("libertad-") }
            centro.removePendingNotificationRequests(withIdentifiers: viejos)
            for n in nuevos { centro.add(n) }
        }
    }
}

// MARK: - Detalle de un vicio: tu por qué, estadísticas y plan

struct DetalleVicioView: View {
    @Bindable var vicio: Vice
    @Environment(\.modelContext) private var context
    @Query private var todos: [Vice]
    @State private var fotoElegida: PhotosPickerItem?
    @State private var sos = false

    private var hora: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: vicio.horaRecordatorio, minute: vicio.minutoRecordatorio, second: 0, of: Date()) ?? Date() },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                vicio.horaRecordatorio = c.hour ?? 8
                vicio.minutoRecordatorio = c.minute ?? 0
            }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Tarjeta {
                    VStack(spacing: 10) {
                        if let datos = vicio.fotoMotivo, let img = UIImage(data: datos) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 220)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        Text("\(vicio.diasLimpio)")
                            .font(.system(size: 64, weight: .bold, design: .rounded))
                            .foregroundStyle(Tema.dorado)
                        Text("días sin \(vicio.name.lowercased())").foregroundStyle(Tema.tenue)
                        if vicio.ahorroDiario > 0 {
                            Text("Ahorrado: $\(Formato.numero(vicio.ahorroDiario * vicio.diasLimpio))")
                                .font(.headline)
                                .foregroundStyle(.green)
                        }
                        if vicio.ganasResistidas > 0 {
                            Text("Ganas resistidas: \(vicio.ganasResistidas)").font(.subheadline).foregroundStyle(Tema.tenue)
                        }
                        Button {
                            sos = true
                        } label: {
                            Label("Tengo ganas", systemImage: "lifepreserver.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.red.opacity(0.85), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                TituloSeccion(texto: "Tu por qué")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Ej: mis hijos y mi esposa", text: $vicio.porQue, axis: .vertical)
                            .font(.title3.weight(.semibold))
                        PhotosPicker(selection: $fotoElegida, matching: .images) {
                            Label(vicio.fotoMotivo == nil ? "Agregar una foto de ellos" : "Cambiar la foto", systemImage: "photo.fill")
                                .font(.subheadline)
                        }
                        Text("Aparece en el recordatorio diario, en el botón \"Tengo ganas\" y en la tarjeta del vicio.")
                            .font(.caption)
                            .foregroundStyle(Tema.tenue)
                    }
                }

                TituloSeccion(texto: "Recordatorio supremo diario")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Activado", isOn: $vicio.recordatorioActivo)
                        DatePicker("Hora", selection: hora, displayedComponents: .hourAndMinute)
                        Text("Hoy diría: «\(Libertad.mensaje(para: vicio, dia: vicio.diasLimpio))»")
                            .font(.caption)
                            .foregroundStyle(Tema.tenue)
                    }
                }

                TituloSeccion(texto: "Tu plan")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("¿Qué te dan ganas? (café, asado, estrés, amigos…)", text: $vicio.disparadores, axis: .vertical)
                        Divider().overlay(Color.white.opacity(0.1))
                        TextField("¿Qué harás en vez de eso? (caminar, agua, llamar…)", text: $vicio.planB, axis: .vertical)
                        Divider().overlay(Color.white.opacity(0.1))
                        HStack {
                            Text("Gasto diario que te ahorras")
                            Spacer()
                            TextField("$0", value: $vicio.ahorroDiario, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 110)
                        }
                    }
                    .font(.subheadline)
                }

                TituloSeccion(texto: "Tus detonantes")
                PatronVicio(vicio: vicio)

                TituloSeccion(texto: "Lo que gana tu cuerpo")
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Libertad.hitos(para: vicio), id: \.dias) { h in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: vicio.diasLimpio >= h.dias ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(vicio.diasLimpio >= h.dias ? Color.green : Tema.tenue)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(h.dias == 1 ? "1 día" : "\(h.dias) días").font(.caption.weight(.bold))
                                    Text(h.texto).font(.caption).foregroundStyle(Tema.tenue)
                                }
                            }
                        }
                        Text("Referencias generales de divulgación; no reemplazan a tu médico.")
                            .font(.caption2)
                            .foregroundStyle(Tema.tenue)
                    }
                }
            }
            .padding(16)
        }
        .background(FondoAnimado())
        .navigationTitle("Sin \(vicio.name.lowercased())")
        .fullScreenCover(isPresented: $sos) {
            TengoGanasView(vicio: vicio)
        }
        .onChange(of: fotoElegida) { _, item in
            guard let item else { return }
            Task { @MainActor in
                if let datos = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: datos) {
                    vicio.fotoMotivo = img.evidenciaJPEG(lado: 1200)
                    try? context.save()
                }
            }
        }
        .onDisappear {
            try? context.save()
            Libertad.programarRecordatorios(todos)
        }
    }
}

// MARK: - Botón de emergencia: "Tengo ganas"

struct TengoGanasView: View {
    let vicio: Vice
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var inicio = Date()
    @State private var inhalar = false
    @State private var fase = "Inhala"
    @State private var resistido = false
    @State private var detonante = ""

    private let duracion: Double = 600

    var body: some View {
        ZStack {
            if let datos = vicio.fotoMotivo, let img = UIImage(data: datos) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .overlay(Color.black.opacity(0.62).ignoresSafeArea())
            } else {
                FondoAnimado(color: .red)
            }

            ScrollView {
                VStack(spacing: 22) {
                    Text(vicio.porQue.isEmpty ? "Recuerda por qué empezaste" : "Por \(vicio.porQue)")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .padding(.top, 40)
                    Text(Libertad.mensaje(para: vicio, dia: Int(Date().timeIntervalSince1970 / 60)))
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.white.opacity(0.85))

                    // Respiración guiada
                    ZStack {
                        Circle()
                            .fill(Tema.dorado.opacity(0.18))
                            .frame(width: 200, height: 200)
                            .scaleEffect(inhalar ? 1.0 : 0.55)
                        Circle()
                            .stroke(Tema.dorado, lineWidth: 3)
                            .frame(width: 200, height: 200)
                            .scaleEffect(inhalar ? 1.0 : 0.55)
                        Text(fase).font(.title2.weight(.bold))
                    }
                    .frame(height: 220)

                    // Las ganas pasan: 10 minutos
                    TimelineView(.periodic(from: .now, by: 1)) { linea in
                        let pasado = linea.date.timeIntervalSince(inicio)
                        let resta = max(0, duracion - pasado)
                        VStack(spacing: 8) {
                            Text(resta > 0 ? String(format: "%d:%02d", Int(resta) / 60, Int(resta) % 60) : "Lo lograste")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            BarraProgreso(valor: pasado / duracion, color: .green)
                                .padding(.horizontal, 40)
                            Text("Las ganas suben y bajan solas en 10 a 15 minutos. No decidas nada hasta que esto termine.")
                                .font(.caption)
                                .foregroundStyle(Color.white.opacity(0.7))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                    }

                    if !vicio.planB.isEmpty {
                        Tarjeta {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Tu plan").font(.caption.weight(.bold)).foregroundStyle(Tema.dorado)
                                Text(vicio.planB)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Libertad.estrategias.prefix(5), id: \.titulo) { e in
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: e.icono).foregroundStyle(Tema.dorado).frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(e.titulo).font(.subheadline.weight(.semibold))
                                    Text(e.texto).font(.caption).foregroundStyle(Color.white.opacity(0.7))
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("¿Qué lo detonó?").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
                            ForEach(Detonantes.opciones, id: \.self) { d in
                                Button { detonante = d } label: {
                                    Text(d)
                                        .font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity, minHeight: 32)
                                        .background(detonante == d ? Tema.dorado : Color.white.opacity(0.1), in: Capsule())
                                        .foregroundStyle(detonante == d ? Color.black : Color.white)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        if !resistido {
                            resistido = true
                            Detonantes.registrar(vicio, detonante: detonante.isEmpty ? "Sin marcar" : detonante, resistio: true)
                            vicio.ganasResistidas += 1
                            context.insert(XPEvent(amount: 20, area: .disciplina, reason: "Resistí las ganas de \(vicio.name.lowercased())", evidencia: .neutra))
                            try? context.save()
                        }
                        dismiss()
                    } label: {
                        Text("Resistí · +20 XP")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.green, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button("Cerrar") { dismiss() }
                        .foregroundStyle(Color.white.opacity(0.7))
                        .padding(.bottom, 30)
                }
                .padding(.horizontal, 20)
            }
        }
        .preferredColorScheme(.dark)
        .task { await respirar() }
    }

    /// Ciclo 4-7-8 mientras la pantalla esté abierta.
    @MainActor
    private func respirar() async {
        while !Task.isCancelled {
            fase = "Inhala"
            withAnimation(.easeInOut(duration: 4)) { inhalar = true }
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            fase = "Aguanta"
            try? await Task.sleep(nanoseconds: 7_000_000_000)
            fase = "Bota"
            withAnimation(.easeInOut(duration: 8)) { inhalar = false }
            try? await Task.sleep(nanoseconds: 8_000_000_000)
        }
    }
}
