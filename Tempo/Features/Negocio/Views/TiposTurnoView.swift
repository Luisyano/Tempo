import SwiftUI

struct TiposTurnoView: View {
    @Binding var tipos: [TipoTurno]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Configura los horarios de tu negocio").foregroundStyle(TempoColors.textoSecundario)
                    ForEach($tipos) { $tipo in
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: $tipo.activo) {
                                TextField("Nombre", text: $tipo.nombre).font(.headline)
                            }
                            TextField("Hora de inicio (HH:mm)", text: $tipo.horaInicio).textFieldStyle(.roundedBorder)
                            Stepper("Duración \(tipo.duracionHoras, specifier: "%.1f") h", value: $tipo.duracionHoras, in: 0.5...24, step: 0.5)
                        }.padding(16).tempoPanel().overlay(alignment: .leading) { Capsule().fill(Color(hex: tipo.colorHex)).frame(width: 4).padding(.vertical, 10) }
                    }
                    TempoButton(titulo: "Crear nuevo tipo", iconoSistema: "plus") {
                        tipos.append(TipoTurno(id: UUID().uuidString, nombre: "Nuevo turno", horaInicio: "08:00", duracionHoras: 6, colorHex: "#567CF7", activo: true))
                    }
                    TempoInfoNote(texto: "Los cambios se guardan al confirmar la configuración del negocio.")
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Tipos de turno").toolbar { Button("Listo") { dismiss() } }
        }
    }
}
