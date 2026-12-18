
import Foundation
import FirebaseFirestore

final class AprobacionService {
    private let negocioId: String
    private let auditoriaService: AuditoriaService

    init(negocioId: String, auditoriaService: AuditoriaService = AuditoriaService()) {
        self.negocioId = negocioId
        self.auditoriaService = auditoriaService
    }

    func aprobar(solicitudId: String, adminId: String, estaConectado: Bool = NetworkMonitor.shared.estaConectado) async throws {
        guard estaConectado else {
            throw TempoError.sinConexion
        }

        let solRef = FirestorePaths.solicitud(negocioId: negocioId, solicitudId: solicitudId)

        _ = try await FirestorePaths.db().runTransaction { [weak self] transaction, errorPointer in
            guard let self else { return nil }
            do {
                let solSnap = try transaction.getDocument(solRef)
                let sol = try solSnap.data(as: Solicitud.self)

                guard sol.estado == .pendienteAdministrador else {
                    throw TempoError.transicionInvalida
                }

                guard Date() <= sol.fechaLimite else {
                    throw TempoError.solicitudVencida
                }

                guard sol.reasignaciones.count == (sol.tipo == .cobertura ? 1 : 2),
                      Set(sol.reasignaciones.map(\.turnoId)).count == sol.reasignaciones.count else {
                    throw TempoError.datosInvalidos("Reasignaciones inválidas.")
                }
                var actualizacionesTurnos: [(DocumentReference, Int, String)] = []
                for reasignacion in sol.reasignaciones {
                    let turnoRef = FirestorePaths.turno(negocioId: self.negocioId, turnoId: reasignacion.turnoId)
                    let turnoSnap = try transaction.getDocument(turnoRef)
                    let turno = try turnoSnap.data(as: Turno.self)

                    guard turno.version == reasignacion.versionTurno,
                          turno.empleadoId == reasignacion.empleadoOriginalId,
                          turno.fechaInicio > Date(),
                          [sol.solicitanteId, sol.companeroId].contains(reasignacion.empleadoOriginalId),
                          [sol.solicitanteId, sol.companeroId].contains(reasignacion.empleadoNuevoId),
                          reasignacion.empleadoOriginalId != reasignacion.empleadoNuevoId,
                          turno.estado == .publicado || turno.estado == .editado else {
                        throw TempoError.conflictoDeVersion
                    }

                    let empleadoRef = FirestorePaths.empleado(negocioId: self.negocioId, empleadoId: reasignacion.empleadoNuevoId)
                    let receptor = try transaction.getDocument(empleadoRef).data(as: Empleado.self)
                    guard receptor.estado == .activo else { throw TempoError.cuentaInactiva }
                    actualizacionesTurnos.append((turnoRef, turno.version + 1, reasignacion.empleadoNuevoId))
                }

                for (turnoRef, nuevaVersion, nuevoEmpleadoId) in actualizacionesTurnos {
                    transaction.updateData([
                        "empleadoId": nuevoEmpleadoId,
                        "version": nuevaVersion,
                        "estado": EstadoTurno.editado.rawValue,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: turnoRef)
                }

                transaction.updateData([
                    "estado": EstadoSolicitud.aprobada.rawValue,
                    "decididoPor": adminId,
                    "fechaDecisionAdmin": FieldValue.serverTimestamp()
                ], forDocument: solRef)

                self.auditoriaService.agregarATransaccion(
                    transaction,
                    negocioId: self.negocioId,
                    usuarioId: adminId,
                    accion: "aprobar_solicitud",
                    entidad: "solicitud",
                    entidadId: solicitudId,
                    valorNuevo: [
                        "estado": EstadoSolicitud.aprobada.rawValue,
                        "decididoPor": adminId
                    ]
                )

                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }
}
