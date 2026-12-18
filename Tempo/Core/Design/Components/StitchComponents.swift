import SwiftUI

struct TempoIconTile: View {
    let icono: String
    var color: Color = TempoColors.azulTempo
    var body: some View {
        Image(systemName: icono).font(.system(size: 18, weight: .semibold))
            .foregroundStyle(color).frame(width: 42, height: 42)
            .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct TempoActionTile: View {
    let titulo: String
    let subtitulo: String
    let icono: String
    var color: Color = TempoColors.azulTempo
    var accion: () -> Void
    var body: some View {
        Button(action: accion) {
            HStack(spacing: 9) {
                TempoIconTile(icono: icono, color: color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(titulo).font(.subheadline.weight(.semibold)).foregroundStyle(TempoColors.textoPrincipal)
                    Text(subtitulo).font(.caption2).foregroundStyle(TempoColors.textoSecundario)
                }
                Spacer(minLength: 0)
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading).tempoPanel()
        }.buttonStyle(.plain)
    }
}

struct TempoInfoNote: View {
    let texto: String
    var icono: String = "info.circle.fill"
    var color: Color = TempoColors.azulTempo
    var body: some View {
        Label(texto, systemImage: icono).font(.footnote)
            .foregroundStyle(color).frame(maxWidth: .infinity, alignment: .leading)
            .padding(13).background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
    }
}

extension View {
    func tempoPanel() -> some View {
        self.background(TempoColors.tarjeta, in: RoundedRectangle(cornerRadius: TempoMetrics.radioTarjeta))
            .overlay(RoundedRectangle(cornerRadius: TempoMetrics.radioTarjeta).stroke(TempoColors.bordeSuave.opacity(0.55), lineWidth: 1))
            .shadow(color: TempoMetrics.sombraTarjetaColor, radius: 8, y: 2)
    }
}
