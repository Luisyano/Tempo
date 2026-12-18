import Foundation
import FirebaseAuth
import FirebaseFirestore

final class RegistroAdminService {
    private let auditoriaService: AuditoriaService

    init(auditoriaService: AuditoriaService = AuditoriaService()) {
        self.auditoriaService = auditoriaService
    }

    func registrarAdministrador(
        email: String,
        password: String,
        nombreNegocio: String,
        direccion: String,
        telefono: String,
        zonaHoraria: String = "America/Lima"
    ) async throws -> (uid: String, negocioId: String) {
        FirebaseSetup.configurarSiHaceFalta()
        let result = try await Auth.auth().createUser(withEmail: email.trimmed, password: password)
        let uid = result.user.uid

        do {
            let negocioRef = FirestorePaths.negocios().document()
            let negocioId = negocioRef.documentID

            let configuracionInicial: [String: Any] = [
                "descansoHabilitado": true,
                "descansoMinimoHoras": 11.0,
                "horasAnticipacionSolicitud": 24,
                "nombreDescanso": "Descanso",
                "toleranciaMinutos": 5
            ]

            let negocioData: [String: Any] = [
                "nombre": nombreNegocio.trimmed,
                "direccion": direccion.trimmed,
                "telefono": telefono.trimmed,
                "administradorId": uid,
                "zonaHoraria": zonaHoraria,
                "configuracionCompleta": false,
                "createdAt": FieldValue.serverTimestamp(),
                "updatedAt": FieldValue.serverTimestamp(),
                "configuracion": configuracionInicial,
                "tiposTurno": []
            ]

            let usuarioData: [String: Any] = [
                "negocioId": negocioId,
                "email": email.trimmed,
                "rol": RolUsuario.administrador.rawValue,
                "estado": EstadoCuenta.activo.rawValue,
                "debeCambiarPassword": false,
                "creadoPor": NSNull(),
                "createdAt": FieldValue.serverTimestamp()
            ]

            let batch = FirestorePaths.db().batch()
            batch.setData(negocioData, forDocument: negocioRef)
            batch.setData(usuarioData, forDocument: FirestorePaths.usuario(uid: uid))
            auditoriaService.agregarABatch(
                batch,
                negocioId: negocioId,
                usuarioId: uid,
                accion: "registrar_administrador",
                entidad: "negocio",
                entidadId: negocioId,
                valorNuevo: ["nombre": nombreNegocio.trimmed, "administradorId": uid]
            )

            try await batch.commit()
            return (uid: uid, negocioId: negocioId)
        } catch {
            let fallo = error as NSError
            if fallo.code == FirestoreErrorCode.permissionDenied.rawValue {
                // El lote fue denegado: solo revertimos la cuenta recién creada.
                try? await result.user.delete()
                throw TempoError.datosInvalidos(
                    "Firestore rechazó el registro. Verifica que las reglas de Tempo estén publicadas en el proyecto correcto y vuelve a intentarlo."
                )
            }
            // Un fallo de red puede dejar incierto si el lote llegó a confirmarse.
            // No se borra la cuenta en ese caso: el usuario puede intentar entrar.
            throw error
        }
    }
}
