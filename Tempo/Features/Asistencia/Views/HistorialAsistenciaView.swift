import SwiftUI
import FirebaseFirestore

struct HistorialAsistenciaView: View {
    let negocioId: String
    let empleadoId: String
    @Environment(\.dismiss) private var dismiss
    @State private var asistencias: [Asistencia] = []
    @State private var error: String?
    @State private var cargando = true
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if cargando { ProgressView() }
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Jornadas completas").font(.caption)
                            Text("\(asistencias.filter { $0.estado == .completa }.count)").font(.title.bold())
                        }
                        Spacer()
                        VStack(alignment: .leading) {
                            Text("Tardanzas").font(.caption)
                            Text("\(asistencias.filter { ($0.minutosTardanzaCorregido ?? $0.minutosTardanza ?? 0) > 0 }.count)").font(.title.bold())
                        }
                    }.padding(16).tempoPanel()
                    Text("Marcaciones recientes").font(.headline)
                    TempoInfoNote(texto: "Si falta una salida o entrada, solicita la corrección al administrador.")
                    if asistencias.isEmpty && !cargando { TempoInfoNote(texto: "Sin marcaciones registradas.", icono: "clock") }
                    ForEach(asistencias) { a in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(a.marcaciones.entrada?.horaEfectiva.formatted(date: .abbreviated, time: .omitted) ?? "Fecha no disponible").font(.headline)
                                Spacer()
                                TempoBadge(texto: a.estado.rawValue.replacingOccurrences(of: "_", with: " "), tipo: a.estado == .completa ? .exito : .neutral)
                            }
                            LabeledContent("Entrada", value: a.marcaciones.entrada?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—")
                            LabeledContent("Inicio descanso", value: a.marcaciones.inicioDescanso?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—")
                            LabeledContent("Fin descanso", value: a.marcaciones.finDescanso?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—")
                            LabeledContent("Salida", value: a.marcaciones.salida?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—")
                        }.font(.subheadline).padding(16).tempoPanel()
                    }
                }.padding(20)
            }.background(TempoColors.fondo)
            .navigationTitle("Historial de asistencia")
            .toolbar { Button("Cerrar") { dismiss() } }
            .task {
                defer { cargando = false }
                do {
                    let snap = try await FirestorePaths.asistencias(negocioId: negocioId).whereField("empleadoId", isEqualTo: empleadoId).getDocuments()
                    asistencias = try snap.documents.map { try $0.data(as: Asistencia.self) }.sorted { ($0.marcaciones.entrada?.fechaHoraDispositivo ?? .distantPast) > ($1.marcaciones.entrada?.fechaHoraDispositivo ?? .distantPast) }
                } catch { self.error = FirebaseMensaje.explicar(error) }
            }
        }
    }
}
