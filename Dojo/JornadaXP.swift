import Foundation

enum JornadaXP {
    struct Tramo {
        let fecha: Date
        let minutos: Int
        let xp: Int
    }

    /// Distribuye los minutos medidos por día y conserva la XP total, incluido el redondeo.
    static func tramos(desde inicio: Date, hasta fin: Date, minutos: Int, xpPorHora: Int,
                       calendario: Calendar = .current) -> [Tramo] {
        let duracion = fin.timeIntervalSince(inicio)
        guard minutos > 0, duracion > 0, !calendario.isDate(inicio, inSameDayAs: fin) else {
            return [Tramo(fecha: fin, minutos: minutos, xp: xpPorHora * minutos / 60)]
        }

        var resultado: [Tramo] = []
        var cursor = inicio
        var asignados = 0
        while cursor < fin {
            guard let intervalo = calendario.dateInterval(of: .day, for: cursor),
                  intervalo.end > cursor else {
                // Si no se puede determinar un límite civil, conserva el registro completo.
                return [Tramo(fecha: fin, minutos: minutos, xp: xpPorHora * minutos / 60)]
            }
            let limite = min(fin, intervalo.end)
            let acumulados = limite == fin ? minutos
                : Int((Double(minutos) * limite.timeIntervalSince(inicio) / duracion).rounded(.down))
            if acumulados > asignados {
                let fecha = limite == intervalo.end ? max(cursor, limite.addingTimeInterval(-1)) : limite
                let xp = xpPorHora * acumulados / 60 - xpPorHora * asignados / 60
                resultado.append(Tramo(fecha: fecha, minutos: acumulados - asignados, xp: xp))
                asignados = acumulados
            }
            cursor = limite
        }
        return resultado
    }

    static func finContable(del dia: Date, calendario: Calendar = .current) -> Date {
        calendario.dateInterval(of: .day, for: dia)?.end.addingTimeInterval(-60) ?? dia
    }
}
