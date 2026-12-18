
import Foundation
import UserNotifications

final class NotificationService {
    private let center = UNUserNotificationCenter.current()

    func solicitarPermiso() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func programarNotificacionLocal(
        identificador: String,
        titulo: String,
        cuerpo: String,
        fecha: Date,
        userInfo: [AnyHashable: Any] = [:]
    ) async throws {
        guard fecha > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = titulo
        content.body = cuerpo
        content.sound = .default
        content.userInfo = userInfo

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fecha
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identificador, content: content, trigger: trigger)
        try await center.add(request)
    }

    func cancelarNotificaciones(identificadores: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: identificadores)
    }

    func cancelarPorPrefijo(_ prefijo: String) async {
        let pendientes = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pendientes.map(\.identifier).filter { $0.hasPrefix(prefijo) })
        let entregadas = await center.deliveredNotifications()
        center.removeDeliveredNotifications(withIdentifiers: entregadas.map(\.request.identifier).filter { $0.hasPrefix(prefijo) })
    }

    func cancelarTodasLasPendientes() {
        center.removeAllPendingNotificationRequests()
    }
}
