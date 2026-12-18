
import Foundation

enum RutaRaiz: Equatable {
    case cargando
    case noAutenticado
    case cuentaBloqueada
    case cambioPasswordObligatorio
    case principalAdmin(negocioId: String)
    case principalEmpleado(negocioId: String, empleadoId: String)
}

@MainActor
enum RootRouter {
    static func resolverRuta(session: SessionStore) -> RutaRaiz {
        if session.estaCargandoSesion {
            return .cargando
        }
        guard let uid = session.uid, !uid.isEmpty else {
            return .noAutenticado
        }
        if session.estado != .activo {
            return .cuentaBloqueada
        }
        if session.debeCambiarPassword {
            return .cambioPasswordObligatorio
        }
        guard let negocioId = session.negocioId, !negocioId.isEmpty else {
            return .noAutenticado
        }
        switch session.rol {
        case .administrador:
            return .principalAdmin(negocioId: negocioId)
        case .empleado:
            return .principalEmpleado(negocioId: negocioId, empleadoId: uid)
        case .none:
            return .noAutenticado
        }
    }
}
