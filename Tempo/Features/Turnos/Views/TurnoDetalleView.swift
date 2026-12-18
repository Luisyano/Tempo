import SwiftUI

struct TurnoDetalleView: View {
    let turno: Turno
    var empleado: String = "Colaborador"
    var onEditar: (() -> Void)? = nil
    var onCancelar: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TurnoCard(turno: turno, mostrarChevron: false)
                    TempoBadge(texto: turno.estado.rawValue.capitalized, tipo: turno.estado == .borrador ? .advertencia : .info)
                    HStack {
                        TempoAvatar(nombre: empleado, tamaño: 44)
                        VStack(alignment: .leading) {
                            Text("Empleado asignado").font(.caption).foregroundStyle(TempoColors.textoSecundario)
                            Text(empleado).font(.headline)
                        }
                        Spacer()
                    }.padding(16).tempoPanel()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Historial de ediciones").font(.headline)
                        LabeledContent("Versión", value: String(turno.version))
                        if let fecha = turno.updatedAt { Text("Última actualización: " + fecha.formatted()).font(.footnote) }
                    }.padding(16).tempoPanel()
                    if let onEditar {
                        TempoButton(titulo: "Editar turno", iconoSistema: "pencil") { dismiss(); onEditar() }
                    }
                    if let onCancelar {
                        Button("Cancelar turno", role: .destructive) { dismiss(); onCancelar() }.frame(maxWidth: .infinity)
                    }
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Detalle de turno")
                .navigationBarTitleDisplayMode(.inline).toolbar { Button("Cerrar") { dismiss() } }
        }
    }
}
