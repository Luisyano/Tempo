import Foundation
import Combine

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var nuevaPassword: String = ""
    @Published var estaCargando: Bool = false
    @Published var mensajeError: String?

    private let authRepository: AuthRepository
    private let registroAdminService: RegistroAdminService
    private let sessionStore: SessionStore

    init(
        authRepository: AuthRepository = AuthRepository(),
        registroAdminService: RegistroAdminService = RegistroAdminService(),
        sessionStore: SessionStore
    ) {
        self.authRepository = authRepository
        self.registroAdminService = registroAdminService
        self.sessionStore = sessionStore
    }

    func login() async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }

        do {
            let usuario = try await authRepository.iniciarSesion(email: email, password: password)
            sessionStore.actualizar(desde: usuario)
        } catch let error as TempoError {
            mensajeError = error.errorDescription
        } catch {
            mensajeError = "No se pudo iniciar sesión. Verifica tus credenciales."
        }
    }

    func cambiarPasswordObligatorio() async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }

        do {
            try await authRepository.cambiarPassword(nuevaPassword: nuevaPassword)
            sessionStore.debeCambiarPassword = false
            nuevaPassword = ""
        } catch let error as TempoError {
            mensajeError = error.errorDescription
        } catch {
            mensajeError = "No se pudo actualizar la contraseña."
        }
    }

    func logout() {
        do {
            try authRepository.cerrarSesion()
            sessionStore.limpiar()
        } catch {
            mensajeError = "No se pudo cerrar sesión."
        }
    }
}
