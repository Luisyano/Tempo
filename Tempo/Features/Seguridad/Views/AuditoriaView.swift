import SwiftUI
import FirebaseFirestore

struct AuditoriaView: View {
    let negocioId: String
    @Environment(\.dismiss) private var dismiss
    @State private var eventos: [AuditoriaEntry] = []
    @State private var filtro = "Todo"
    @State private var error: String?
    @State private var cargando = true
    private let filtros = ["Todo", "turno", "solicitud", "empleado", "asistencia", "negocio"]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Registro de cambios en el negocio").foregroundStyle(TempoColors.textoSecundario)
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(filtros, id: \.self) { f in
                                Button { filtro = f } label: { Text(f.capitalized).font(.caption.bold()).padding(10).background(filtro == f ? TempoColors.tintAzulSuave : TempoColors.tarjeta, in: Capsule()) }
                            }
                        }
                    }
                    if cargando { ProgressView() }
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                    ForEach(eventos.filter { filtro == "Todo" || $0.entidad == filtro }) { e in
                        HStack(alignment: .top) {
                            TempoIconTile(icono: "clock.arrow.circlepath")
                            VStack(alignment: .leading, spacing: 6) {
                                Text(e.accion.replacingOccurrences(of: "_", with: " ").capitalized).font(.headline)
                                TempoBadge(texto: e.entidad.capitalized)
                                Text(e.fechaHora?.formatted() ?? "Fecha pendiente").font(.caption)
                                if let valores = e.valorNuevo {
                                    ForEach(valores.keys.sorted(), id: \.self) { k in Text(k + ": " + (valores[k] ?? "")).font(.caption) }
                                }
                            }
                            Spacer()
                        }.padding(14).tempoPanel()
                    }
                    TempoInfoNote(texto: "Registro de solo lectura; no se pueden modificar los eventos desde esta pantalla.", icono: "lock.shield")
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Auditoría").toolbar { Button("Cerrar") { dismiss() } }.task {
                defer { cargando = false }
                do {
                    let snap = try await FirestorePaths.auditoria(negocioId: negocioId).order(by: "fechaHora", descending: true).limit(to: 200).getDocuments()
                    eventos = try snap.documents.map { try $0.data(as: AuditoriaEntry.self) }
                } catch { self.error = FirebaseMensaje.explicar(error) }
            }
        }
    }
}
