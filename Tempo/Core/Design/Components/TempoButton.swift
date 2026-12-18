import SwiftUI

enum EstiloBotonTempo {
    case primarioGradiente
    case secundario
    case texto
}

struct TempoButton: View {
    let titulo: String
    var estilo: EstiloBotonTempo = .primarioGradiente
    var iconoSistema: String? = nil
    var accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 8) {
                Text(titulo)
                    .font(TempoTypography.subtitulo)
                if let iconoSistema {
                    Image(systemName: iconoSistema)
                        .font(.system(size: 15, weight: .bold))
                }
            }
            .foregroundStyle(colorTexto)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(fondo)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(
                color: estilo == .primarioGradiente ? TempoColors.azulTempo.opacity(0.35) : .clear,
                radius: 10, x: 0, y: 6
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var fondo: some View {
        switch estilo {
        case .primarioGradiente: TempoColors.degradadoPrincipal
        case .secundario: TempoColors.tintAzulSuave
        case .texto: Color.clear
        }
    }

    private var colorTexto: Color {
        switch estilo {
        case .primarioGradiente: return .white
        case .secundario: return TempoColors.azulTempo
        case .texto: return TempoColors.azulTempo
        }
    }
}