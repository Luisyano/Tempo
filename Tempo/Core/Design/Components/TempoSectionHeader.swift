import SwiftUI

struct TempoSectionHeader: View {
    let titulo: String
    var subtitulo: String? = nil
    var accionTitulo: String? = nil
    var accion: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(TempoTypography.subtitulo)
                    .foregroundStyle(TempoColors.textoPrincipal)
                
                if let subtitulo {
                    Text(subtitulo)
                        .font(TempoTypography.etiquetaPequena)
                        .foregroundStyle(TempoColors.textoApagado)
                }
            }

            Spacer()

            if let accionTitulo, let accion {
                Button(action: accion) {
                    HStack(spacing: 3) {
                        Text(accionTitulo)
                            .font(TempoTypography.nota.weight(.semibold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(TempoColors.azulTempo)
                }
            }
        }
        .padding(.horizontal, 4)
    }
}