
import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class SolicitudesViewModel: ObservableObject {
    @Published var solicitudes: [Solicitud] = []
    @Published var estaCargando: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String
    private let repository: SolicitudRepository
    private let aprobacionService: AprobacionService
    private let vencimientoService: VencimientoService
    private var listener: ListenerRegistration?

    init(negocioId: String) {
        self.negocioId = negocioId
        self.repository = SolicitudRepository(negocioId: negocioId)
        self.aprobacionService = AprobacionService(negocioId: negocioId)
        self.vencimientoService = VencimientoService(negocioId: negocioId)
    }

    deinit {
        listener?.remove()
    }

    func observarSolicitudes(usuarioId: String, esAdmin: Bool) {
        listener?.remove()
        listener = repository.escucharSolicitudes(usuarioId: usuarioId, esAdmin: esAdmin) { [weak self] result in
            Task { @MainActor in
                switch result {
                case .success(let items):
                    let actualizadas = (try? await self?.vencimientoService.procesarVencidas(en: items)) ?? items
                    self?.solicitudes = actualizadas
                case .failure(let error):
                    self?.mensajeError = FirebaseMensaje.explicar(error)
                }
            }
        }
    }

    func crearSolicitud(
        tipo: TipoSolicitud,
        solicitanteId: String,
        companeroId: String,
        reasignaciones: [Reasignacion],
        motivoTexto: String,
        fechaLimite: Date,
        audio: NotaVoz? = nil
    ) async {
        let motivoLimpio = motivoTexto.trimmed
        guard !motivoLimpio.isEmpty else {
            mensajeError = "Debes indicar un motivo en texto para enviar la solicitud."
            return
        }

        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }

        let nueva = Solicitud(
            id: nil,
            negocioId: negocioId,
            tipo: tipo,
            solicitanteId: solicitanteId,
            companeroId: companeroId,
            participantesIds: [solicitanteId, companeroId],
            reasignaciones: reasignaciones,
            motivoTexto: motivoLimpio,
            tieneAudio: audio != nil,
            estado: .pendienteCompanero,
            fechaCreacion: Date(),
            fechaLimite: fechaLimite,
            fechaRespuestaCompanero: nil,
            fechaDecisionAdmin: nil,
            fechaCancelacion: nil,
            fechaVencimiento: nil,
            decididoPor: nil,
            justificacionRechazo: nil
        )

        do {
            _ = try await repository.crearSolicitud(nueva, audio: audio)
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: "No se pudo crear la solicitud.")
        }
    }

    func responderCompanero(solicitudId: String, aceptar: Bool) async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }
        do {
            try await repository.responderCompanero(solicitudId: solicitudId, aceptar: aceptar)
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: "No se pudo registrar tu respuesta.")
        }
    }

    func aprobar(solicitudId: String, adminId: String) async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }
        do {
            try await aprobacionService.aprobar(solicitudId: solicitudId, adminId: adminId)
        } catch let error as TempoError {
            mensajeError = error.errorDescription
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: "No se pudo aprobar la solicitud.")
        }
    }

    func rechazarAdmin(solicitudId: String, adminId: String, justificacion: String) async {
        guard !justificacion.trimmed.isEmpty else {
            mensajeError = "Debes ingresar una justificación para rechazar."
            return
        }
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }
        do {
            try await repository.rechazarPorAdmin(solicitudId: solicitudId, adminId: adminId, justificacion: justificacion)
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: "No se pudo rechazar la solicitud.")
        }
    }

    func cancelar(solicitudId: String) async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }
        do {
            try await repository.cancelarSolicitud(solicitudId: solicitudId)
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: "No se pudo cancelar la solicitud.")
        }
    }
}
