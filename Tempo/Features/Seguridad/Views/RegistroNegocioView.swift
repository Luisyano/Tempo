import SwiftUI

struct RegistroNegocioView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appContainer: AppContainer
    @State private var nombre = ""
    @State private var direccion = ""
    @State private var telefono = ""
    @State private var email = ""
    @State private var password = ""
    @State private var cargando = false
    @State private var error: String?

    private var datosCompletos: Bool {
        !nombre.trimmed.isEmpty && !direccion.trimmed.isEmpty && email.trimmed.contains("@") && password.count >= 6
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        Text("PASO 1 DE 5").font(TempoTypography.etiquetaPequena.bold())
                            .foregroundStyle(TempoColors.azulTempo)
                        Spacer()
                        Text("Configuración inicial").font(.caption).foregroundStyle(TempoColors.textoSecundario)
                    }
                    ProgressView(value: 1, total: 5).tint(TempoColors.azulTempo)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tu negocio").font(TempoTypography.tituloGrande)
                        Text("Lo básico para empezar a programar turnos y gestionar asistencia.")
                            .font(TempoTypography.cuerpoSecundario).foregroundStyle(TempoColors.textoSecundario)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        TempoTextField(titulo: "Nombre del negocio", placeholder: "Nombre comercial", texto: $nombre, iconoSistema: "storefront")
                        TempoTextField(titulo: "Dirección principal", placeholder: "Dirección de la sede", texto: $direccion, iconoSistema: "mappin.and.ellipse")
                        TempoTextField(titulo: "Teléfono", placeholder: "+51", texto: $telefono, iconoSistema: "phone", keyboardType: .phonePad)
                        HStack {
                            Image(systemName: "clock").foregroundStyle(TempoColors.azulTempo)
                            Text("America/Lima").font(.subheadline)
                            Spacer()
                            TempoBadge(texto: "Zona inicial", tipo: .neutral)
                        }
                    }.padding(16).tempoPanel()
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Cuenta de administrador").font(TempoTypography.subtitulo)
                        TempoTextField(titulo: "Correo electrónico", placeholder: "Correo del administrador", texto: $email, iconoSistema: "envelope", keyboardType: .emailAddress)
                        TempoTextField(titulo: "Contraseña", placeholder: "Mínimo 6 caracteres", texto: $password, isSecure: true, iconoSistema: "lock")
                    }.padding(16).tempoPanel()
                    if let error { TempoErrorBanner(mensaje: error) }
                    TempoInfoNote(texto: "Después podrás elegir la geozona, los tipos de turno y las reglas de asistencia.")
                    TempoButton(titulo: cargando ? "Creando negocio…" : "Continuar a geozona", iconoSistema: "arrow.right") { registrar() }
                        .disabled(cargando || !datosCompletos)
                        .opacity(cargando || !datosCompletos ? 0.6 : 1)
                }.padding(20)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationTitle("Configurar negocio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() }.disabled(cargando) } }
            .interactiveDismissDisabled(cargando)
        }
    }

    private func registrar() {
        guard datosCompletos, !cargando else { return }
        cargando = true
        error = nil
        Task {
            defer { cargando = false }
            do {
                try await appContainer.registrarAdministrador(email: email, password: password, nombreNegocio: nombre, direccion: direccion, telefono: telefono)
                dismiss()
            } catch { self.error = FirebaseMensaje.explicar(error, accion: "Crear negocio") }
        }
    }
}
