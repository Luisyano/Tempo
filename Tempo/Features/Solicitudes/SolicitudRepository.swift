
import Foundation
import FirebaseFirestore

final class SolicitudRepository {
    private let negocioId: String

    init(negocioId: String) {
        self.negocioId = negocioId
    }

    func crearSolicitud(_ solicitud: Solicitud, audio: NotaVoz? = nil) async throws -> String {
        let col = FirestorePaths.solicitudes(negocioId: negocioId)
        let ref = col.document()
        var item = solicitud
        item.id = ref.documentID
        item.negocioId = negocioId
        item.participantesIds = Array(Set([solicitud.solicitanteId, solicitud.companeroId] + solicitud.participantesIds))
        if let audio {
            try MediaService().validarAudio(data: audio.datos, duracionSegundos: audio.segundos)
            let batch = FirestorePaths.db().batch()
            batch.setData(try Firestore.Encoder().encode(item), forDocument: ref)
            batch.setData(["archivo": audio.datos, "formato": "m4a", "duracionSegundos": audio.segundos, "propietarioId": item.solicitanteId, "tamanioBytes": audio.datos.count, "fechaCreacion": FieldValue.serverTimestamp()], forDocument: FirestorePaths.audio(negocioId: negocioId, solicitudId: ref.documentID))
            try await batch.commit()
        } else {
            try await ref.setData(Firestore.Encoder().encode(item))
        }
        return ref.documentID
    }

    func responderCompanero(solicitudId: String, aceptar: Bool) async throws {
        let nuevoEstado: EstadoSolicitud = aceptar ? .pendienteAdministrador : .rechazadaCompanero
        try await FirestorePaths.solicitud(negocioId: negocioId, solicitudId: solicitudId).updateData([
            "estado": nuevoEstado.rawValue,
            "fechaRespuestaCompanero": FieldValue.serverTimestamp()
        ])
    }

    func rechazarPorAdmin(solicitudId: String, adminId: String, justificacion: String) async throws {
        try await FirestorePaths.solicitud(negocioId: negocioId, solicitudId: solicitudId).updateData([
            "estado": EstadoSolicitud.rechazadaAdministrador.rawValue,
            "decididoPor": adminId,
            "justificacionRechazo": justificacion.trimmed,
            "fechaDecisionAdmin": FieldValue.serverTimestamp()
        ])
    }

    func cancelarSolicitud(solicitudId: String) async throws {
        try await FirestorePaths.solicitud(negocioId: negocioId, solicitudId: solicitudId).updateData([
            "estado": EstadoSolicitud.cancelada.rawValue,
            "fechaCancelacion": FieldValue.serverTimestamp()
        ])
    }

    func escucharSolicitudes(
        usuarioId: String,
        esAdmin: Bool,
        onChange: @escaping (Result<[Solicitud], Error>) -> Void
    ) -> ListenerRegistration {
        let query: Query
        if esAdmin {
            query = FirestorePaths.solicitudes(negocioId: negocioId)
                .order(by: "fechaCreacion", descending: true)
        } else {
            query = FirestorePaths.solicitudes(negocioId: negocioId)
                .whereField("participantesIds", arrayContains: usuarioId)
        }

        return query.addSnapshotListener { snapshot, error in
            if let error {
                onChange(.failure(error))
                return
            }
            guard let docs = snapshot?.documents else {
                onChange(.success([]))
                return
            }
            do {
                let items = try docs.map { try $0.data(as: Solicitud.self) }
                onChange(.success(items))
            } catch {
                onChange(.failure(error))
            }
        }
    }
}
