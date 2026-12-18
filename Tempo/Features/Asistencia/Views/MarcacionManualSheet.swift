import SwiftUI

struct MarcacionManualSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var motivo: String
    var onEnviar: () -> Void
    @State private var causa = "Fallo de señal GPS"
    @State private var detalle = ""
    private let causas = ["Fallo de señal GPS", "Permiso de ubicación", "Dispositivo temporal", "Otro motivo"]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TempoInfoNote(texto: "Protocolo de contingencia · Las marcaciones manuales quedan identificadas para revisión.", icono: "exclamationmark.shield", color: TempoColors.ambarTardanza)
                    Text("Motivo de respaldo").font(.headline)
                    ForEach(causas, id: \.self) { c in
                        Button { causa = c } label: {
                            HStack {
                                Image(systemName: causa == c ? "largecircle.fill.circle" : "circle").foregroundStyle(TempoColors.azulTempo)
                                Text(c).foregroundStyle(TempoColors.textoPrincipal)
                                Spacer()
                            }.padding(14).tempoPanel()
                        }.buttonStyle(.plain)
                    }
                    Text("Describe el motivo detallado").font(.headline)
                    TextField("Explica qué ocurrió", text: $detalle, axis: .vertical).lineLimit(3...5).padding(14).tempoPanel()
                    Text("\(detalle.count) caracteres").font(.caption).foregroundStyle(TempoColors.textoSecundario)
                    TempoInfoNote(texto: "Se conservará el motivo de la marcación manual para revisión del administrador.", icono: "doc.text.magnifyingglass")
                    TempoButton(titulo: "Confirmar y registrar", iconoSistema: "checkmark.circle") {
                        motivo = causa + " · " + detalle.trimmed
                        onEnviar()
                        dismiss()
                    }.disabled(detalle.trimmed.count < 15)
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Marcación manual").toolbar { Button("Cancelar") { dismiss() } }
        }.presentationDetents([.large])
    }
}
