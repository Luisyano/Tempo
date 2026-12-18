import SwiftUI
import FirebaseAuth

struct CambiarPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appContainer: AppContainer
    @EnvironmentObject private var session: SessionStore
    @State private var guardando = false
    @State private var error: String?
    @State private var actual = ""
    @State private var nueva = ""
    @State private var confirmar = ""
    @State private var mostrarActual = false
    @State private var mostrarNueva = false
    @State private var mostrarConfirmar = false
    @State private var exito = false
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // 1. Banner Superior
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "shield.fill").foregroundStyle(TempoColors.azulTempo)
                        Text("Por seguridad, debes actualizar tu contraseña temporal antes de continuar.")
                            .font(TempoTypography.etiquetaPequena)
                            .foregroundStyle(TempoColors.azulTempo)
                    }
                    .padding(16)
                    .background(TempoColors.tintAzulSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 20)

                    // 2. Formulario
                    VStack(spacing: 16) {
                        campoPassword(titulo: "Contraseña actual o temporal", texto: $actual, mostrar: $mostrarActual)
                        campoPassword(titulo: "Nueva contraseña", texto: $nueva, mostrar: $mostrarNueva)
                        campoPassword(titulo: "Confirmar nueva contraseña", texto: $confirmar, mostrar: $mostrarConfirmar)
                    }
                    .padding(16)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 20)

                    // 3. Requisitos
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Requisitos de seguridad").font(TempoTypography.etiquetaPequena.weight(.bold)).foregroundStyle(TempoColors.textoSecundario)
                        
                        requisito(cumplido: nueva.count >= 6, texto: "Mínimo 6 caracteres")
                        requisito(cumplido: nueva.count > 0 && nueva == confirmar, texto: "Las contraseñas coinciden")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 20)

                    if let error { Text(error).foregroundStyle(.red) }
                    // 4. Botón
                    TempoButton(titulo: exito ? "¡Contraseña actualizada!" : "Actualizar contraseña", estilo: .primarioGradiente, iconoSistema: exito ? "checkmark" : "lock.rotation") {
                        if nueva.count >= 6 && nueva == confirmar {
                            guard !guardando else { return }
                            guard let user = Auth.auth().currentUser, let email = user.email else { error = "Inicia sesión nuevamente."; return }
                            guard !actual.isEmpty else { error = "Ingresa tu contraseña actual."; return }
                            guardando = true
                            Task {
                                defer { guardando = false }
                                do {
                                    _ = try await user.reauthenticate(with: EmailAuthProvider.credential(withEmail: email, password: actual))
                                    try await AuthRepository().cambiarPassword(nuevaPassword: nueva)
                                    session.debeCambiarPassword = false
                                    exito = true
                                    dismiss()
                                } catch { self.error = FirebaseMensaje.explicar(error) }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 30)
                }
                .padding(.vertical, 16)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationTitle("Cambiar contraseña")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { if session.debeCambiarPassword { appContainer.cerrarSesion() } else { dismiss() } }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Volver")
                        }.font(TempoTypography.cuerpoSecundario.weight(.medium))
                    }
                }
            }
        }
    }
    
    private func campoPassword(titulo: String, texto: Binding<String>, mostrar: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo).font(TempoTypography.etiquetaPequena.weight(.bold)).foregroundStyle(TempoColors.textoSecundario)
            
            HStack {
                Image(systemName: "lock").foregroundStyle(TempoColors.textoApagado)
                if mostrar.wrappedValue {
                    TextField("••••••••", text: texto)
                } else {
                    SecureField("••••••••", text: texto)
                }
                Button(action: { mostrar.wrappedValue.toggle() }) {
                    Image(systemName: mostrar.wrappedValue ? "eye.slash" : "eye").foregroundStyle(TempoColors.textoApagado)
                }
            }
            .padding(14)
            .background(TempoColors.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(TempoColors.bordeSuave, lineWidth: 1.5))
        }
    }
    
    private func requisito(cumplido: Bool, texto: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: cumplido ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(cumplido ? TempoColors.verdePuntual : TempoColors.textoApagado)
            Text(texto).font(TempoTypography.etiquetaPequena)
                .foregroundStyle(cumplido ? TempoColors.verdePuntual : TempoColors.textoApagado)
        }
    }
}