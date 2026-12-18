import Foundation
import FirebaseAuth

final class CrearCuentaService {
    func crearCuentaEmpleado(email: String, passwordTemporal: String) async throws -> String {
        let secondaryAuth = try FirebaseSetup.authSecundario()
        let result = try await secondaryAuth.createUser(withEmail: email.trimmed, password: passwordTemporal)
        let uid = result.user.uid
        return uid
    }

    func finalizarAlta() {
        if let auth = try? FirebaseSetup.authSecundario() { try? auth.signOut() }
    }

    func revertirAlta(uid: String) async -> Bool {
        guard let auth = try? FirebaseSetup.authSecundario(), let user = auth.currentUser, user.uid == uid else { return false }
        defer { try? auth.signOut() }
        do { try await user.delete(); return true }
        catch { return false }
    }
}
