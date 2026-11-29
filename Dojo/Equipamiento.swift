import SwiftUI

/// Dónde entrenas y qué implementos tienes en casa.
enum Equipamiento {
    static let claveLugar = "lugarEntreno"
    static let claveMio = "miEquipo"
    static let porDefecto = "Tatami"

    /// Todo lo que usa la biblioteca (menos "Sin equipo").
    static let todos: [String] = ["Tatami", "Mancuernas", "Kettlebell", "Barra", "Barra fija", "Paralelas",
                                  "Banda", "Cuerda", "Rueda", "Bicicleta", "Máquina", "Piscina", "Consola"]

    static func icono(_ e: String) -> String {
        switch e {
        case "Tatami": return "square.grid.3x3.fill"
        case "Mancuernas", "Kettlebell", "Barra": return "dumbbell.fill"
        case "Barra fija", "Paralelas": return "figure.gymnastics"
        case "Banda": return "lasso"
        case "Cuerda": return "figure.jumprope"
        case "Rueda": return "circle.circle"
        case "Bicicleta": return "bicycle"
        case "Máquina": return "gearshape.2.fill"
        case "Piscina": return "figure.pool.swim"
        case "Consola": return "gamecontroller.fill"
        default: return "questionmark.circle"
        }
    }

    static func ayuda(_ e: String) -> String {
        switch e {
        case "Tatami": return "Una alfombra gruesa o una colchoneta sirve."
        case "Barra": return "Barra olímpica o de discos."
        case "Barra fija": return "Barra de dominadas en una puerta o en una plaza."
        case "Paralelas": return "Dos sillas firmes también sirven."
        case "Máquina": return "Poleas, prensa, remo: casi solo en gimnasio."
        case "Consola": return "Juegos activos: boxeo, fitness, baile, deportes."
        default: return ""
        }
    }

    static func conjunto(_ texto: String) -> Set<String> {
        Set(texto.split(separator: "|").map(String.init).filter { !$0.isEmpty })
    }

    static func texto(_ conjunto: Set<String>) -> String {
        conjunto.sorted().joined(separator: "|")
    }

    /// Lo que puedes usar hoy: en el gimnasio, todo; en casa, lo que marcaste.
    static func disponibles(lugar: String, mio: String) -> Set<String> {
        lugar == "gimnasio" ? Set(todos) : conjunto(mio)
    }

    static func disponibles() -> Set<String> {
        let d = UserDefaults.standard
        return disponibles(lugar: d.string(forKey: claveLugar) ?? "casa", mio: d.string(forKey: claveMio) ?? porDefecto)
    }
}

extension Ejercicio {
    func disponible(con equipo: Set<String>) -> Bool {
        self.equipo == "Sin equipo" || equipo.contains(self.equipo)
    }
}

extension Entrenador {
    /// Reemplazos pensados a mano: mismo músculo y mismo objetivo, con menos implementos.
    static let reemplazos: [String: [String]] = [
        "Dominadas con toalla": ["Remo invertido", "Torsión de toalla", "Superman"],
        "Dominadas": ["Remo invertido", "Dominada australiana", "Superman"],
        "Dominadas supinas": ["Remo invertido", "Dominada australiana"],
        "Dominadas negativas": ["Remo invertido", "Dominada australiana"],
        "Colgarse de la barra": ["Torsión de toalla"],
        "Jalón al pecho": ["Dominadas", "Remo invertido"],
        "Remo con barra": ["Remo con mancuerna a una mano", "Remo invertido"],
        "Remo con mancuerna a una mano": ["Remo invertido"],
        "Peso muerto": ["Peso muerto rumano", "Puente de glúteos", "Superman"],
        "Peso muerto rumano": ["Puente de glúteos", "Superman"],
        "Face pull": ["Pájaros (deltoide posterior)", "Superman"],
        "Press de banca con barra": ["Press de banca con mancuernas", "Flexiones de brazos"],
        "Press de banca con mancuernas": ["Flexiones de brazos"],
        "Press inclinado con mancuernas": ["Flexiones declinadas"],
        "Aperturas con mancuernas": ["Flexiones de brazos"],
        "Cruce de poleas": ["Aperturas con mancuernas", "Flexiones de brazos"],
        "Fondos en paralelas": ["Fondos en banco", "Flexiones diamante"],
        "Sentadilla con barra": ["Sentadilla goblet", "Sentadilla búlgara", "Sentadilla"],
        "Sentadilla goblet": ["Sentadilla", "Sentadilla con salto"],
        "Sentadilla búlgara": ["Zancadas", "Step up al cajón"],
        "Prensa de piernas": ["Sentadilla goblet", "Sentadilla"],
        "Hip thrust con barra": ["Puente de glúteos"],
        "Curl femoral": ["Peso muerto rumano", "Puente de glúteos"],
        "Swing con kettlebell": ["Sentadilla con salto", "Puente de glúteos"],
        "Press militar": ["Press de hombros con mancuernas", "Pike push up"],
        "Press de hombros con mancuernas": ["Pike push up"],
        "Elevaciones laterales": ["Pike push up"],
        "Pájaros (deltoide posterior)": ["Superman"],
        "Rotación externa con banda": ["Estiramiento de hombros con palo"],
        "Paseo del granjero": ["Torsión de toalla", "Plancha"],
        "Curl de bíceps con mancuernas": ["Remo invertido", "Torsión de toalla"],
        "Curl martillo": ["Remo invertido", "Torsión de toalla"],
        "Extensión de tríceps sobre la cabeza": ["Fondos en banco", "Flexiones diamante"],
        "Curl de muñeca": ["Torsión de toalla"],
        "Elevación de piernas colgado": ["Elevación de piernas"],
        "Rueda abdominal": ["Plancha", "Escaladores"],
        "Saltar la cuerda": ["Jumping jacks", "Rodillas arriba"],
        "Bicicleta": ["Trote", "Escalera o cerro"],
        "Remo ergómetro": ["Burpees", "Escaladores"],
        "Natación": ["Trote", "Burpees"],
        "Muscle up asistido": ["Flexiones explosivas", "Remo invertido"],
        "L-sit": ["Hollow hold", "Elevación de piernas"],
        "Boxeo en consola": ["Shadow boxing", "Burpees"],
        "Juego de fitness en consola": ["Burpees", "Jumping jacks"],
        "Juego de baile en consola": ["Jumping jacks", "Rodillas arriba"],
        "Deportes en consola (tenis, bolos, esgrima)": ["Jumping jacks", "Shadow boxing"]
    ]

