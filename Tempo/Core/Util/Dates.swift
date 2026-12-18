
import Foundation

enum Dates {
    static func claveDia(_ date: Date, en timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func nombreDia(_ date: Date, en timeZone: TimeZone = .current) -> DiaSemana {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let weekday = calendar.component(.weekday, from: date) // 1 = domingo, 2 = lunes...
        switch weekday {
        case 2: return .lunes
        case 3: return .martes
        case 4: return .miercoles
        case 5: return .jueves
        case 6: return .viernes
        case 7: return .sabado
        default: return .domingo
        }
    }

    static func inicioDeSemana(de date: Date, en timeZone: TimeZone = .current) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2 // Lunes
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? date
    }

    static func finTurno(inicio: Date, duracionHoras: Double) -> Date {
        inicio.addingTimeInterval(duracionHoras * 3600)
    }

    static func haySolapamiento(
        inicioA: Date, finA: Date,
        inicioB: Date, finB: Date
    ) -> Bool {
        inicioA < finB && finA > inicioB
    }
}
