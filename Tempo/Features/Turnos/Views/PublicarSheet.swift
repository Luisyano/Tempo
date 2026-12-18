import SwiftUI

struct PublicarSheet: View {
    let semana: DateInterval
    let cantidad: Int
    var onPublicar: () async -> String?
    @Environment(\.dismiss) private var dismiss
    @State private var procesando = false
    @State private var error: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("REVISIÓN DE LOTE").font(.caption.bold()).foregroundStyle(TempoColors.azulTempo)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(cantidad)").font(.system(size: 40, weight: .bold, design: .rounded))
                        Text("turnos en borrador").font(.title3.bold())
                        Text(semana.start.formatted(date: .abbreviated, time: .omitted) + " – " + semana.end.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted))
                    }.foregroundStyle(.white).padding(20).frame(maxWidth: .infinity, alignment: .leading)
                        .background(TempoColors.degradadoPrincipal, in: RoundedRectangle(cornerRadius: 20))
                    TempoInfoNote(texto: "El servicio de publicación valida los borradores antes de guardar. Los horarios quedarán visibles para los empleados.")
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                    TempoButton(titulo: procesando ? "Publicando…" : "Confirmar y publicar \(cantidad) turnos", iconoSistema: "paperplane.fill") {
                        procesando = true
                        Task { error = await onPublicar(); procesando = false; if error == nil { dismiss() } }
                    }.disabled(procesando || cantidad == 0)
                    Button("Seguir editando borradores") { dismiss() }.frame(maxWidth: .infinity)
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Publicar semana").toolbar { Button("Cerrar") { dismiss() } }
        }
    }
}
