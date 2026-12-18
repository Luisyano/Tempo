import SwiftUI

struct TempoErrorBanner: View {
    let mensaje: String
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(TempoColors.rojoError)
            
            Text(mensaje)
                .font(TempoTypography.etiquetaPequena.weight(.medium))
                .foregroundStyle(TempoColors.textoPrincipal)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(TempoColors.rojoError)
                        .padding(4)
                        .background(TempoColors.rojoError.opacity(0.1))
                        .clipShape(Circle())
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(TempoColors.tintRojoSuave)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(TempoColors.rojoError.opacity(0.2), lineWidth: 1)
        )
    }
}

#Preview("Error Banner") {
    VStack(spacing: 16) {
        TempoErrorBanner(mensaje: "El correo o la contraseña son incorrectos.")
        TempoErrorBanner(mensaje: "Sin conexión a internet. Los datos se guardarán después.", onDismiss: {})
    }
    .padding()
    .background(TempoColors.fondo)
}