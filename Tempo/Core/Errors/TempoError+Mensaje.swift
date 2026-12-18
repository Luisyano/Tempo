
import Foundation

extension TempoError {
    func mensajeUsuario(paraMarcacion: Bool = false) -> String {
        switch self {
        case .sinConexion:
            if paraMarcacion {
                return "Sin conexión. Tus marcaciones se guardan y se enviarán después."
            }
            return "Esta acción necesita conexión."
        case .conflictoDeVersion:
            return "El turno cambió mientras decidías. Revísalo de nuevo."
        case .validacionFallida(let bloqueos):
            return bloqueos.isEmpty ? "No se pudo validar el turno." : bloqueos.joined(separator: " · ")
        case .sinPermiso:
            return "No tienes permiso para esta acción."
        case .cuentaInactiva:
            return "Tu cuenta está inactiva. Contacta al administrador."
        case .transicionInvalida:
            return "El estado actual no permite realizar esta acción."
        case .solicitudVencida:
            return "La solicitud ya venció."
        case .noAutenticado:
            return "Inicia sesión para continuar."
        case .fueraDeGeozona:
            return "Estás fuera de la zona permitida; puedes usar la marca manual con motivo."
        case .archivoMuyGrande:
            return "La foto o el audio pesa demasiado; vuelve a intentarlo con uno más corto."
        case .datosInvalidos(let detalle):
            return detalle.isEmpty ? "Revisa los datos ingresados." : detalle
        }
    }
}
