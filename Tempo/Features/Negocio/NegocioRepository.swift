import Foundation
import FirebaseFirestore

final class NegocioRepository {
    private let auditoriaService: AuditoriaService

    init(auditoriaService: AuditoriaService = AuditoriaService()) {
        self.auditoriaService = auditoriaService
    }

    func obtenerNegocio(negocioId: String) async throws -> Negocio? {
        let snap = try await FirestorePaths.negocio(negocioId: negocioId).getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: Negocio.self)
    }

    func actualizarConfiguracionYGeozona(
        negocioId: String,
        configuracion: ConfiguracionNegocio,
        geozona: Geozona?,
        tiposTurno: [TipoTurno],
        zonaHoraria: String,
        configuracionCompleta: Bool,
        adminId: String
    ) async throws {
        let batch = FirestorePaths.db().batch()
        let ref = FirestorePaths.negocio(negocioId: negocioId)

        var payload: [String: Any] = [
            "configuracion": try configuracion.asFirestoreDictionary(),
            "tiposTurno": try tiposTurno.map { try $0.asFirestoreDictionary() },
            "zonaHoraria": zonaHoraria,
            "configuracionCompleta": configuracionCompleta,
            "updatedAt": FieldValue.serverTimestamp()
        ]

        if let geozona {
            payload["geozona"] = try geozona.asFirestoreDictionary()
        } else {
            payload["geozona"] = FieldValue.delete()
        }

        batch.updateData(payload, forDocument: ref)
        auditoriaService.agregarABatch(
            batch,
            negocioId: negocioId,
            usuarioId: adminId,
            accion: "actualizar_configuracion_negocio",
            entidad: "negocio",
            entidadId: negocioId,
            valorNuevo: [
                "zonaHoraria": zonaHoraria,
                "configuracionCompleta": "\(configuracionCompleta)"
            ]
        )

        try await batch.commit()
    }
}
