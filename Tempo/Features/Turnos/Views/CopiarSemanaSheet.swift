import SwiftUI

struct CopiarSemanaSheet: View {
    let destino: Date
    var onCopiar: (Date) async throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var desplazamiento = -1
    @State private var procesando = false
    @State private var error: String?
    private var origen: Date { Calendar.current.date(byAdding: .day, value: desplazamiento * 7, to: destino) ?? destino }
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Semana origen").font(.caption.bold())
                    HStack {
                        Button { desplazamiento -= 1 } label: { Image(systemName: "chevron.left") }
                        Spacer()
                        Text(origen.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                        Spacer()
                        Button { desplazamiento += 1 } label: { Image(systemName: "chevron.right") }.disabled(desplazamiento >= -1)
                    }
                    Image(systemName: "arrow.down.circle.fill").foregroundStyle(TempoColors.azulTempo).frame(maxWidth: .infinity)
                    LabeledContent("Semana destino", value: destino.formatted(date: .abbreviated, time: .omitted))
                }.padding(16).tempoPanel()
                TempoInfoNote(texto: "Se omitirán los empleados inactivos, fechas pasadas y turnos que no cumplan las validaciones.")
                if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                TempoButton(titulo: procesando ? "Copiando…" : "Copiar como borradores", iconoSistema: "doc.on.doc") {
                    procesando = true
                    Task { defer { procesando = false }; do { try await onCopiar(origen); dismiss() } catch { self.error = FirebaseMensaje.explicar(error) } }
                }.disabled(procesando)
                Spacer()
            }.padding(20).background(TempoColors.fondo).navigationTitle("Copiar semana").toolbar { Button("Cerrar") { dismiss() } }
        }.presentationDetents([.medium, .large])
    }
}
