import Foundation

@main
enum JornadaXPTests {
    static func main() {
        var chile = Calendar(identifier: .gregorian)
        chile.timeZone = TimeZone(identifier: "America/Santiago")!

        func fecha(_ mes: Int, _ dia: Int, _ hora: Int, _ minuto: Int = 0) -> Date {
            chile.date(from: DateComponents(year: 2026, month: mes, day: dia, hour: hora, minute: minuto))!
        }

        let inicio = fecha(12, 3, 23, 30)
        let fin = fecha(12, 4, 0, 25)
        let tramos = JornadaXP.tramos(desde: inicio, hasta: fin, minutos: 55,
                                      xpPorHora: 35, calendario: chile)
        precondition(tramos.map(\.minutos) == [30, 25])
        precondition(tramos.map(\.xp) == [17, 15])
        precondition(chile.isDate(tramos[0].fecha, inSameDayAs: inicio))
        precondition(chile.isDate(tramos[1].fecha, inSameDayAs: fin))

        let hastaMedianoche = JornadaXP.tramos(desde: inicio, hasta: fecha(12, 4, 0), minutos: 30,
                                              xpPorHora: 40, calendario: chile)
        precondition(hastaMedianoche.count == 1 && hastaMedianoche[0].xp == 20)
        precondition(chile.isDate(hastaMedianoche[0].fecha, inSameDayAs: inicio))

        let mismoDia = JornadaXP.tramos(desde: fecha(12, 4, 8), hasta: fecha(12, 4, 9), minutos: 60,
                                        xpPorHora: 40, calendario: chile)
        precondition(mismoDia.count == 1 && mismoDia[0].fecha == fecha(12, 4, 9) && mismoDia[0].xp == 40)

        let largo = JornadaXP.tramos(desde: inicio, hasta: fecha(12, 5, 7), minutos: 960,
                                      xpPorHora: -10, calendario: chile)
        precondition(largo.count == 3 && largo.reduce(0) { $0 + $1.minutos } == 960)
        precondition(largo.reduce(0) { $0 + $1.xp } == -160)

        let cambioHora = fecha(9, 6, 12)
        let intervalo = chile.dateInterval(of: .day, for: cambioHora)!
        precondition(intervalo.duration == 23 * 3600)
        let cierre = JornadaXP.finContable(del: cambioHora, calendario: chile)
        precondition(chile.isDate(cierre, inSameDayAs: cambioHora))
        precondition(cierre == intervalo.end.addingTimeInterval(-60))

        print("XP diaria: medianoche, redondeo, sesiones largas y cambio de hora en Chile verificados.")
    }
}
