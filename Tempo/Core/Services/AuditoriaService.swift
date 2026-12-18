
import Foundation
import FirebaseFirestore

final class AuditoriaService {
    func registrar(
        negocioId: String,
        usuarioId: String,
        accion: String,
        entidad: String,
        entidadId: String,
        valorNuevo: [String: String]? = nil
    ) async throws {
        let ref = FirestorePaths.auditoria(negocioId: negocioId).document()
        try await ref.setData(payload(
            usuarioId: usuarioId,
            accion: accion,
            entidad: entidad,
            entidadId: entidadId,
            valorNuevo: valorNuevo
        ))
    }

    func agregarABatch(
        _ batch: WriteBatch,
        negocioId: String,
        usuarioId: String,
        accion: String,
        entidad: String,
        entidadId: String,
        valorNuevo: [String: String]? = nil
    ) {
        let ref = FirestorePaths.auditoria(negocioId: negocioId).document()
        batch.setData(payload(
            usuarioId: usuarioId,
            accion: accion,
            entidad: entidad,
            entidadId: entidadId,
            valorNuevo: valorNuevo
        ), forDocument: ref)
    }

    func agregarATransaccion(
        _ transaction: Transaction,
        negocioId: String,
        usuarioId: String,
        accion: String,
        entidad: String,
        entidadId: String,
        valorNuevo: [String: String]? = nil,
        documentoId: String? = nil
    ) {
        let coleccion = FirestorePaths.auditoria(negocioId: negocioId)
        let ref = documentoId.map { coleccion.document($0) } ?? coleccion.document()
        transaction.setData(payload(
            usuarioId: usuarioId,
            accion: accion,
            entidad: entidad,
            entidadId: entidadId,
            valorNuevo: valorNuevo
        ), forDocument: ref)
    }

    private func payload(
        usuarioId: String,
        accion: String,
        entidad: String,
        entidadId: String,
        valorNuevo: [String: String]?
    ) -> [String: Any] {
        var data: [String: Any] = [
            "accion": accion,
            "entidad": entidad,
            "entidadId": entidadId,
            "usuarioId": usuarioId,
            "fechaHora": FieldValue.serverTimestamp()
        ]
        if let valorNuevo {
            data["valorNuevo"] = valorNuevo
        }
        return data
    }
}
