import Foundation
import FirebaseFirestore

final class TurnoRepository {
    private let negocioId: String
    private let auditoriaService: AuditoriaService

    init(negocioId: String, auditoriaService: AuditoriaService = AuditoriaService()) {
        self.negocioId = negocioId
        self.auditoriaService = auditoriaService
    }

    func crearTurno(
        _ turno: Turno,
        empleado: Empleado,
        negocio: Negocio,
        usuarioId: String
    ) async throws -> String {
        let turnosCol = FirestorePaths.turnos(negocioId: negocioId)
        let margen = (negocio.configuracion.descansoMinimoHoras + 24) * 3600
        let inicioConsulta = Timestamp(date: turno.fechaInicio.addingTimeInterval(-margen))
        let finConsulta = Timestamp(date: turno.fechaFinCalculada.addingTimeInterval(margen))

        let snap = try await turnosCol
            .whereField("empleadoId", isEqualTo: turno.empleadoId)
            .whereField("fechaInicio", isGreaterThan: inicioConsulta)
            .whereField("fechaInicio", isLessThan: finConsulta)
            .getDocuments()

        let cercanos = try snap.documents.map { try $0.data(as: Turno.self) }
        let timeZone = TimeZone(identifier: negocio.zonaHoraria) ?? .current

        let validacion = ValidadorTurnos.validar(
            empleadoActivo: empleado.estado == .activo,
            inicio: turno.fechaInicio,
            duracionHoras: turno.duracionHoras,
            turnosCercanos: cercanos,
            ausencias: empleado.ausencias,
            disponibilidad: empleado.disponibilidad,
            descansoMinimoHoras: negocio.configuracion.descansoMinimoHoras,
            zonaHoraria: timeZone
        )

        guard validacion.esValido else {
            throw TempoError.validacionFallida(validacion.bloqueos)
        }

        let docRef = turno.id.map { turnosCol.document($0) } ?? turnosCol.document()
        var turnoAGuardar = turno
        turnoAGuardar.id = docRef.documentID
        turnoAGuardar.negocioId = negocioId
        turnoAGuardar.fechaFin = turno.fechaFinCalculada
        turnoAGuardar.version = max(1, turno.version)
        turnoAGuardar.updatedAt = Date()

        let batch = FirestorePaths.db().batch()
        try batch.setData(from: turnoAGuardar, forDocument: docRef)
        auditoriaService.agregarABatch(
            batch,
            negocioId: negocioId,
            usuarioId: usuarioId,
            accion: "crear_turno",
            entidad: "turno",
            entidadId: docRef.documentID,
            valorNuevo: [
                "empleadoId": turnoAGuardar.empleadoId,
                "estado": turnoAGuardar.estado.rawValue
            ]
        )

        try await batch.commit()
        return docRef.documentID
    }

