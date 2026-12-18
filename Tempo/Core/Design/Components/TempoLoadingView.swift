import SwiftUI

struct TempoSplashView: View {
    @State private var animarLogo = false
    @State private var pulsoPuntos = false

    var body: some View {
        ZStack {
            TempoColors.degradadoPrincipal
                .ignoresSafeArea()

            VStack(spacing: TempoMetrics.espacioSM) {
                ZStack {
                    RoundedRectangle(cornerRadius: TempoMetrics.radioLogoSplash, style: .continuous)
                        .fill(TempoColors.tarjeta)
                        .frame(width: 120, height: 120)
                        .shadow(color: TempoColors.indigoTempo.opacity(0.30), radius: 22, x: 0, y: 12)

                    Image("TempoLogo").resizable().scaledToFit().frame(width: 84, height: 84).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .scaleEffect(animarLogo ? 1.0 : 0.72)
                .opacity(animarLogo ? 1.0 : 0.0)
                .padding(.bottom, TempoMetrics.espacioSM)

                Text("Tempo")
                    .font(TempoTypography.tituloGrande)
                    .foregroundStyle(Color.white)

                Text("El tiempo de tu equipo, mejor organizado")
                    .font(TempoTypography.cuerpoSecundario)
                    .foregroundStyle(Color.white.opacity(0.90))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 250)

                HStack(spacing: TempoMetrics.espacioSM) {
                    ForEach(0..<3, id: \.self) { indice in
                        Circle()
                            .fill(Color.white)
                            .frame(width: 8, height: 8)
                            .opacity(pulsoPuntos ? 1.0 : 0.35)
                            .scaleEffect(pulsoPuntos ? 1.15 : 0.9)
                            .animation(
                                .easeInOut(duration: 0.7)
                                    .repeatForever(autoreverses: true)
                                    .delay(Double(indice) * 0.2),
                                value: pulsoPuntos
                            )
                    }
                }
                .padding(.top, TempoMetrics.espacioXL)
            }
            .padding(TempoMetrics.espacioXL)
        }
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.72)) {
                animarLogo = true
            }
            pulsoPuntos = true
        }
    }
}
