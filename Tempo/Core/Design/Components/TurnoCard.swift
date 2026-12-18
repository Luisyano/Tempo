import SwiftUI

struct TurnoCard: View {
    let turno: Turno
    var mostrarChevron: Bool = true

    private var colorTurno: Color {
        switch turno.tipoNombre.lowercased() {
        case "mañana": return TempoColors.turnoManana
        case "tarde": return TempoColors.turnoTarde
        case "noche": return TempoColors.turnoNoche
        default: return TempoColors.azulTempo
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(colorTurno)
                .frame(width: 5)

            HStack(spacing: 12) {
                VStack(spacing: 1) {
                    Text(turno.fechaInicio.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(colorTurno)
                    Text(turno.fechaInicio.formatted(.dateTime.day()))
                        .font(TempoTypography.subtitulo.monospacedDigit())
                        .foregroundStyle(colorTurno)
                }
                .frame(width: 44, height: 44)
                .background(colorTurno.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Turno \(turno.tipoNombre)")
                            .font(TempoTypography.cuerpoSecundario.weight(.bold))
                            .foregroundStyle(TempoColors.textoPrincipal)

                        if turno.estado == .editado {
                            TempoBadge(texto: "Editado", tipo: .advertencia)
                        }
                    }

                    Text("\(turno.fechaInicio.formatted(date: .omitted, time: .shortened)) – \(turno.fechaFinCalculada.formatted(date: .omitted, time: .shortened)) (\(Int(turno.duracionHoras))h)")
                        .font(TempoTypography.nota.monospacedDigit())
                        .foregroundStyle(TempoColors.textoSecundario)
                }

                Spacer()

                if mostrarChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(TempoColors.textoApagado)
                        .padding(.trailing, 12)
                }
            }
            .padding(.vertical, 10)
            .padding(.leading, 12)
        }
        .frame(maxWidth: .infinity)
        .background(TempoColors.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: TempoMetrics.sombraTarjetaColor, radius: TempoMetrics.sombraTarjetaRadio, x: 0, y: TempoMetrics.sombraTarjetaY)
    }
}