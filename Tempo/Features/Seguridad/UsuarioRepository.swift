import Foundation
import FirebaseFirestore

final class UsuarioRepository {
    func obtenerUsuario(uid: String, confirmarServidor: Bool = false) async throws -> UsuarioCuenta? {
        let snapshot = try await FirestorePaths.usuario(uid: uid).getDocument(source: confirmarServidor ? .server : .default)
        guard snapshot.exists else { return nil }
        return try snapshot.data(as: UsuarioCuenta.self)
    }

    func escucharUsuario(uid: String, onChange: @escaping (Result<UsuarioCuenta?, Error>) -> Void) -> ListenerRegistration {
        FirestorePaths.usuario(uid: uid).addSnapshotListener { snapshot, error in
            if let error {
                onChange(.failure(error))
                return
            }
            guard let snapshot, snapshot.exists else {
                onChange(.success(nil))
                return
            }
            do {
                let usuario = try snapshot.data(as: UsuarioCuenta.self)
                onChange(.success(usuario))
            } catch {
                onChange(.failure(error))
            }
        }
    }

    func crearPerfilUsuario(_ usuario: UsuarioCuenta, uid: String) async throws {
        try FirestorePaths.usuario(uid: uid).setData(from: usuario)
    }

    func actualizarDebeCambiarPassword(uid: String, valor: Bool) async throws {
        try await FirestorePaths.usuario(uid: uid).updateData([
            "debeCambiarPassword": valor
        ])
    }
}