    func editarTurno(
        _ turno: Turno,
        empleado: Empleado,
        negocio: Negocio,
        usuarioId: String
    ) async throws {
        guard let turnoId = turno.id, !turnoId.isEmpty else {
            throw TempoError.datosInvalidos("El turno no tiene identificador.")
        }

        let turnosCol = FirestorePaths.turnos(negocioId: negocioId)
        let margen = (negocio.configuracion.descansoMinimoHoras + 24) * 3600
        let snap = try await turnosCol
            .whereField("empleadoId", isEqualTo: turno.empleadoId)
            .whereField("fechaInicio", isGreaterThan: Timestamp(date: turno.fechaInicio.addingTimeInterval(-margen)))
            .whereField("fechaInicio", isLessThan: Timestamp(date: turno.fechaFinCalculada.addingTimeInterval(margen)))
            .getDocuments()

        let cercanos = try snap.documents.map { try $0.data(as: Turno.self) }
        let timeZone = TimeZone(identifier: negocio.zonaHoraria) ?? .current

        let validacion = ValidadorTurnos.validar(
            empleadoActivo: empleado.estado == .activo,
            inicio: turno.fechaInicio,
            duracionHoras: turno.duracionHoras,
            turnoIdAEditar: turnoId,
            turnosCercanos: cercanos,
            ausencias: empleado.ausencias,
            disponibilidad: empleado.disponibilidad,
            descansoMinimoHoras: negocio.configuracion.descansoMinimoHoras,
            zonaHoraria: timeZone
        )

        guard validacion.esValido else {
            throw TempoError.validacionFallida(validacion.bloqueos)
        }

        let nuevoEstado: EstadoTurno = (turno.estado == .borrador) ? .borrador : .editado
        let nuevaVersion = turno.version + 1
        let fechaFinCalculada = turno.fechaFinCalculada

        let batch = FirestorePaths.db().batch()
        batch.updateData([
            "empleadoId": turno.empleadoId,
            "tipoTurnoId": turno.tipoTurnoId,
            "tipoNombre": turno.tipoNombre,
            "fechaInicio": Timestamp(date: turno.fechaInicio),
            "duracionHoras": turno.duracionHoras,
            "fechaFin": Timestamp(date: fechaFinCalculada),
            "estado": nuevoEstado.rawValue,
            "version": nuevaVersion,
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: FirestorePaths.turno(negocioId: negocioId, turnoId: turnoId))

        auditoriaService.agregarABatch(
            batch,
            negocioId: negocioId,
            usuarioId: usuarioId,
            accion: "editar_turno",
            entidad: "turno",
            entidadId: turnoId,
            valorNuevo: [
                "empleadoId": turno.empleadoId,
                "estado": nuevoEstado.rawValue,
                "version": "\(nuevaVersion)"
            ]
        )

        try await batch.commit()
    }

    func cancelarOeliminarTurno(turno: Turno, usuarioId: String) async throws {
        guard let turnoId = turno.id, !turnoId.isEmpty else {
            throw TempoError.datosInvalidos("El turno no tiene identificador.")
        }

        let batch = FirestorePaths.db().batch()
        let ref = FirestorePaths.turno(negocioId: negocioId, turnoId: turnoId)

        if turno.estado == .borrador {
            batch.deleteDocument(ref)
            auditoriaService.agregarABatch(
                batch,
                negocioId: negocioId,
                usuarioId: usuarioId,
                accion: "eliminar_borrador_turno",
                entidad: "turno",
                entidadId: turnoId,
                valorNuevo: ["estado": EstadoTurno.borrador.rawValue]
            )
        } else {
            batch.updateData([
                "estado": EstadoTurno.cancelado.rawValue,
                "version": turno.version + 1,
                "updatedAt": FieldValue.serverTimestamp()
            ], forDocument: ref)
            auditoriaService.agregarABatch(
                batch,
                negocioId: negocioId,
                usuarioId: usuarioId,
                accion: "cancelar_turno",
                entidad: "turno",
                entidadId: turnoId,
                valorNuevo: ["estado": EstadoTurno.cancelado.rawValue]
            )
        }

        try await batch.commit()
    }

    func listarTurnos(desde: Date, hasta: Date, soloPublicados: Bool = false) async throws -> [Turno] {
        var query: Query = FirestorePaths.turnos(negocioId: negocioId)
            .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: desde))
            .whereField("fechaInicio", isLessThan: Timestamp(date: hasta))

        if soloPublicados {
            query = query.whereField("estado", in: [EstadoTurno.publicado.rawValue, EstadoTurno.editado.rawValue])
        }

        let snap = try await query.getDocuments()
        return try snap.documents.map { try $0.data(as: Turno.self) }
    }

    func escucharTurnos(
        desde: Date,
        hasta: Date,
        soloPublicados: Bool = false,
        onCache: ((Bool) -> Void)? = nil,
        onChange: @escaping (Result<[Turno], Error>) -> Void
    ) -> ListenerRegistration {
        var query: Query = FirestorePaths.turnos(negocioId: negocioId)
            .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: desde))
            .whereField("fechaInicio", isLessThan: Timestamp(date: hasta))

        if soloPublicados {
            query = query.whereField("estado", in: [EstadoTurno.publicado.rawValue, EstadoTurno.editado.rawValue])
        }

        return query.addSnapshotListener(includeMetadataChanges: onCache != nil) { snapshot, error in
            if let error {
                onChange(.failure(error))
                return
            }
            if let snapshot { onCache?(snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites) }
            guard let docs = snapshot?.documents else {
                onChange(.success([]))
                return
            }
            do {
                let turnos = try docs.map { try $0.data(as: Turno.self) }
                onChange(.success(turnos))
            } catch {
                onChange(.failure(error))
            }
        }
    }
}
