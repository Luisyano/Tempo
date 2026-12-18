import Foundation
import FirebaseFirestore

final class CorreccionService {
    private let negocioId: String
    private let auditoriaService: AuditoriaService

    init(negocioId: String, auditoriaService: AuditoriaService = AuditoriaService()) {
        self.negocioId = negocioId
        self.auditoriaService = auditoriaService
    }

    private func validarTurno(_ turno: Turno, original: Turno, hora: Date, motivo: String) throws {
        guard turno.empleadoId == original.empleadoId,
              turno.estado == .publicado || turno.estado == .editado else {
            throw TempoError.datosInvalidos("El turno cambió o ya no está publicado. Actualiza el panel.")
        }
        guard !motivo.trimmed.isEmpty, turno.fechaInicio <= Date(),
              hora <= Date(), hora >= turno.fechaInicio.addingTimeInterval(-12 * 3600),
              hora <= turno.fechaFinCalculada.addingTimeInterval(12 * 3600) else {
            throw TempoError.datosInvalidos("Indica el motivo y una hora válida alrededor del turno, no futura.")
        }
    }

    private func validarOrden(_ jornada: MarcacionesJornada) throws {
        let horas = [jornada.entrada, jornada.inicioDescanso, jornada.finDescanso, jornada.salida]
            .compactMap { $0?.horaEfectiva }
        guard zip(horas, horas.dropFirst()).allSatisfy({ $0.0 <= $0.1 }) else {
            throw TempoError.datosInvalidos("La hora debe respetar el orden de las marcaciones existentes.")
        }
    }

    // Corrige solo una vez, conservando hora y evidencia original.
    func corregirMarcacion(
        turno: Turno, asistencia: Asistencia, tipo: TipoMarcacion,
        nuevaHora: Date, motivo: String, adminId: String, toleranciaMinutos: Int
    ) async throws {
        guard let id = turno.id, asistencia.id == id, tipo == .entrada || tipo == .salida else {
            throw TempoError.transicionInvalida
        }
        let ref = FirestorePaths.asistencia(negocioId: negocioId, turnoId: id)
        let turnoRef = FirestorePaths.turno(negocioId: negocioId, turnoId: id)
        let negocioRef = FirestorePaths.negocio(negocioId: negocioId)

        _ = try await FirestorePaths.db().runTransaction { transaction, errorPointer in
            do {
                let actualTurno = try transaction.getDocument(turnoRef).data(as: Turno.self)
                let negocio = try transaction.getDocument(negocioRef).data(as: Negocio.self)
                let actual = try transaction.getDocument(ref).data(as: Asistencia.self)
                try self.validarTurno(actualTurno, original: turno, hora: nuevaHora, motivo: motivo)
                guard actual.empleadoId == actualTurno.empleadoId else { throw TempoError.sinPermiso }
                var jornada = actual.marcaciones
                guard var original = (tipo == .entrada ? jornada.entrada : jornada.salida),
                      original.correccion == nil else {
                    throw TempoError.datosInvalidos("Esta marcación no existe o ya fue corregida. Actualiza el panel.")
                }
                let correccion = CorreccionMarcacion(horaOriginal: original.fechaHoraDispositivo, horaNueva: nuevaHora, motivo: motivo.trimmed, corregidoPor: adminId)
                original.correccion = correccion
                if tipo == .entrada { jornada.entrada = original } else { jornada.salida = original }
                try self.validarOrden(jornada)

                var payload: [String: Any] = [
                    "marcaciones.\(tipo.rawValue).correccion": [
                        "horaOriginal": Timestamp(date: correccion.horaOriginal),
                        "horaNueva": Timestamp(date: correccion.horaNueva),
                        "motivo": correccion.motivo, "corregidoPor": adminId
                    ],
                    "fecha": Dates.claveDia(actualTurno.fechaInicio, en: TimeZone(identifier: negocio.zonaHoraria) ?? .current)
                ]
                if tipo == .entrada {
                    let r = CalculadorPuntualidad.evaluarEntrada(horaMarcacion: nuevaHora, inicioTurno: actualTurno.fechaInicio, toleranciaMinutos: actual.toleranciaAplicada ?? toleranciaMinutos)
                    payload["puntualCorregido"] = r.puntual
                    payload["minutosTardanzaCorregido"] = r.minutosTardanza
                }
                transaction.updateData(payload, forDocument: ref)
                self.auditoriaService.agregarATransaccion(transaction, negocioId: self.negocioId, usuarioId: adminId, accion: "corregir_marcacion", entidad: "asistencia", entidadId: id, valorNuevo: [
                    "tipo": tipo.rawValue, "motivo": motivo.trimmed,
                    "horaOriginal": ISO8601DateFormatter().string(from: correccion.horaOriginal),
                    "horaNueva": ISO8601DateFormatter().string(from: nuevaHora)
                ])
                return nil
            } catch { errorPointer?.pointee = error as NSError; return nil }
        }
    }

