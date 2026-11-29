import SwiftUI

struct AvisosView: View {
    @State private var peligro = Notifier.avisosPeligro
    @State private var alarmaCierre = Alarmas.cierreActiva
    @State private var horaCierre: Date = {
        let d = UserDefaults.standard
        let h = d.object(forKey: "alarmaCierreHora") as? Int ?? 21
        let m = d.object(forKey: "alarmaCierreMinuto") as? Int ?? 30
        return Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }()
    @State private var mensaje: String?
    @Environment(\.modelContext) private var context

    var body: some View {
        List {
            Section {
                Toggle("Avisos de \"vas perdiendo el día\"", isOn: $peligro)
                    .onChange(of: peligro) { _, nuevo in
                        Notifier.avisosPeligro = nuevo
                        Notifier.programarPeligro(xpHoy: Game.xpDeHoy(en: context))
                    }
            } footer: {
                Text("A las 18:00 y 20:30, solo si ese día todavía no llegas a \(Game.metaDiaria) XP.")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                Toggle("Alarma diaria de cierre", isOn: $alarmaCierre)
                    .disabled(!Alarmas.disponibles)
                DatePicker("Hora", selection: $horaCierre, displayedComponents: .hourAndMinute)
                    .disabled(!Alarmas.disponibles)
                if let mensaje {
                    Text(mensaje).font(.footnote).foregroundStyle(.orange)
                }
            } header: {
                Text("Alarma")
            } footer: {
                Text(Alarmas.disponibles
                     ? "Suena como alarma a pantalla completa, aunque el iPhone esté en silencio, para que registres tus 24 horas."
                     : "Las alarmas necesitan iOS 26.")
            }
            .listRowBackground(Tema.tarjeta)
            .onChange(of: alarmaCierre) { _, _ in aplicarAlarma() }
            .onChange(of: horaCierre) { _, _ in if alarmaCierre { aplicarAlarma() } }

            Section {
                Text("Las tareas con hora pueden tener aviso insistente (se repite a los 10 y 20 minutos) o alarma. Se elige al crear la tarea.")
                    .font(.footnote)
                    .foregroundStyle(Tema.tenue)
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Avisos y alarmas")
    }

    private func aplicarAlarma() {
        mensaje = nil
        guard alarmaCierre else {
            Alarmas.desactivarCierre()
            return
        }
        let c = Calendar.current.dateComponents([.hour, .minute], from: horaCierre)
        let h = c.hour ?? 21
        let m = c.minute ?? 30
        UserDefaults.standard.set(h, forKey: "alarmaCierreHora")
        UserDefaults.standard.set(m, forKey: "alarmaCierreMinuto")
        Task { @MainActor in
            let ok = await Alarmas.activarCierre(hora: h, minuto: m)
            if !ok {
                alarmaCierre = false
                mensaje = "No se pudo activar. Revisa que Dojo tenga permiso de alarmas en Ajustes."
            }
        }
    }
}
