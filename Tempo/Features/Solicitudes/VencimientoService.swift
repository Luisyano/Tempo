
import Foundation
import FirebaseFirestore

final class VencimientoService {
    private let negocioId: String

    init(negocioId: String) {
        self.negocioId = negocioId
    }

    @discardableResult
    func procesarVencidas(en solicitudes: [Solicitud], ahora: Date = Date()) async throws -> [Solicitud] {
        let vencidas = solicitudes.filter { $0.estado.esPendiente && ahora > $0.fechaLimite && $0.id != nil }
        guard !vencidas.isEmpty else { return solicitudes }

        let batch = FirestorePaths.db().batch()
        var idsVencidos = Set<String>()

        for sol in vencidas {
            guard let id = sol.id else { continue }
            idsVencidos.insert(id)
            batch.updateData([
                "estado": EstadoSolicitud.vencida.rawValue,
                "fechaVencimiento": FieldValue.serverTimestamp()
            ], forDocument: FirestorePaths.solicitud(negocioId: negocioId, solicitudId: id))
        }

        try await batch.commit()

        return solicitudes.map { item in
            if let id = item.id, idsVencidos.contains(id) {
                var copia = item
                copia.estado = .vencida
                copia.fechaVencimiento = ahora
                return copia
            }
            return item
        }
    }
}
