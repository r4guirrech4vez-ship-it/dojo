import SwiftUI

struct SugerenciaTarea: Identifiable, Hashable {
    let titulo: String
    let area: Area
    let dificultad: Dificultad
    /// Veces que ya la creaste (0 si viene del catálogo).
    let veces: Int
    var id: String { Sugerencias.normalizar(titulo) }
}

enum Sugerencias {
    static func normalizar(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_CL"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func palabras(_ s: String) -> [String] {
        normalizar(s).split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
    }

    /// Cada palabra escrita debe ser el comienzo de alguna palabra de la tarea.
    /// Así "lavar auto" encuentra "Lavar el auto" pero no "Lavar la loza".
    static func coincide(_ consulta: String, con titulo: String) -> Bool {
        let q = palabras(consulta)
        guard !q.isEmpty else { return false }
        let t = palabras(titulo)
        return q.allSatisfy { p in t.contains { $0.hasPrefix(p) } }
    }

    /// Tus tareas anteriores agrupadas por título (la más usada primero), con su área y dificultad más reciente.
    static func historial(_ tareas: [TaskItem]) -> [SugerenciaTarea] {
        var grupos: [String: (tarea: TaskItem, veces: Int)] = [:]
        for t in tareas where t.rutinaClave.isEmpty {
            let k = normalizar(t.title)
            if let g = grupos[k] {
                grupos[k] = (g.tarea.createdAt > t.createdAt ? g.tarea : t, g.veces + 1)
            } else {
                grupos[k] = (t, 1)
            }
        }
        return grupos.values
            .sorted { $0.veces != $1.veces ? $0.veces > $1.veces : $0.tarea.createdAt > $1.tarea.createdAt }
            .map { SugerenciaTarea(titulo: $0.tarea.title, area: $0.tarea.area, dificultad: $0.tarea.dificultad, veces: $0.veces) }
    }

    /// Sugerencias para lo que estás escribiendo (o para el área elegida si aún no escribes).
    static func para(texto: String, area: Area?, tareas: [TaskItem], limite: Int = 6) -> [SugerenciaTarea] {
        let propias = historial(tareas)
        let catalogo = CatalogoTareas.todas.map { SugerenciaTarea(titulo: $0.titulo, area: $0.area, dificultad: $0.dificultad, veces: 0) }
        let limpio = normalizar(texto)
        var resultado: [SugerenciaTarea] = []
        var vistos = Set<String>()
        func agregar(_ s: SugerenciaTarea) {
            guard !vistos.contains(s.id), s.id != limpio else { return }
            vistos.insert(s.id)
            resultado.append(s)
        }
        if limpio.isEmpty {
            guard let area else { return [] }
            propias.filter { $0.area == area }.forEach(agregar)
            catalogo.filter { $0.area == area }.forEach(agregar)
        } else {
            propias.filter { coincide(texto, con: $0.titulo) }.forEach(agregar)
            catalogo.filter { coincide(texto, con: $0.titulo) }.forEach(agregar)
        }
        return Array(resultado.prefix(limite))
    }

    // MARK: Área según lo que escribes

    private static let claves: [(Area, [String])] = [
        (.hogar, ["lavar", "auto", "loza", "cocina", "cocinar", "aseo", "limpiar", "aspirar", "barrer", "trapear", "ropa", "planchar",
                  "basura", "patio", "pasto", "jardin", "regar", "ordenar", "reparar", "arreglar", "supermercado", "compras", "bano",
                  "pieza", "cama", "sabanas", "refrigerador", "horno", "ventanas", "perro", "gato", "mascota", "casa", "bodega",
                  "avispa", "nido", "plaga", "insecto", "fumigar", "raton", "cucaracha", "hormiga", "arana", "mosquito", "polilla",
                  "matar", "techo", "canaleta", "gotera", "pintar", "muro", "reja", "puerta", "llave", "enchufe", "calefont", "estufa"]),
        (.salud, ["gimnasio", "gym", "correr", "trotar", "entrenar", "jiu", "jitsu", "bjj", "pesas", "nadar", "bicicleta", "caminar",
                  "estirar", "yoga", "abdominales", "cardio", "medico", "doctor", "dentista", "remedio", "dormir", "agua", "dieta",
                  "fruta", "verdura", "ayuno", "meditar"]),
        (.familia, ["hijo", "hija", "hijos", "ninos", "esposa", "senora", "familia", "papa", "mama", "papas", "hermano", "hermana",
                    "abuelo", "abuela", "cumpleanos", "colegio", "apoderados", "cita", "paseo", "plaza"]),
        (.trabajo, ["trabajo", "oficina", "informe", "reunion", "cliente", "correo", "correos", "auditoria", "contabilidad", "balance",
                    "conciliacion", "estados", "remuneraciones", "factura", "facturas", "presentacion", "jefe", "proyecto", "cierre"]),
        (.finanzas, ["pagar", "pago", "banco", "cartola", "tarjeta", "deuda", "cuota", "ahorrar", "ahorro", "invertir", "apv",
                     "presupuesto", "gastos", "impuesto", "impuestos", "renta", "f29", "iva", "sii", "seguro", "cuenta", "cuentas", "boleta"]),
        (.mente, ["leer", "libro", "estudiar", "curso", "ingles", "aprender", "podcast", "documental", "escribir", "diario",
                  "guitarra", "piano", "ajedrez", "excel"]),
        (.disciplina, ["levantarme", "madrugar", "planificar", "redes", "celular", "postergar", "rutina"])
    ]

    /// Área probable por palabras clave; si coincide con una tarea tuya, usa la suya.
    static func areaProbable(para texto: String, tareas: [TaskItem]) -> (Area, Dificultad?)? {
        let limpio = normalizar(texto)
        guard limpio.count >= 3 else { return nil }
        if let propia = historial(tareas).first(where: { $0.id == limpio }) {
            return (propia.area, propia.dificultad)
        }
        let p = palabras(texto)
        var puntos: [Area: Int] = [:]
        for (area, lista) in claves {
            for w in p where lista.contains(where: { w.hasPrefix($0) || $0.hasPrefix(w) && w.count >= 4 }) {
                puntos[area, default: 0] += 1
            }
        }
        guard let mejor = puntos.max(by: { $0.value < $1.value }) else { return nil }
        return (mejor.key, nil)
    }
}

/// Lista de sugerencias tocables.
struct ListaSugerencias: View {
    let sugerencias: [SugerenciaTarea]
    let titulo: String
    let alElegir: (SugerenciaTarea) -> Void

    var body: some View {
        if !sugerencias.isEmpty {
            Section(titulo) {
                ForEach(sugerencias) { s in
                    Button {
                        alElegir(s)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: s.area.icono)
                                .foregroundStyle(s.area.color)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.titulo).foregroundStyle(.white)
                                Text(s.veces > 0 ? "La has creado \(s.veces) \(s.veces == 1 ? "vez" : "veces") · \(s.dificultad.nombre)" : "Sugerida · \(s.dificultad.nombre)")
                                    .font(.caption)
                                    .foregroundStyle(Tema.tenue)
                            }
                            Spacer()
                            Image(systemName: s.veces > 0 ? "clock.arrow.circlepath" : "sparkles")
                                .font(.caption)
                                .foregroundStyle(Tema.dorado)
                        }
                    }
                }
            }
        }
    }
}
