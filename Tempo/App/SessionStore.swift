import Foundation
import Combine

@MainActor
final class SessionStore: ObservableObject {
    @Published var uid: String?
    @Published var email: String?
    @Published var rol: RolUsuario?
    @Published var negocioId: String?
    @Published var estado: EstadoCuenta?
    @Published var debeCambiarPassword: Bool = false
    @Published var estaCargandoSesion: Bool = true

    func actualizar(desde usuario: UsuarioCuenta?) {
        guard let usuario else {
            limpiar()
            return
        }
        self.uid = usuario.id
        self.email = usuario.email
        self.rol = usuario.rol
        self.negocioId = usuario.negocioId
        self.estado = usuario.estado
        self.debeCambiarPassword = usuario.debeCambiarPassword
        self.estaCargandoSesion = false
    }

    func limpiar() {
        self.uid = nil
        self.email = nil
        self.rol = nil
        self.negocioId = nil
        self.estado = nil
        self.debeCambiarPassword = false
        self.estaCargandoSesion = false
    }
}
