import Foundation
import FirebaseFirestore

@MainActor
final class EventListenerService {
    private let negocioId: String
    private let notificationService: NotificationService
    private var listener: ListenerRegistration?
    private var inicializado = false

    init(negocioId: String, notificationService: NotificationService = NotificationService()) {
        self.negocioId = negocioId
        self.notificationService = notificationService
    }

    deinit {
        listener?.remove()
    }

    func iniciarEscuchaSolicitudes(paraUsuarioId usuarioId: String, esAdmin: Bool = false) {
        listener?.remove()
        inicializado = false

        let coleccion = FirestorePaths.solicitudes(negocioId: negocioId)
        let consulta: Query = esAdmin ? coleccion : coleccion.whereField("participantesIds", arrayContains: usuarioId)
        listener = consulta.addSnapshotListener { [weak self] snapshot, _ in
                Task { @MainActor in
                    guard let self else { return }
                    if !self.inicializado {
                        self.inicializado = true
                        return
                    }
                    guard let changes = snapshot?.documentChanges else { return }

                    for change in changes where change.type == .modified || change.type == .added {
                        let data = change.document.data()
                        let estadoRaw = (data["estado"] as? String) ?? ""
                        let estadoLegible = estadoRaw.replacingOccurrences(of: "_", with: " ").capitalized

                        try? await self.notificationService.programarNotificacionLocal(
                            identificador: "sol_\(change.document.documentID)_\(UUID().uuidString)",
                            titulo: change.type == .added ? "Nueva solicitud" : "Actualización en solicitud",
                            cuerpo: "Estado actual: \(estadoLegible)",
                            fecha: Date().addingTimeInterval(2)
                        )
                    }
                }
            }
    }

    func detenerEscucha() {
        listener?.remove()
        listener = nil
        inicializado = false
    }
}