    /// Opciones que sí puedes hacer en vez de `e`, de mejor a peor.
    static func alternativas(para e: Ejercicio, con equipo: Set<String>, evitando: Set<String> = []) -> [Ejercicio] {
        var lista: [Ejercicio] = []
        var vistos: Set<String> = [e.nombre]
        for n in reemplazos[e.nombre] ?? [] {
            if let x = Ejercicio.buscar(n), x.disponible(con: equipo), !vistos.contains(n) {
                lista.append(x)
                vistos.insert(n)
            }
        }
        let mismoGrupo = CatalogoEjercicios.todos
            .filter { $0.grupo == e.grupo && $0.disponible(con: equipo) && !vistos.contains($0.nombre) }
            .sorted { a, b in
                let da = abs(a.nivel - e.nivel), db = abs(b.nivel - e.nivel)
                if da != db { return da < db }
                return (a.equipo == "Sin equipo" ? 0 : 1) < (b.equipo == "Sin equipo" ? 0 : 1)
            }
        lista += mismoGrupo
        // Lo que ya está en el plan va al final para no repetir.
        return lista.filter { !evitando.contains($0.nombre) } + lista.filter { evitando.contains($0.nombre) }
    }

    /// El mejor reemplazo automático, o nil si no hay nada posible.
    static func alternativa(para e: Ejercicio, con equipo: Set<String>, evitando: Set<String> = []) -> Ejercicio? {
        alternativas(para: e, con: equipo, evitando: evitando).first
    }

    /// Cuántos ejercicios del plan se cambiarían con tu equipo.
    static func cambios(en plan: PlanEntreno, con equipo: Set<String>) -> Int {
        plan.items.filter { item in
            guard let e = Ejercicio.buscar(item.ejercicio) else { return false }
            return !e.disponible(con: equipo)
        }.count
    }
}

// MARK: - Elegir equipamiento

struct MiEquipoView: View {
    @AppStorage(Equipamiento.claveMio) private var mio = Equipamiento.porDefecto

    var body: some View {
        let actual = Equipamiento.conjunto(mio)
        List {
            Section {
                ForEach(Equipamiento.todos, id: \.self) { e in
                    Toggle(isOn: Binding(
                        get: { actual.contains(e) },
                        set: { on in
                            var s = Equipamiento.conjunto(mio)
                            if on { s.insert(e) } else { s.remove(e) }
                            mio = Equipamiento.texto(s)
                        })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(e, systemImage: Equipamiento.icono(e))
                            let n = CatalogoEjercicios.todos.filter { $0.equipo == e }.count
                            Text("\(n) ejercicios" + (Equipamiento.ayuda(e).isEmpty ? "" : " · \(Equipamiento.ayuda(e))"))
                                .font(.caption)
                                .foregroundStyle(Tema.tenue)
                        }
                    }
                    .tint(Tema.dorado)
                }
            } footer: {
                Text("Marca solo lo que tienes en la casa. Los ejercicios que necesitan otra cosa se cambian solos por uno equivalente. En modo Gimnasio se usa todo.")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                let posibles = CatalogoEjercicios.todos.filter { $0.disponible(con: actual) }.count
                Label("Puedes hacer \(posibles) de \(CatalogoEjercicios.todos.count) ejercicios", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Mi equipamiento")
        .navigationBarTitleDisplayMode(.inline)
    }
}
