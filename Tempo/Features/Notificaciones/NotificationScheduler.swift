import Foundation

final class NotificationScheduler {
    private let notificationService: NotificationService

    init(notificationService: NotificationService = NotificationService()) {
        self.notificationService = notificationService
    }

    func reprogramarProximos7Dias(turnos: [Turno], anticipacionMinutos: Int = 30, ahora: Date = Date()) async throws {
        await notificationService.cancelarPorPrefijo("turno_")

        let anticipacionSegura = max(1, anticipacionMinutos)
        let limite7Dias = ahora.addingTimeInterval(7 * 86400)

        let candidatos = turnos
            .filter { turno in
                guard turno.estado == .publicado || turno.estado == .editado else { return false }
                let aviso = turno.fechaInicio.addingTimeInterval(TimeInterval(-anticipacionSegura * 60))
                return aviso > ahora && aviso <= limite7Dias
            }
            .sorted { $0.fechaInicio < $1.fechaInicio }
            .prefix(50)

        for turno in candidatos {
            let id = "turno_\(turno.id ?? UUID().uuidString)"
            let fechaAviso = turno.fechaInicio.addingTimeInterval(TimeInterval(-anticipacionSegura * 60))
            try await notificationService.programarNotificacionLocal(
                identificador: id,
                titulo: "Turno próximo: \(turno.tipoNombre)",
                cuerpo: "Tu turno inicia en \(anticipacionSegura) minutos.",
                fecha: fechaAviso,
                userInfo: ["turnoId": turno.id ?? ""]
            )
        }
    }
}
