import SwiftUI

struct TempoTextField: View {
    let titulo: String
    let placeholder: String
    @Binding var texto: String
    var isSecure: Bool = false
    var iconoSistema: String? = nil
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo.uppercased())
                .font(TempoTypography.etiquetaPequena.weight(.bold))
                .foregroundStyle(TempoColors.textoSecundario)
            
            HStack(spacing: 10) {
                if let iconoSistema {
                    Image(systemName: iconoSistema)
                        .foregroundStyle(TempoColors.textoApagado)
                        .frame(width: 20)
                }
                
                if isSecure {
                    SecureField(placeholder, text: $texto)
                        .font(TempoTypography.cuerpo)
                        .keyboardType(keyboardType)
                } else {
                    TextField(placeholder, text: $texto)
                        .font(TempoTypography.cuerpo)
                        .keyboardType(keyboardType)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background(TempoColors.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(TempoColors.bordeSuave, lineWidth: 1.5)
            )
        }
    }
}