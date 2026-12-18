import SwiftUI

struct NotificacionesPermisoView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            // 1. Ícono
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(TempoColors.degradadoPrincipal)
                    .frame(width: 96, height: 96)
                    .shadow(color: TempoColors.azulTempo.opacity(0.3), radius: 20, y: 10)
                
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
            }
            
            // 2. Textos
            VStack(spacing: 4) {
                Text("Mantente siempre al día").font(TempoTypography.tituloGrande)
                Text("Recibe alertas de turnos y cambios aprobados")
                    .font(TempoTypography.cuerpoSecundario)
                    .foregroundStyle(TempoColors.textoSecundario)
            }
            
            // 3. Lista de beneficios
            VStack(spacing: 0) {
                beneficio(icono: "clock", texto: "Turnos publicados y recordatorios 15 min antes", color: TempoColors.azulTempo)
                Divider().padding(.leading, 50)
                beneficio(icono: "arrow.left.arrow.right", texto: "Respuestas a tus solicitudes de cambio", color: TempoColors.violetaTempo)
                Divider().padding(.leading, 50)
                beneficio(icono: "rectangle.portrait.and.arrow.right", texto: "Recordatorios de salida pendiente", color: TempoColors.cianTempo)
            }
            .background(TempoColors.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 20)
            
            Spacer()
            
            // 4. Botones
            VStack(spacing: 10) {
                TempoButton(titulo: "Activar notificaciones", estilo: .primarioGradiente) {
                    Task { _ = try? await NotificationService().solicitarPermiso(); dismiss() }
                }
                Button("Ahora no") { dismiss() }
                    .font(TempoTypography.cuerpoSecundario.weight(.medium))
                    .foregroundStyle(TempoColors.textoSecundario)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(TempoColors.fondo.ignoresSafeArea())
    }
    
    private func beneficio(icono: String, texto: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(texto).font(TempoTypography.etiquetaPequena)
            Spacer()
        }
        .padding(14)
    }
}