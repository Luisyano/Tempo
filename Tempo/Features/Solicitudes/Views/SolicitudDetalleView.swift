import SwiftUI
import FirebaseFirestore

struct SolicitudDetalleView: View {
    let negocioId: String
    let solicitud: Solicitud
    let solicitante: String
    let companero: String
    @Environment(\.dismiss) private var dismiss
    @State private var datosAudio: Data?
    @State private var errorAudio: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TempoBadge(texto: solicitud.estado.rawValue.replacingOccurrences(of: "_", with: " ").capitalized, tipo: .info)
                    HStack {
                        TempoAvatar(nombre: solicitante, tamaño: 40)
                        Text(solicitante).font(.subheadline.bold())
                        Spacer()
                        Image(systemName: "arrow.left.arrow.right").foregroundStyle(TempoColors.azulTempo)
                        Spacer()
                        TempoAvatar(nombre: companero, tamaño: 40)
                        Text(companero).font(.subheadline.bold())
                    }.padding(14).tempoPanel()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Motivo").font(.headline)
                        Text(solicitud.motivoTexto)
                        if solicitud.tieneAudio == true {
                            if let datosAudio { AudioPlayerView(datos: datosAudio) }
                            else { Button("Cargar nota de voz") { Task { await cargarAudio() } } }
                            if let errorAudio { Text(errorAudio).font(.caption).foregroundStyle(.red) }
                        }
                        if let motivo = solicitud.justificacionRechazo { TempoInfoNote(texto: motivo, color: TempoColors.rojoError) }
                        Text("\(solicitud.reasignaciones.count) turno(s) asociado(s)").font(.caption)
                    }.padding(16).tempoPanel()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Historial de estados").font(.headline)
                        evento("Enviada", solicitud.fechaCreacion)
                        evento("Respuesta del compañero", solicitud.fechaRespuestaCompanero)
                        evento("Decisión del administrador", solicitud.fechaDecisionAdmin)
                        evento("Cancelación", solicitud.fechaCancelacion)
                        evento("Vencimiento", solicitud.fechaVencimiento)
                    }.padding(16).tempoPanel()
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Detalle de solicitud").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Cerrar") { dismiss() } }
        }
    }
    private func cargarAudio() async {
        guard let id = solicitud.id else { return }
        do {
            let snap = try await FirestorePaths.audio(negocioId: negocioId, solicitudId: id).getDocument()
            datosAudio = try snap.data(as: DocumentoMedia.self).archivo
        } catch { errorAudio = FirebaseMensaje.explicar(error) }
    }
    @ViewBuilder private func evento(_ titulo: String, _ fecha: Date?) -> some View {
        if let fecha { Label(titulo + " · " + fecha.formatted(), systemImage: "checkmark.circle").font(.footnote).foregroundStyle(TempoColors.azulTempo) }
    }
}
