import Foundation
import FirebaseFirestore

/// Mantiene los enlaces de diagnóstico y los errores internos en la consola de Xcode,
/// sin mostrar URLs técnicas o datos sensibles a un colaborador.
enum FirebaseMensaje {
    static func explicar(_ error: Error, accion: String = "Completar la operación") -> String {
        if let tempo = error as? TempoError { return tempo.errorDescription ?? "No se pudo continuar." }
        if error is CancellationError { return "Operación cancelada." }
        let ns = error as NSError
        #if DEBUG
        print("[Tempo] \(accion): dominio=\(ns.domain) código=\(ns.code)")
        // Solo el vínculo de índice, no las credenciales ni el contenido de documentos.
        if ns.domain == "FIRFirestoreErrorDomain", ns.code == FirestoreErrorCode.failedPrecondition.rawValue,
           let url = enlaceIndice(ns.localizedDescription) { print("[Tempo] Crear índice: \(url)") }
        #endif
        if ns.domain == "FIRFirestoreErrorDomain" {
            switch ns.code {
            case FirestoreErrorCode.permissionDenied.rawValue:
                return "Firebase rechazó los permisos para esta operación. Verifica tu rol y las reglas de Tempo."
            case FirestoreErrorCode.failedPrecondition.rawValue:
                if enlaceIndice(ns.localizedDescription) != nil {
                    return "Falta un índice de Firestore o todavía se está compilando. Revisa Firebase → Firestore → Índices y vuelve a intentar."
                }
                return "Firebase requiere una configuración adicional. Consulta la consola de Xcode."
            case FirestoreErrorCode.unavailable.rawValue, FirestoreErrorCode.deadlineExceeded.rawValue:
                return "No se pudo conectar con Firebase. Comprueba tu conexión e intenta nuevamente."
            case FirestoreErrorCode.notFound.rawValue:
                return "No se encontró el registro solicitado. Actualiza la información."
            default:
                return "Firebase no pudo completar la operación (código \(ns.code)). Intenta nuevamente."
            }
        }
        if ns.domain == "FIRAuthErrorDomain" {
            switch ns.code {
            case 17007: return "Este correo ya tiene una cuenta en Firebase. Si no aparece en Equipo, revisa si falta su perfil de Tempo."
            case 17008: return "Escribe un correo electrónico válido."
            case 17026: return "La contraseña no cumple los requisitos de seguridad."
            case 17005: return "La cuenta está deshabilitada en Firebase Authentication."
            case 17011, 17009, 17004: return "No se pudo iniciar sesión. Comprueba el correo y la contraseña."
            case 17020: return "No hay conexión con Firebase Authentication."
            case 17010: return "Demasiados intentos. Espera un momento antes de volver a intentar."
            default: return "No se pudo completar la autenticación (código \(ns.code))."
            }
        }
        if error is DecodingError { return "Un registro tiene campos incompatibles con Tempo. Revisa su estructura en Firestore." }
        return error.localizedDescription
    }

    private static func enlaceIndice(_ mensaje: String) -> String? {
        guard let range = mensaje.range(of: #"https://console\.firebase\.google\.com/[^\s]+"#, options: .regularExpression) else { return nil }
        return String(mensaje[range])
    }
}
