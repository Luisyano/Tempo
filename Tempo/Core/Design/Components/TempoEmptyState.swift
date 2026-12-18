import SwiftUI

struct TempoEmptyState: View {
    let icono: String
    let titulo: String
    let mensaje: String
    var tituloBoton: String? = nil
    var accionBoton: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icono)
                .font(.system(size: 40))
                .foregroundStyle(TempoColors.textoApagado)
            
            Text(titulo)
                .font(TempoTypography.subtitulo)
                .foregroundStyle(TempoColors.textoPrincipal)
                .multilineTextAlignment(.center)
            
            Text(mensaje)
                .font(TempoTypography.cuerpoSecundario)
                .foregroundStyle(TempoColors.textoSecundario)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)

            if let tituloBoton, let accionBoton {
                TempoButton(titulo: tituloBoton, estilo: .secundario) {
                    accionBoton()
                }
                .padding(.top, 8)
                .padding(.horizontal, 40)
            }
        }
        .padding(30)
    }
}