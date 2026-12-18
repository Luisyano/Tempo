import SwiftUI
import FirebaseAuth

struct LoginAdminView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var mostrarPassword = false
        @State private var estaCargando = false
    
    var onIniciarSesion: (String, String) async throws -> Void = { _, _ in }
    @State private var mostrarRegistro = false
    @State private var mensaje: String?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // Logo HQ
                    VStack(spacing: 8) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 34))
                                .foregroundStyle(.white)
                                .frame(width: 64, height: 64)
                                .background(TempoColors.degradadoPrincipal)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .shadow(color: TempoColors.azulTempo.opacity(0.3), radius: 10, y: 5)
                            
                            Image(systemName: "shield.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.white)
                                .frame(width: 20, height: 20)
                                .background(TempoColors.cianTempo)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                                .offset(x: 5, y: -5)
                        }
                        
                        HStack(spacing: 6) {
                            Text("Tempo")
                                .font(TempoTypography.tituloGrande)
                                .foregroundStyle(TempoColors.degradadoPrincipal)
                            Text("HQ")
                                .font(TempoTypography.etiquetaPequena.weight(.bold))
                                .foregroundStyle(TempoColors.azulTempo)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(TempoColors.tintAzulSuave)
                                .clipShape(Capsule())
                        }
                        
                        Text("Panel de Administración")
                            .font(TempoTypography.subtitulo)
                            .foregroundStyle(TempoColors.textoPrincipal)
                        
                        Text("Gestiona turnos, asistencia y equipo de tu negocio")
                            .font(TempoTypography.cuerpoSecundario)
                            .foregroundStyle(TempoColors.textoSecundario)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)

                    // Tarjeta de Login Admin
                    VStack(spacing: 16) {
                        // Badge de Seguridad
                        HStack {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundStyle(TempoColors.azulTempo)
                            Text("Autenticación Segura Firebase")
                                .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                .foregroundStyle(TempoColors.textoPrincipal)
                            Spacer()
                            Circle().fill(TempoColors.verdePuntual).frame(width: 8, height: 8)
                        }
                        .padding(12)
                        .background(TempoColors.fondo)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        
                        // Inputs
                        TempoTextField(titulo: "Correo corporativo", placeholder: "nombre@negocio.com", texto: $email, iconoSistema: "envelope")
                        
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("CONTRASEÑA")
                                    .font(TempoTypography.etiquetaPequena.weight(.bold))
                                    .foregroundStyle(TempoColors.textoSecundario)
                                Spacer()
                                Button("¿Olvidaste tu contraseña?") {
                                    Task {
                                        do {
                                            try await Auth.auth().sendPasswordReset(withEmail: email.trimmed)
                                            mensaje = "Si la cuenta existe, recibirás un correo."
                                        } catch { mensaje = FirebaseMensaje.explicar(error) }
                                    }
                                }
                                    .font(TempoTypography.etiquetaPequena)
                                    .foregroundStyle(TempoColors.azulTempo)
                            }
                            HStack {
                                Image(systemName: "lock")
                                    .foregroundStyle(TempoColors.textoApagado)
                                if mostrarPassword {
                                    TextField("Ingresa tu contraseña", text: $password)
                                } else {
                                    SecureField("Ingresa tu contraseña", text: $password)
                                }
                                Button(action: { mostrarPassword.toggle() }) {
                                    Image(systemName: mostrarPassword ? "eye.slash" : "eye")
                                        .foregroundStyle(TempoColors.textoApagado)
                                }
                            }
                            .padding(14)
                            .background(TempoColors.tarjeta)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(TempoColors.bordeSuave, lineWidth: 1))
                        }
                        
                        // Recordar sesión
                        HStack {
                            Label("Sesión guardada en el dispositivo", systemImage: "lock.shield")
                                .font(TempoTypography.etiquetaPequena)
                                .tint(TempoColors.azulTempo)
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "location")
                                Text("Tempo")
                            }
                            .font(TempoTypography.etiquetaPequena)
                            .foregroundStyle(TempoColors.textoSecundario)
                        }
                        
                        TempoButton(titulo: "Iniciar sesión como Administrador", estilo: .primarioGradiente, iconoSistema: "arrow.right") {
                            guard !estaCargando else { return }
                            estaCargando = true
                            Task {
                                defer { estaCargando = false }
                                do { try await onIniciarSesion(email.trimmed, password) }
                                catch { mensaje = FirebaseMensaje.explicar(error) }
                            }
                        }
                    }
                    .padding(20)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
                    .padding(.horizontal, 20)
                    
                    // Tarjeta de Crear Negocio
                    HStack {
                        Image(systemName: "storefront")
                            .font(.system(size: 24))
                            .foregroundStyle(TempoColors.azulTempo)
                            .frame(width: 44, height: 44)
                            .background(TempoColors.tintAzulSuave)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        
                        VStack(alignment: .leading) {
                            Text("¿Primera vez en Tempo?")
                                .font(TempoTypography.cuerpoSecundario.weight(.bold))
                            Text("Registra tu sucursal en 2 minutos")
                                .font(TempoTypography.etiquetaPequena)
                                .foregroundStyle(TempoColors.textoSecundario)
                        }
                        Spacer()
                        Button("Crear negocio") {
                            mostrarRegistro = true
                        }
                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                        .foregroundStyle(TempoColors.azulTempo)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(TempoColors.tintAzulSuave)
                        .clipShape(Capsule())
                    }
                    .padding(16)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 20)
                    
                    // Volver al Login de Empleados
                    Button(action: { dismiss() }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.left")
                            Text("Volver al acceso de empleados")
                        }
                        .font(TempoTypography.cuerpoSecundario.weight(.medium))
                        .foregroundStyle(TempoColors.textoSecundario)
                    }
                    .padding(.top, 10)
                    
                    Text("Tempo Workforce v2.4.0 · iOS Secure Enclave")
                        .font(TempoTypography.etiquetaPequena)
                        .foregroundStyle(TempoColors.textoApagado)
                        .padding(.bottom, 40)
                }
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $mostrarRegistro) { RegistroNegocioView() }
            .alert("Tempo", isPresented: Binding(get: { mensaje != nil }, set: { if !$0 { mensaje = nil } })) { Button("Aceptar", role: .cancel) {} } message: { Text(mensaje ?? "") }
        }
    }
}