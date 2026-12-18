import SwiftUI

struct CuentaBloqueadaView: View {
    @EnvironmentObject var appContainer: AppContainer
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // 1. Ícono de bloqueo
            Image(systemName: "lock.slash.fill")
                .font(.system(size: 40))
                .foregroundStyle(TempoColors.rojoError)
                .frame(width: 96, height: 96)
                .background(TempoColors.tintRojoSuave)
                .clipShape(Circle())
            
            // 2. Textos
            VStack(spacing: 8) {
                Text("Cuenta inactiva").font(TempoTypography.tituloGrande)
                Text("Tu acceso ha sido deshabilitado por el administrador de tu negocio.")
                    .font(TempoTypography.cuerpoSecundario)
                    .foregroundStyle(TempoColors.textoSecundario)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
            }
            
            // 3. Lista de consecuencias
            VStack(spacing: 0) {
                filaInfo(icono: "calendar.badge.exclamationmark", texto: "No puedes ver turnos ni marcar asistencia", color: TempoColors.rojoError)
                Divider().padding(.leading, 50)
                filaInfo(icono: "clock.arrow.circlepath", texto: "Tu historial de asistencias se conserva intacto", color: TempoColors.azulTempo)
                Divider().padding(.leading, 50)
                filaInfo(icono: "person.crop.circle.badge.questionmark", texto: "Si crees que es un error, contacta al administrador de tu negocio.", color: TempoColors.textoSecundario)
            }
            .background(TempoColors.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 20)
            
            Spacer()
            
            // 4. Botón Cerrar Sesión
            TempoButton(
                titulo: "Cerrar sesión",
                estilo: .secundario,
                iconoSistema: "rectangle.portrait.and.arrow.right"
            ) {
                appContainer.cerrarSesion()
            }
            .foregroundStyle(TempoColors.rojoError)
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(TempoColors.fondo.ignoresSafeArea())
    }
    
    private func filaInfo(icono: String, texto: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icono).font(.system(size: 18)).foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.1))
                .clipShape(Circle())
            Text(texto).font(TempoTypography.etiquetaPequena).foregroundStyle(TempoColors.textoPrincipal)
                .padding(.top, 6)
            Spacer()
        }
        .padding(14)
    }
}
