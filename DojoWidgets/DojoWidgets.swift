import WidgetKit
import SwiftUI

struct EntradaDojo: TimelineEntry {
    let date: Date
    let datos: DatosWidget?
}

struct ProveedorDojo: TimelineProvider {
    func placeholder(in context: Context) -> EntradaDojo {
        EntradaDojo(date: Date(), datos: .ejemplo)
    }

    func getSnapshot(in context: Context, completion: @escaping (EntradaDojo) -> Void) {
        completion(EntradaDojo(date: Date(), datos: context.isPreview ? .ejemplo : DatosWidget.leer()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EntradaDojo>) -> Void) {
        let ahora = Date()
        let manana = Calendar.current.startOfDay(for: ahora.addingTimeInterval(86_400))
        let entradas = [EntradaDojo(date: ahora, datos: DatosWidget.leer()),
                        EntradaDojo(date: manana, datos: DatosWidget.leer())]
        completion(Timeline(entries: entradas, policy: .after(ahora.addingTimeInterval(1800))))
    }
}

// MARK: - Piezas

struct AnilloWidget: View {
    let xp: Int
    let meta: Int
    var grosor: CGFloat = 9

    var body: some View {
        let avance = min(1, Double(max(0, xp)) / Double(max(1, meta)))
        let cumplido = xp >= meta
        ZStack {
            Circle().stroke(Color.white.opacity(0.12), lineWidth: grosor)
            Circle()
                .trim(from: 0, to: max(0.01, avance))
                .stroke(AngularGradient(colors: cumplido ? [.green, .mint, .green] : [.orange, ColoresCinturon.dorado, .yellow],
                                        center: .center),
                        style: StrokeStyle(lineWidth: grosor, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(xp)").font(.system(size: 22, weight: .bold, design: .rounded)).monospacedDigit()
                Text(cumplido ? "cumplido" : "de \(meta)").font(.system(size: 9, weight: .medium)).foregroundStyle(.secondary)
            }
        }
    }
}

struct CinturonWidget: View {
    let cinturon: Int
    let grados: Int

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(ColoresCinturon.tela(cinturon))
            HStack(spacing: 3) {
                ForEach(0..<grados, id: \.self) { _ in
                    Rectangle().fill(Color.white).frame(width: 3)
                }
            }
            .padding(.horizontal, 5)
            .frame(width: 34, alignment: .trailing)
            .frame(maxHeight: .infinity)
            .background(ColoresCinturon.barra(cinturon))
            Rectangle().fill(ColoresCinturon.tela(cinturon)).frame(width: 8)
        }
        .frame(height: 12)
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.white.opacity(0.2), lineWidth: 0.5))
    }
}

struct SinDatos: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "figure.martial.arts").font(.title2).foregroundStyle(ColoresCinturon.dorado)
            Text("Abre Dojo para cargar tus datos").font(.caption2).multilineTextAlignment(.center).foregroundStyle(.secondary)
            Text(DatosWidget.grupoFunciona ? "Grupo OK" : "Grupo no disponible")
                .font(.system(size: 8)).foregroundStyle(DatosWidget.grupoFunciona ? Color.green : Color.orange)
        }
    }
}

// MARK: - Widget principal (inicio)

struct VistaDojo: View {
    @Environment(\.widgetFamily) private var familia
    let entrada: EntradaDojo

