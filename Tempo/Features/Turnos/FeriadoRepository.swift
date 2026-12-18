import Foundation
import FirebaseFirestore

final class FeriadoRepository {
    private let negocioId: String

    init(negocioId: String) {
        self.negocioId = negocioId
    }

    func listarFeriados() async throws -> [Feriado] {
        let snap = try await FirestorePaths.feriados(negocioId: negocioId)
            .order(by: "fecha", descending: false)
            .getDocuments()
        return try snap.documents.map { try $0.data(as: Feriado.self) }
    }

    func guardarFeriado(_ feriado: Feriado) async throws -> String {
        let col = FirestorePaths.feriados(negocioId: negocioId)
        let ref = feriado.id.map { col.document($0) } ?? col.document()
        var datos: [String: Any] = [
            "negocioId": negocioId, "nombre": feriado.nombre,
            "fecha": feriado.fecha, "pagoDoble": feriado.pagoDoble
        ]
        if let colorHex = feriado.colorHex { datos["colorHex"] = colorHex }
        try await ref.setData(datos, merge: true)
        return ref.documentID
    }

    func eliminarFeriado(feriadoId: String, adminId: String) async throws {
        let ref = FirestorePaths.feriados(negocioId: negocioId).document(feriadoId)
        _ = try await FirestorePaths.db().runTransaction { transaction, errorPointer in
            do {
                let snap = try transaction.getDocument(ref)
                guard snap.exists else { return nil }
                let feriado = try snap.data(as: Feriado.self)
                transaction.deleteDocument(ref)
                AuditoriaService().agregarATransaccion(transaction, negocioId: self.negocioId,
                    usuarioId: adminId, accion: "eliminar_feriado", entidad: "feriado", entidadId: feriadoId,
                    valorNuevo: ["nombre": feriado.nombre, "fecha": feriado.fecha, "pagoDoble": String(feriado.pagoDoble)])
                return nil
            } catch { errorPointer?.pointee = error as NSError; return nil }
        }
    }
}
