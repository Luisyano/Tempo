import SwiftUI

struct OfflineBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 14, weight: .bold))
            Text("Sin conexión. Los cambios se guardarán y se enviarán después.")
                .font(TempoTypography.etiquetaPequena.weight(.medium))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(TempoColors.ambarTardanza)
    }
}