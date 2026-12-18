
import Foundation

enum AccionSolicitud {
    case aceptarCompanero
    case rechazarCompanero
    case aprobarAdmin
    case rechazarAdmin
    case cancelarSolicitante
    case marcarVencida
}

enum SolicitudEstado {
    static func siguienteEstado(
        actual: EstadoSolicitud,
        accion: AccionSolicitud,
        rolActor: RolUsuario?,
        esSolicitante: Bool,
        esCompanero: Bool,
        ahora: Date = Date(),
        fechaLimite: Date
    ) throws -> EstadoSolicitud {
        if actual.esPendiente && ahora > fechaLimite {
            switch accion {
            case .marcarVencida:
                return .vencida
            case .cancelarSolicitante where esSolicitante:
                return .vencida
            default:
                throw TempoError.solicitudVencida
            }
        }

        switch (actual, accion) {
        case (.pendienteCompanero, .aceptarCompanero) where esCompanero:
            return .pendienteAdministrador

        case (.pendienteCompanero, .rechazarCompanero) where esCompanero:
            return .rechazadaCompanero

        case (.pendienteAdministrador, .aprobarAdmin) where rolActor == .administrador:
            return .aprobada

        case (.pendienteAdministrador, .rechazarAdmin) where rolActor == .administrador:
            return .rechazadaAdministrador

        case let (estado, .cancelarSolicitante) where estado.esPendiente && esSolicitante:
            return .cancelada

        case let (estado, .marcarVencida) where estado.esPendiente && ahora > fechaLimite:
            return .vencida

        default:
            throw TempoError.transicionInvalida
        }
    }
}
