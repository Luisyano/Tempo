import Foundation
import FirebaseFirestore

final class AsistenciaRepository {
    private let negocioId: String

    init(negocioId: String) {
        self.negocioId = negocioId
    }

    func obtenerTurnoActual(empleadoId: String, referencia: Date = Date()) async throws -> Turno? {
        let snap = try await FirestorePaths.turnos(negocioId: negocioId)
            .whereField("empleadoId", isEqualTo: empleadoId)
            .whereField("estado", in: [EstadoTurno.publicado.rawValue, EstadoTurno.editado.rawValue])
            .getDocuments()

        let turnos = try snap.documents.compactMap { doc -> Turno? in
            try doc.data(as: Turno.self)
        }.filter { $0.estado == .publicado || $0.estado == .editado }

        // Priorizar turnos activos, incluidos los nocturnos que empezaron ayer.
        let candidatos = turnos.filter {
            $0.fechaInicio.addingTimeInterval(-3600) <= referencia &&
            referencia <= $0.fechaFinCalculada.addingTimeInterval(12 * 3600)
        }
        return candidatos.filter { $0.fechaInicio <= referencia && referencia <= $0.fechaFinCalculada }
            .sorted { $0.fechaInicio > $1.fechaInicio }.first ??
            candidatos.sorted { abs($0.fechaInicio.timeIntervalSince(referencia)) < abs($1.fechaInicio.timeIntervalSince(referencia)) }.first
    }

