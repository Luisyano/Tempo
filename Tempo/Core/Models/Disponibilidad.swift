import Foundation

struct DisponibilidadDia: Codable, Hashable, Identifiable {
    var id: String { diaSemana.rawValue }
    var diaSemana: DiaSemana
    var disponible: Bool
    var horaInicio: String?
    var horaFin: String?
    var nota: String?

    enum CodingKeys: String, CodingKey {
        case diaSemana
        case disponible
        case horaInicio
        case horaFin
        case nota
    }
}

struct Ausencia: Codable, Hashable, Identifiable {
    var id: String { "\(tipo)_\(fechaInicio)_\(fechaFin)" }
    var tipo: String
    var fechaInicio: String
    var fechaFin: String
    var motivo: String?
    var creadoPor: String

    enum CodingKeys: String, CodingKey {
        case tipo
        case fechaInicio
        case fechaFin
        case motivo
        case creadoPor
    }
}
