import Foundation

enum TempoError: LocalizedError, Equatable {
    case sinConexion
    case conflictoDeVersion
    case validacionFallida([String])
    case sinPermiso
    case cuentaInactiva
    case transicionInvalida
    case solicitudVencida
    case noAutenticado
    case fueraDeGeozona(distanciaMetros: Double)
    case archivoMuyGrande(maxBytes: Int)
    case datosInvalidos(String)

    var errorDescription: String? {
        switch self {
        case .sinConexion:
            return "Esta acción requiere conexión a internet."
        case .conflictoDeVersion:
            return "Los datos cambiaron mientras revisabas. Actualiza e intenta de nuevo."
        case .validacionFallida(let errores):
            return errores.isEmpty ? "No se pudo validar el turno." : errores.joined(separator: "\n")
        case .sinPermiso:
            return "No tienes permisos para realizar esta acción."
        case .cuentaInactiva:
            return "Tu cuenta está inactiva. Contacta al administrador."
        case .transicionInvalida:
            return "El estado actual no permite realizar esta operación."
        case .solicitudVencida:
            return "La solicitud superó su fecha límite y ha vencido."
        case .noAutenticado:
            return "Debes iniciar sesión para continuar."
        case .fueraDeGeozona(let distancia):
            return "Estás fuera de la zona permitida (\(Int(distancia)) m). Usa marcación manual con motivo."
        case .archivoMuyGrande(let maxBytes):
            return "El archivo supera el tamaño máximo permitido (\(maxBytes / 1024) KB)."
        case .datosInvalidos(let mensaje):
            return mensaje
        }
    }
}
