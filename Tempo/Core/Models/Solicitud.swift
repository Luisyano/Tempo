import Foundation
import FirebaseFirestore

struct Reasignacion: Codable, Hashable, Identifiable {
    var id: String { "\(turnoId)_\(empleadoOriginalId)_\(empleadoNuevoId)" }
    var turnoId: String
    var empleadoOriginalId: String
    var empleadoNuevoId: String
    var versionTurno: Int

    enum CodingKeys: String, CodingKey {
        case turnoId
        case empleadoOriginalId
        case empleadoNuevoId
        case versionTurno
    }
}

struct Solicitud: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var negocioId: String?
    var tipo: TipoSolicitud
    var solicitanteId: String
    var companeroId: String
    var participantesIds: [String]
    var reasignaciones: [Reasignacion]
    var motivoTexto: String
    var tieneAudio: Bool?
    var estado: EstadoSolicitud
    var fechaCreacion: Date
    var fechaLimite: Date
    var fechaRespuestaCompanero: Date?
    var fechaDecisionAdmin: Date?
    var fechaCancelacion: Date?
    var fechaVencimiento: Date?
    var decididoPor: String?
    var justificacionRechazo: String?
}
