import SwiftUI

enum TipoBadge {
    case exito, advertencia, error, info, feriado, neutral
    
    var fondo: Color {
        switch self {
        case .exito: return TempoColors.tintVerdeSuave
        case .advertencia: return TempoColors.tintAmbarSuave
        case .error: return TempoColors.tintRojoSuave
        case .info: return TempoColors.tintAzulSuave
        case .feriado: return TempoColors.tintVioletaSuave
        case .neutral: return TempoColors.tintGrisSuave
        }
    }
    
    var texto: Color {
        switch self {
        case .exito: return TempoColors.verdePuntual
        case .advertencia: return TempoColors.ambarTardanza
        case .error: return TempoColors.rojoError
        case .info: return TempoColors.azulTempo
        case .feriado: return TempoColors.violetaTempo
        case .neutral: return TempoColors.textoSecundario
        }
    }
}

struct TempoBadge: View {
    let texto: String
    var tipo: TipoBadge = .info
    var iconoSistema: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let iconoSistema {
                Image(systemName: iconoSistema)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(texto)
                .font(TempoTypography.etiquetaPequena.weight(.semibold))
        }
        .foregroundStyle(tipo.texto)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tipo.fondo)
        .clipShape(Capsule())
    }
}