    // Registro administrativo de una omisión. No simula GPS ni biometría.
    func registrarMarcacionOlvidada(
        turno: Turno, tipo: TipoMarcacion, hora: Date, motivo: String,
        adminId: String, tolerancia: Int
    ) async throws {
        guard let id = turno.id, tipo == .entrada || tipo == .salida else { throw TempoError.transicionInvalida }
        let ref = FirestorePaths.asistencia(negocioId: negocioId, turnoId: id)
        let turnoRef = FirestorePaths.turno(negocioId: negocioId, turnoId: id)
        let negocioRef = FirestorePaths.negocio(negocioId: negocioId)
        _ = try await FirestorePaths.db().runTransaction { transaction, errorPointer in
            do {
                let actualTurno = try transaction.getDocument(turnoRef).data(as: Turno.self)
                let negocio = try transaction.getDocument(negocioRef).data(as: Negocio.self)
                let snap = try transaction.getDocument(ref)
                try self.validarTurno(actualTurno, original: turno, hora: hora, motivo: motivo)
                let existente = snap.exists ? try snap.data(as: Asistencia.self) : nil
                if let existente, existente.empleadoId != actualTurno.empleadoId { throw TempoError.sinPermiso }
                var jornada = existente?.marcaciones ?? MarcacionesJornada()
                let mark = Marcacion(fechaHoraDispositivo: hora, fechaRecepcionServidor: nil, registradoOffline: false, metodo: .manual, latitud: nil, longitud: nil, distanciaMetros: nil, dentroGeozona: false, biometriaConfirmada: false, motivoManual: "Omisión registrada por administrador: " + motivo.trimmed, sospechosa: true, correccion: nil)
                if tipo == .entrada {
                    guard jornada.entrada == nil, jornada.salida == nil,
                          jornada.inicioDescanso == nil, jornada.finDescanso == nil else { throw TempoError.transicionInvalida }
                    jornada.entrada = mark
                } else {
                    guard jornada.entrada != nil, jornada.salida == nil,
                          jornada.inicioDescanso == nil || jornada.finDescanso != nil else {
                        throw TempoError.datosInvalidos("Registra primero la entrada y finaliza el descanso antes de registrar la salida.")
                    }
                    jornada.salida = mark
                }
                try self.validarOrden(jornada)
                var payload: [String: Any] = [
                    "empleadoId": actualTurno.empleadoId,
                    "estado": MaquinaMarcacion.estadoJornada(marcaciones: jornada).rawValue,
                    "fecha": Dates.claveDia(actualTurno.fechaInicio, en: TimeZone(identifier: negocio.zonaHoraria) ?? .current),
                    "marcaciones": [tipo.rawValue: [
                        "fechaHoraDispositivo": Timestamp(date: hora), "fechaRecepcionServidor": FieldValue.serverTimestamp(),
                        "registradoOffline": false, "metodo": MetodoMarcacion.manual.rawValue, "dentroGeozona": false,
                        "biometriaConfirmada": false, "motivoManual": mark.motivoManual ?? motivo, "sospechosa": true
                    ]]
                ]
                if tipo == .entrada {
                    let r = CalculadorPuntualidad.evaluarEntrada(horaMarcacion: hora, inicioTurno: actualTurno.fechaInicio, toleranciaMinutos: negocio.configuracion.toleranciaMinutos)
                    payload["puntual"] = r.puntual
                    payload["minutosTardanza"] = r.minutosTardanza
                    payload["toleranciaAplicada"] = r.toleranciaAplicada
                }
                transaction.setData(payload, forDocument: ref, merge: true)
                self.auditoriaService.agregarATransaccion(transaction, negocioId: self.negocioId, usuarioId: adminId, accion: "registrar_marcacion_omitida", entidad: "asistencia", entidadId: id, valorNuevo: [
                    "tipo": tipo.rawValue, "motivo": motivo.trimmed, "horaNueva": ISO8601DateFormatter().string(from: hora)
                ], documentoId: snap.exists ? nil : "omision_entrada_\(id)")
                return nil
            } catch { errorPointer?.pointee = error as NSError; return nil }
        }
    }
}
