import Foundation
import FirebaseFirestore

struct Turno: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var negocioId: String?
    var empleadoId: String
    var tipoTurnoId: String
    var tipoNombre: String
    var fechaInicio: Date
    var duracionHoras: Double
    var fechaFin: Date?
    var estado: EstadoTurno
    var version: Int
    var creadoPor: String
    var fechaPublicacion: Date?
    var updatedAt: Date?

    var fechaFinCalculada: Date {
        fechaInicio.addingTimeInterval(duracionHoras * 3600)
    }
}
