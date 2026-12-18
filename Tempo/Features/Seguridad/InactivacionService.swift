import Foundation
import FirebaseFirestore

final class InactivacionService {
    private let auditoriaService: AuditoriaService

    init(auditoriaService: AuditoriaService = AuditoriaService()) {
        self.auditoriaService = auditoriaService
    }

    /// Cambia ambos perfiles en el mismo lote. No borra credenciales ni historial.
    func cambiarEstado(
        negocioId: String,
        empleadoId: String,
        adminId: String,
        estado: EstadoCuenta,
        desdeFecha: Date = Date()
    ) async throws {
        guard empleadoId != adminId, !empleadoId.isEmpty else { throw TempoError.sinPermiso }
        let u = FirestorePaths.usuario(uid: empleadoId)
        let e = FirestorePaths.empleado(negocioId: negocioId, empleadoId: empleadoId)
        let perfilSnap = try await u.getDocument(source: .server)
        let empleadoSnap = try await e.getDocument(source: .server)
        guard perfilSnap.exists, empleadoSnap.exists else {
            throw TempoError.datosInvalidos("Falta el perfil de acceso o de empleado. Revisa el UID en Firestore.")
        }
        let perfil = try perfilSnap.data(as: UsuarioCuenta.self)
        guard perfil.negocioId == negocioId, perfil.rol == .empleado else { throw TempoError.sinPermiso }

        let batch = FirestorePaths.db().batch()
        let ahora = FieldValue.serverTimestamp()
        let inactivar = estado == .inactivo

        if inactivar {
            let turnosSnap = try await FirestorePaths.turnos(negocioId: negocioId)
                .whereField("empleadoId", isEqualTo: empleadoId)
                .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: desdeFecha))
                .getDocuments(source: .server)
            let pendientes = turnosSnap.documents.filter {
                let estadoActual = $0.data()["estado"] as? String
                return estadoActual != EstadoTurno.cancelado.rawValue &&
                       estadoActual != EstadoTurno.requiereReasignacion.rawValue
            }
            guard pendientes.count <= 497 else {
                throw TempoError.datosInvalidos("Hay demasiados turnos futuros para una sola operación. Reasigna parte de ellos antes de inactivar.")
            }
            for doc in pendientes {
                batch.updateData([
                    "estado": EstadoTurno.requiereReasignacion.rawValue,
                    "version": FieldValue.increment(Int64(1)),
                    "updatedAt": ahora
                ], forDocument: doc.reference)
            }
        }

        batch.updateData(["estado": estado.rawValue], forDocument: u)
        var datosEmpleado: [String: Any] = ["estado": estado.rawValue, "updatedAt": ahora]
        // Reactivar no vuelve a asignar automáticamente turnos previamente liberados.
        datosEmpleado["fechaInactivacion"] = inactivar ? ahora : FieldValue.delete()
        batch.updateData(datosEmpleado, forDocument: e)
        auditoriaService.agregarABatch(
            batch, negocioId: negocioId, usuarioId: adminId,
            accion: inactivar ? "inactivar_empleado" : "reactivar_empleado",
            entidad: "empleado", entidadId: empleadoId,
            valorNuevo: ["estado": estado.rawValue]
        )
        try await batch.commit()
    }

    func inactivarEmpleado(negocioId: String, empleadoId: String, adminId: String, desdeFecha: Date = Date()) async throws {
        try await cambiarEstado(negocioId: negocioId, empleadoId: empleadoId, adminId: adminId, estado: .inactivo, desdeFecha: desdeFecha)
    }
}
