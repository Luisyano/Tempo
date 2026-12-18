import Foundation
import FirebaseAuth

final class AuthRepository {
    private let usuarioRepository: UsuarioRepository

    init(usuarioRepository: UsuarioRepository = UsuarioRepository()) {
        self.usuarioRepository = usuarioRepository
    }

    var uidActual: String? {
        Auth.auth().currentUser?.uid
    }

    func iniciarSesion(email: String, password: String) async throws -> UsuarioCuenta {
        FirebaseSetup.configurarSiHaceFalta()
        let authResult = try await Auth.auth().signIn(withEmail: email.trimmed, password: password)
        let uid = authResult.user.uid

        guard let perfil = try await usuarioRepository.obtenerUsuario(uid: uid, confirmarServidor: true) else {
            try? Auth.auth().signOut()
            throw TempoError.datosInvalidos("La cuenta existe en Authentication, pero falta su perfil en Firestore (usuarios). Solicita al administrador que revise el registro.")
        }

        return perfil
    }

    func cambiarPassword(nuevaPassword: String) async throws {
        FirebaseSetup.configurarSiHaceFalta()
        guard let user = Auth.auth().currentUser else {
            throw TempoError.noAutenticado
        }
        try await user.updatePassword(to: nuevaPassword)
        do {
            try await usuarioRepository.actualizarDebeCambiarPassword(uid: user.uid, valor: false)
        } catch {
            // Authentication y Firestore no comparten una transacción.
            throw TempoError.datosInvalidos("La contraseña sí se actualizó en Authentication, pero no se pudo confirmar el perfil. Usa la NUEVA contraseña en el siguiente intento. " + FirebaseMensaje.explicar(error))
        }
    }

    func cerrarSesion() throws {
        FirebaseSetup.configurarSiHaceFalta()
        try Auth.auth().signOut()
    }
}
