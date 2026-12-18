import Foundation
import FirebaseFirestore

final class EmpleadoRepository {
    private let negocioId: String
    private let crearCuentaService: CrearCuentaService
    private let auditoriaService: AuditoriaService

    init(
        negocioId: String,
        crearCuentaService: CrearCuentaService = CrearCuentaService(),
        auditoriaService: AuditoriaService = AuditoriaService()
    ) {
        self.negocioId = negocioId
        self.crearCuentaService = crearCuentaService
        self.auditoriaService = auditoriaService
    }

    func listarEmpleados() async throws -> [Empleado] {
        let snap = try await FirestorePaths.empleados(negocioId: negocioId).getDocuments()
        return try snap.documents.map { try $0.data(as: Empleado.self) }
    }

    // Se lee únicamente la colección pública del negocio. La selección
    // no requiere decodificar el resto de los campos de una ficha.
    func listarDirectorioSolicitudes() async throws -> DirectorioSolicitudes {
        let snap = try await FirestorePaths.empleados(negocioId: negocioId).getDocuments(source: .server)
        let registros = snap.documents.map { (id: $0.documentID, datos: $0.data()) }
        return DirectorioSolicitudes(registros: registros, negocioId: negocioId)
    }

    func obtenerEmpleado(empleadoId: String) async throws -> Empleado? {
        let snap = try await FirestorePaths.empleado(negocioId: negocioId, empleadoId: empleadoId).getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: Empleado.self)
    }

    func obtenerPerfilPrivado(empleadoId: String) async throws -> EmpleadoPrivado? {
        let snap = try await FirestorePaths.empleadoPrivado(negocioId: negocioId, empleadoId: empleadoId).getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: EmpleadoPrivado.self)
    }

    @discardableResult
    func darDeAltaEmpleado(
        email: String,
        passwordTemporal: String,
        nombre: String,
        cargo: String,
        telefono: String,
        edad: Int?,
        creadoPorAdminId: String,
        notasDisponibilidad: String? = nil,
        fotoJPEG: Data? = nil
    ) async throws -> String {
        if let fotoJPEG, fotoJPEG.count > 900_000 { throw TempoError.archivoMuyGrande(maxBytes: 900_000) }
        let uid = try await crearCuentaService.crearCuentaEmpleado(
            email: email,
            passwordTemporal: passwordTemporal
        )

        do {
        let ahora = Date()
        let empleadoPublico = Empleado(
            id: uid,
            negocioId: negocioId,
            nombre: nombre.trimmed,
            cargo: cargo.trimmed,
            telefono: telefono.trimmed,
            estado: .activo,
            notasDisponibilidad: notasDisponibilidad,
            fechaAlta: ahora,
            fechaInactivacion: nil,
            updatedAt: ahora,
            disponibilidad: [],
            ausencias: []
        )

        let usuarioCuenta = UsuarioCuenta(
            id: uid,
            negocioId: negocioId,
            email: email.trimmed,
            rol: .empleado,
            estado: .activo,
            debeCambiarPassword: true,
            creadoPor: creadoPorAdminId,
            createdAt: ahora
        )

        let perfilPrivado = EmpleadoPrivado(
            id: uid,
            edad: edad,
            correo: email.trimmed
        )

        let batch = FirestorePaths.db().batch()
        try batch.setData(from: usuarioCuenta, forDocument: FirestorePaths.usuario(uid: uid))
        try batch.setData(from: empleadoPublico, forDocument: FirestorePaths.empleado(negocioId: negocioId, empleadoId: uid))
        try batch.setData(from: perfilPrivado, forDocument: FirestorePaths.empleadoPrivado(negocioId: negocioId, empleadoId: uid))

        if let fotoJPEG {
            batch.setData(["archivo": fotoJPEG, "formato": "jpeg", "propietarioId": uid, "tamanioBytes": fotoJPEG.count, "fechaCreacion": FieldValue.serverTimestamp()], forDocument: FirestorePaths.foto(negocioId: negocioId, empleadoId: uid))
        }
        auditoriaService.agregarABatch(
            batch,
            negocioId: negocioId,
            usuarioId: creadoPorAdminId,
            accion: "crear_empleado",
            entidad: "empleado",
            entidadId: uid,
            valorNuevo: ["nombre": nombre.trimmed, "cargo": cargo.trimmed]
        )

        try await batch.commit()
        crearCuentaService.finalizarAlta()
        return uid
        } catch {
            let fallo = error as NSError
            if fallo.domain == "FIRFirestoreErrorDomain" &&
               fallo.code == FirestoreErrorCode.permissionDenied.rawValue {
                let revertida = await crearCuentaService.revertirAlta(uid: uid)
                if !revertida {
                    throw TempoError.datosInvalidos("Firestore rechazó el alta y no se pudo revertir la cuenta de Authentication. Revisa el UID en Firebase antes de reintentar.")
                }
            } else {
                // No borrar una cuenta si no sabemos si el lote llegó a confirmarse.
                crearCuentaService.finalizarAlta()
            }
            throw error
        }
    }

    func actualizarDisponibilidadYNotas(
        empleadoId: String,
        disponibilidad: [DisponibilidadDia],
        notasDisponibilidad: String?
    ) async throws {
        let dictDisp = try disponibilidad.map { try $0.asFirestoreDictionary() }
        let valorNotas: Any = (notasDisponibilidad?.trimmed.isEmpty == false)
            ? notasDisponibilidad!.trimmed
            : NSNull()

        try await FirestorePaths.empleado(negocioId: negocioId, empleadoId: empleadoId).updateData([
            "disponibilidad": dictDisp,
            "notasDisponibilidad": valorNotas,
            "updatedAt": FieldValue.serverTimestamp()
        ])
    }

    func registrarAusencia(
        empleadoId: String,
        ausencia: Ausencia,
        adminId: String
    ) async throws {
        let ausenciaDict = try ausencia.asFirestoreDictionary()
        let batch = FirestorePaths.db().batch()
        let ref = FirestorePaths.empleado(negocioId: negocioId, empleadoId: empleadoId)

        batch.updateData([
            "ausencias": FieldValue.arrayUnion([ausenciaDict]),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: ref)

        auditoriaService.agregarABatch(
            batch,
            negocioId: negocioId,
            usuarioId: adminId,
            accion: "registrar_ausencia",
            entidad: "empleado",
            entidadId: empleadoId,
            valorNuevo: [
                "tipo": ausencia.tipo,
                "fechaInicio": ausencia.fechaInicio,
                "fechaFin": ausencia.fechaFin
            ]
        )

        try await batch.commit()
    }
}
