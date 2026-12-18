import SwiftUI
import UserNotifications

struct NotificacionesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var entregadas: [UNNotification] = []
    @State private var permiso = false
    @State private var mostrarPermiso = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack { Text("Avisos del sistema").font(.title2.bold()); Spacer(); TempoBadge(texto: "\(entregadas.count) avisos") }
                    if entregadas.isEmpty { TempoInfoNote(texto: "No hay avisos entregados por iOS.", icono: "bell") }
                    ForEach(entregadas, id: \.request.identifier) { aviso in
                        HStack(alignment: .top) {
                            TempoIconTile(icono: "bell")
                            VStack(alignment: .leading, spacing: 6) {
                                Text(aviso.request.content.title).font(.headline)
                                Text(aviso.request.content.body).font(.footnote)
                                Text(aviso.date.formatted()).font(.caption).foregroundStyle(TempoColors.textoSecundario)
                            }
                            Spacer()
                        }.padding(14).tempoPanel()
                    }
                    TempoButton(titulo: permiso ? "Actualizar permiso" : "Activar notificaciones", iconoSistema: "bell.badge") { mostrarPermiso = true }
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Notificaciones").toolbar { Button("Cerrar") { dismiss() } }
                .task { await cargar() }.refreshable { await cargar() }
                .sheet(isPresented: $mostrarPermiso, onDismiss: { Task { await cargar() } }) { NotificacionesPermisoView() }
        }
    }
    private func cargar() async {
        let centro = UNUserNotificationCenter.current()
        entregadas = await centro.deliveredNotifications().filter { $0.request.identifier.hasPrefix("sol_") || $0.request.identifier.hasPrefix("turno_") }.sorted { $0.date > $1.date }
        let estado = await centro.notificationSettings()
        permiso = estado.authorizationStatus == .authorized
    }
}
