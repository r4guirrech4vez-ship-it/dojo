import WidgetKit
import SwiftUI
import ActivityKit

struct ActividadSesionWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SesionAtributos.self) { ctx in
            HStack(spacing: 14) {
                Image(systemName: ctx.attributes.icono)
                    .font(.title)
                    .foregroundStyle(ColoresCinturon.dorado)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dojo · \(ctx.attributes.categoria)").font(.headline)
                    Text(ctx.state.lugar.isEmpty ? "\(ctx.attributes.xpPorHora) XP/h" : "\(ctx.state.lugar) · \(ctx.attributes.xpPorHora) XP/h")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(ctx.state.inicio, style: .timer)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: 120, alignment: .trailing)
            }
            .padding(16)
            .foregroundStyle(.white)
            .activityBackgroundTint(Color(red: 0.06, green: 0.07, blue: 0.11))
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(ctx.attributes.categoria, systemImage: ctx.attributes.icono)
                        .foregroundStyle(ColoresCinturon.dorado)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(ctx.state.inicio, style: .timer).monospacedDigit().font(.title3.weight(.bold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(ctx.state.lugar.isEmpty ? "Cronómetro de Dojo" : "En \(ctx.state.lugar)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: ctx.attributes.icono).foregroundStyle(ColoresCinturon.dorado)
            } compactTrailing: {
                Text(ctx.state.inicio, style: .timer).monospacedDigit().frame(maxWidth: 52)
            } minimal: {
                Image(systemName: "stopwatch.fill").foregroundStyle(ColoresCinturon.dorado)
            }
        }
    }
}