    func obtenerAsistencia(turnoId: String) async throws -> Asistencia? {
        let snap = try await FirestorePaths.asistencia(negocioId: negocioId, turnoId: turnoId).getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: Asistencia.self)
    }

    func escucharAsistencia(
        turnoId: String,
        onChange: @escaping (Result<Asistencia?, Error>) -> Void
    ) -> ListenerRegistration {
        FirestorePaths.asistencia(negocioId: negocioId, turnoId: turnoId).addSnapshotListener { snap, error in
            if let error {
                onChange(.failure(error))
                return
            }
            guard let snap, snap.exists else {
                onChange(.success(nil))
                return
            }
            do {
                let item = try snap.data(as: Asistencia.self)
                onChange(.success(item))
            } catch {
                onChange(.failure(error))
            }
        }
    }

    func guardarMarcacion(
        turnoId: String,
        empleadoId: String,
        tipo: TipoMarcacion,
        marcacion: Marcacion,
        nuevoEstadoJornada: EstadoAsistencia,
        puntualidadEntrada: ResultadoPuntualidad? = nil
    ) async throws {
        let ref = FirestorePaths.asistencia(negocioId: negocioId, turnoId: turnoId)
        let turnoRef = FirestorePaths.turno(negocioId: negocioId, turnoId: turnoId)
        let negocioRef = FirestorePaths.negocio(negocioId: negocioId)
        let marcacionDict = try diccionarioMarcacion(marcacion)

        _ = try await FirestorePaths.db().runTransaction { transaction, errorPointer in
            do {
                let turno = try transaction.getDocument(turnoRef).data(as: Turno.self)
                let negocio = try transaction.getDocument(negocioRef).data(as: Negocio.self)
                let snapshot = try transaction.getDocument(ref)
                let actual = snapshot.exists ? try snapshot.data(as: Asistencia.self) : nil
                guard turno.empleadoId == empleadoId,
                      turno.estado == .publicado || turno.estado == .editado else { throw TempoError.sinPermiso }
                if let actual, actual.empleadoId != empleadoId { throw TempoError.sinPermiso }
                var previas = actual?.marcaciones ?? MarcacionesJornada()
                let previa: Marcacion?
                switch tipo {
                case .entrada: previa = previas.entrada
                case .inicioDescanso: previa = previas.inicioDescanso
                case .finDescanso: previa = previas.finDescanso
                case .salida: previa = previas.salida
                }
                // Reintentos de la misma operación offline son idempotentes.
                if let previa {
                    if abs(previa.fechaHoraDispositivo.timeIntervalSince(marcacion.fechaHoraDispositivo)) < 0.001 && previa.metodo == marcacion.metodo { return nil }
                    throw TempoError.transicionInvalida
                }
                try MaquinaMarcacion.validarMarcacion(tipo: tipo, actual: previas, descansoHabilitado: negocio.configuracion.descansoHabilitado)
                switch tipo {
                case .entrada: previas.entrada = marcacion
                case .inicioDescanso: previas.inicioDescanso = marcacion
                case .finDescanso: previas.finDescanso = marcacion
                case .salida: previas.salida = marcacion
                }
                var update: [String: Any] = [
                    "empleadoId": empleadoId,
                    "estado": MaquinaMarcacion.estadoJornada(marcaciones: previas).rawValue,
                    "fecha": Dates.claveDia(turno.fechaInicio, en: TimeZone(identifier: negocio.zonaHoraria) ?? .current),
                    "marcaciones": [tipo.rawValue: marcacionDict]
                ]
                if tipo == .entrada, let punt = puntualidadEntrada {
                    update["puntual"] = punt.puntual
                    update["minutosTardanza"] = punt.minutosTardanza
                    update["toleranciaAplicada"] = punt.toleranciaAplicada
                }
                transaction.setData(update, forDocument: ref, merge: true)
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

    func registrarIncidencia(
        empleadoId: String,
        turnoId: String,
        metodo: MetodoMarcacion,
        distanciaMetros: Double?,
        motivoRechazo: String,
        fecha: Date = Date()
    ) async throws {
        let ref = FirestorePaths.incidencias(negocioId: negocioId).document()
        var payload: [String: Any] = [
            "empleadoId": empleadoId,
            "turnoId": turnoId,
            "fecha": Timestamp(date: fecha),
            "metodo": metodo.rawValue,
            "motivoRechazo": motivoRechazo
        ]
        if let distanciaMetros {
            payload["distanciaMetros"] = distanciaMetros
        }
        try await ref.setData(payload)
    }

    // Por IDs de los turnos del día: también encuentra registros históricos sin campo fecha.
    func escucharAsistencias(turnoIds: [String], onCache: ((Bool) -> Void)? = nil, onChange: @escaping (Result<[Asistencia], Error>) -> Void) -> ListenerRegistration {
        FirestorePaths.asistencias(negocioId: negocioId)
            .whereField(FieldPath.documentID(), in: turnoIds)
            .addSnapshotListener(includeMetadataChanges: onCache != nil) { snapshot, error in
                if let error { onChange(.failure(error)); return }
                if let snapshot { onCache?(snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites) }
                do { onChange(.success(try (snapshot?.documents ?? []).map { try $0.data(as: Asistencia.self) })) }
                catch { onChange(.failure(error)) }
            }
    }

    private func diccionarioMarcacion(_ m: Marcacion) throws -> [String: Any] {
        var dict: [String: Any] = [
            "fechaHoraDispositivo": Timestamp(date: m.fechaHoraDispositivo),
            "registradoOffline": m.registradoOffline,
            "metodo": m.metodo.rawValue,
            "dentroGeozona": m.dentroGeozona,
            "biometriaConfirmada": m.biometriaConfirmada,
            "sospechosa": m.sospechosa
        ]
        dict["fechaRecepcionServidor"] = FieldValue.serverTimestamp()
        if let lat = m.latitud { dict["latitud"] = lat }
        if let lon = m.longitud { dict["longitud"] = lon }
        if let dist = m.distanciaMetros { dict["distanciaMetros"] = dist }
        if let motivo = m.motivoManual { dict["motivoManual"] = motivo }
        if let corr = m.correccion {
            dict["correccion"] = [
                "horaOriginal": Timestamp(date: corr.horaOriginal),
                "horaNueva": Timestamp(date: corr.horaNueva),
                "motivo": corr.motivo,
                "corregidoPor": corr.corregidoPor
            ]
        }
        return dict
    }
}
