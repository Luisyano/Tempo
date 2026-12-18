import SwiftUI

struct JornadaProgressView: View {
    let estado: EstadoAsistencia
    let descansoHabilitado: Bool
    let horaEntrada: Date?
    let horaSalida: Date?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            paso(icono: "arrow.right.to.line", titulo: "Entrada", hora: horaEntrada, activo: estado != .sinMarcar)
            
            lineaConectora(activo: estado == .enCurso || estado == .enDescanso || estado == .completa)
            
            if descansoHabilitado {
                paso(icono: "cup.and.saucer.fill", titulo: "Descanso", hora: nil, activo: estado == .enDescanso || estado == .completa)
                lineaConectora(activo: estado == .completa)
            }
            
            paso(icono: "arrow.left.to.line", titulo: "Salida", hora: horaSalida, activo: estado == .completa)
        }
        .padding(.vertical, 8)
    }

    private func paso(icono: String, titulo: String, hora: Date?, activo: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icono)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(activo ? .white : TempoColors.textoSecundario)
                .frame(width: 36, height: 36)
                .background(activo ? TempoColors.azulTempo : TempoColors.fondo)
                .clipShape(Circle())
                .overlay(Circle().stroke(activo ? Color.clear : TempoColors.bordeSuave, lineWidth: 1))

            Text(titulo)
                .font(TempoTypography.etiquetaPequena.weight(activo ? .bold : .medium))
                .foregroundStyle(activo ? TempoColors.textoPrincipal : TempoColors.textoSecundario)

            if let hora {
                Text(hora.formatted(date: .omitted, time: .shortened))
                    .font(TempoTypography.etiquetaPequena.monospacedDigit())
                    .foregroundStyle(TempoColors.textoApagado)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func lineaConectora(activo: Bool) -> some View {
        Rectangle()
            .fill(activo ? TempoColors.verdePuntual : TempoColors.bordeSuave)
            .frame(height: 2)
            .padding(.top, 17)
            .frame(maxWidth: 30)
    }
}