    var body: some View {
        Group {
            if let d = entrada.datos {
                switch familia {
                case .systemSmall: pequeno(d)
                case .systemMedium: mediano(d)
                case .systemLarge: grande(d)
                case .accessoryCircular: circular(d)
                case .accessoryRectangular: rectangular(d)
                case .accessoryInline: Text("🔥 \(d.racha) · \(d.xpVigente)/\(d.meta) XP")
                default: pequeno(d)
                }
            } else {
                SinDatos()
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.07, green: 0.08, blue: 0.13), Color(red: 0.03, green: 0.03, blue: 0.06)],
                           startPoint: .top, endPoint: .bottom)
        }
    }

    private func pequeno(_ d: DatosWidget) -> some View {
        VStack(spacing: 8) {
            AnilloWidget(xp: d.xpVigente, meta: d.meta).frame(width: 78, height: 78)
            HStack(spacing: 4) {
                Image(systemName: "flame.fill").foregroundStyle(.orange)
                Text("\(d.racha) días").font(.caption.weight(.semibold))
            }
            CinturonWidget(cinturon: d.cinturon, grados: d.grados)
        }
        .foregroundStyle(.white)
    }

    private func mediano(_ d: DatosWidget) -> some View {
        HStack(spacing: 14) {
            VStack(spacing: 6) {
                AnilloWidget(xp: d.xpVigente, meta: d.meta).frame(width: 84, height: 84)
                HStack(spacing: 3) {
                    Image(systemName: "flame.fill").foregroundStyle(.orange)
                    Text("\(d.racha)").font(.caption.weight(.bold))
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(d.rangoTitulo).font(.caption.weight(.bold)).lineLimit(1)
                CinturonWidget(cinturon: d.cinturon, grados: d.grados)
                if d.pendientes.isEmpty {
                    Text("Sin tareas pendientes").font(.caption2).foregroundStyle(.secondary)
                } else {
                    ForEach(d.pendientes.prefix(3), id: \.self) { t in
                        Label(t, systemImage: "circle").font(.caption2).lineLimit(1)
                    }
                }
            }
        }
        .foregroundStyle(.white)
    }

    private func grande(_ d: DatosWidget) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                AnilloWidget(xp: d.xpVigente, meta: d.meta, grosor: 11).frame(width: 100, height: 100)
                VStack(alignment: .leading, spacing: 6) {
                    Text(d.rangoTitulo).font(.subheadline.weight(.bold))
                    CinturonWidget(cinturon: d.cinturon, grados: d.grados)
                    HStack(spacing: 12) {
                        Label("\(d.racha)", systemImage: "flame.fill").foregroundStyle(.orange)
                        Label("\(d.consistencia30)/30", systemImage: "calendar")
                        Label("\(d.evidencia)%", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
                    }
                    .font(.caption.weight(.semibold))
                }
            }
            Text("PENDIENTES").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            ForEach(d.pendientes.prefix(5), id: \.self) { t in
                Label(t, systemImage: "circle").font(.footnote).lineLimit(1)
            }
            Spacer(minLength: 0)
            if !d.vicio.isEmpty {
                Label("\(d.diasLimpio) días sin \(d.vicio)\(d.porQue.isEmpty ? "" : " · por \(d.porQue)")", systemImage: "shield.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ColoresCinturon.dorado)
                    .lineLimit(2)
            }
        }
        .foregroundStyle(.white)
    }

    private func circular(_ d: DatosWidget) -> some View {
        Gauge(value: Double(min(d.xpVigente, d.meta)), in: 0...Double(max(1, d.meta))) {
            Image(systemName: "figure.martial.arts")
        } currentValueLabel: {
            Text("\(d.xpVigente)")
        }
        .gaugeStyle(.accessoryCircular)
    }

    private func rectangular(_ d: DatosWidget) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Dojo · 🔥 \(d.racha)").font(.headline)
            Text("\(d.xpVigente) de \(d.meta) XP hoy")
            if let t = d.pendientes.first { Text("→ \(t)").lineLimit(1) }
        }
    }
}

struct WidgetDojo: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WidgetDojo", provider: ProveedorDojo()) { entrada in
            VistaDojo(entrada: entrada)
        }
        .configurationDisplayName("Dojo")
        .description("Tu XP del día, racha, cinturón y tareas pendientes.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Widget de vicios (tu por qué)

struct VistaLibertad: View {
    let entrada: EntradaDojo

    var body: some View {
        Group {
            if let d = entrada.datos, !d.vicio.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "shield.fill").foregroundStyle(ColoresCinturon.dorado)
                    Text("\(d.diasLimpio)").font(.system(size: 36, weight: .bold, design: .rounded))
                    Text("días sin \(d.vicio)").font(.caption2).foregroundStyle(.secondary)
                    if !d.porQue.isEmpty {
                        Text("Por \(d.porQue)").font(.caption2.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2)
                            .foregroundStyle(Color(red: 1.0, green: 0.5, blue: 0.55))
                    }
                }
                .foregroundStyle(.white)
            } else {
                SinDatos()
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.12, green: 0.05, blue: 0.08), Color(red: 0.03, green: 0.03, blue: 0.06)],
                           startPoint: .top, endPoint: .bottom)
        }
    }
}

struct WidgetLibertad: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WidgetLibertad", provider: ProveedorDojo()) { entrada in
            VistaLibertad(entrada: entrada)
        }
        .configurationDisplayName("Sin vicios")
        .description("Días limpio y tu por qué, siempre a la vista.")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct DojoWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WidgetDojo()
        WidgetLibertad()
        ActividadSesionWidget()
    }
}
