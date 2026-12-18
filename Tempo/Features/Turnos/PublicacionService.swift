import Foundation
import FirebaseFirestore

final class PublicacionService {
    private let negocioId: String
    private let auditoriaService: AuditoriaService

    init(negocioId: String, auditoriaService: AuditoriaService = AuditoriaService()) {
        self.negocioId = negocioId
        self.auditoriaService = auditoriaService
    }

    @discardableResult
    func publicarBorradores(desde: Date, hasta: Date, adminId: String) async throws -> Int {
        let snap = try await FirestorePaths.turnos(negocioId: negocioId)
            .whereField("estado", isEqualTo: EstadoTurno.borrador.rawValue)
            .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: desde))
            .whereField("fechaInicio", isLessThan: Timestamp(date: hasta))
            .getDocuments()

        guard !snap.documents.isEmpty else { return 0 }

        let batch = FirestorePaths.db().batch()
        let ahora = FieldValue.serverTimestamp()

        for doc in snap.documents {
            let versionActual = (doc.data()["version"] as? Int) ?? 1
            batch.updateData([
                "estado": EstadoTurno.publicado.rawValue,
                "fechaPublicacion": ahora,
                "updatedAt": ahora,
                "version": versionActual + 1
            ], forDocument: doc.reference)
        }

        auditoriaService.agregarABatch(
            batch,
            negocioId: negocioId,
            usuarioId: adminId,
            accion: "publicar_turnos",
            entidad: "turno",
            entidadId: "rango_\(Int(desde.timeIntervalSince1970))",
            valorNuevo: [
                "cantidadPublicados": "\(snap.documents.count)",
                "estado": EstadoTurno.publicado.rawValue
            ]
        )

        try await batch.commit()
        return snap.documents.count
    }
}
