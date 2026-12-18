
import SwiftUI

struct TempoCard<Content: View>: View {
    var padding: CGFloat = TempoMetrics.espacioMD
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TempoColors.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: TempoMetrics.radioTarjeta, style: .continuous))
            .shadow(
                color: TempoMetrics.sombraTarjetaColor,
                radius: TempoMetrics.sombraTarjetaRadio,
                x: 0,
                y: TempoMetrics.sombraTarjetaY
            )
    }
}
