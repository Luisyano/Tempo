import SwiftUI

struct EntradaRegistradaView: View {
    let tipo: TipoMarcacion
    let marca: Marcacion
    let asistencia: Asistencia
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 82))
                        .foregroundStyle(TempoColors.verdePuntual).padding(.top, 24)
                    Text(tipo == .entrada ? "¡Entrada registrada!" : "¡Marcación guardada!").font(.title.bold())
                    Text(marca.horaEfectiva.formatted()).foregroundStyle(TempoColors.textoSecundario)
                    if marca.fechaRecepcionServidor == nil {
                        TempoBadge(texto: "Pendiente de recepción del servidor", tipo: .advertencia)
                    } else if tipo == .entrada, let puntual = asistencia.puntual {
                        TempoBadge(texto: puntual ? "Puntual" : "Tardanza de \(asistencia.minutosTardanza ?? 0) min", tipo: puntual ? .exito : .advertencia)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Detalles de auditoría").font(.headline)
                        LabeledContent("Ubicación GPS", value: marca.distanciaMetros.map { "\(Int($0)) m" } ?? "Sin distancia")
                        if marca.biometriaConfirmada {
                            LabeledContent("Verificación histórica", value: "Biometría confirmada")
                        }
                        LabeledContent("Hora dispositivo", value: marca.fechaHoraDispositivo.formatted(date: .omitted, time: .standard))
                        LabeledContent("Hora servidor", value: marca.fechaRecepcionServidor?.formatted(date: .omitted, time: .standard) ?? "Pendiente")
                        LabeledContent("Método", value: marca.metodo.rawValue.capitalized)
                        if let motivo = marca.motivoManual { Text(motivo).font(.caption) }
                    }.font(.subheadline).padding(16).tempoPanel()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Cómo vas hoy").font(.headline)
                        LabeledContent("Entrada", value: asistencia.marcaciones.entrada?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—")
                        LabeledContent("Salida", value: asistencia.marcaciones.salida?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—")
                    }.padding(16).tempoPanel()
                    TempoButton(titulo: "Volver a marcación", iconoSistema: "arrow.left") { dismiss() }
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Registro de asistencia").navigationBarTitleDisplayMode(.inline)
        }
    }
}
