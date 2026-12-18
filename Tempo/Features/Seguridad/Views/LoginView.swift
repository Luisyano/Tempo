
import SwiftUI
import FirebaseAuth

struct LoginView: View {
    @State private var correo: String = ""
    @State private var contrasena: String = ""
    @State private var mostrarContrasena: Bool = false
    @State private var estaCargando: Bool = false
    @State private var mensajeError: String? = nil

    var onIniciarSesion: (String, String) async throws -> Void = { _, _ in }
    var onAccesoAdmin: () -> Void = {}

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Spacer(minLength: 24)

                // Logo tile
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(TempoColors.tarjeta)
                        .frame(width: 86, height: 86)
                        .shadow(color: TempoColors.azulTempo.opacity(0.18), radius: 16, x: 0, y: 10)

                    Image("TempoLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 58, height: 58)
                }
                .padding(.bottom, 20)

                // Título
                VStack(spacing: 5) {
                    Text("Bienvenido a Tempo")
                        .font(TempoTypography.tituloSeccion)
                        .foregroundStyle(TempoColors.textoPrincipal)

                    Text("Ingresa con tu correo institucional")
                        .font(TempoTypography.cuerpoSecundario)
                        .foregroundStyle(TempoColors.textoSecundario)
                }
                .padding(.bottom, 26)

                // Error si existe
                if let mensajeError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(TempoColors.rojoError)
                        Text(mensajeError)
                            .font(TempoTypography.nota)
                            .foregroundStyle(TempoColors.rojoError)
                        Spacer()
                    }
                    .padding(12)
                    .background(TempoColors.tintRojoSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.bottom, 14)
                }

                // Campo Correo electrónico
                VStack(alignment: .leading, spacing: 6) {
                    Text("CORREO ELECTRÓNICO")
                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                        .foregroundStyle(TempoColors.textoSecundario)
                        .padding(.leading, 4)

                    HStack(spacing: 10) {
                        Image(systemName: "envelope")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(TempoColors.textoApagado)

                        TextField("carlos@elbuensabor.pe", text: $correo)
                            .font(TempoTypography.cuerpo)
                            .foregroundStyle(TempoColors.textoPrincipal)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(TempoColors.bordeSuave, lineWidth: 1.5)
                    )
                }
                .padding(.bottom, 14)

                // Campo Contraseña temporal o actual
                VStack(alignment: .leading, spacing: 6) {
                    Text("CONTRASEÑA TEMPORAL O ACTUAL")
                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                        .foregroundStyle(TempoColors.textoSecundario)
                        .padding(.leading, 4)

                    HStack(spacing: 10) {
                        Image(systemName: "lock")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(TempoColors.textoApagado)

                        Group {
                            if mostrarContrasena {
                                TextField("••••••••••••", text: $contrasena)
                            } else {
                                SecureField("••••••••••••", text: $contrasena)
                            }
                        }
                        .font(TempoTypography.cuerpo)
                        .foregroundStyle(TempoColors.textoPrincipal)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        Button {
                            mostrarContrasena.toggle()
                        } label: {
                            Image(systemName: mostrarContrasena ? "eye.slash" : "eye")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(TempoColors.textoApagado)
                                .frame(minWidth: TempoMetrics.touchTargetMinimo, minHeight: TempoMetrics.touchTargetMinimo)
                        }
                        .padding(.trailing, -10)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(TempoColors.bordeSuave, lineWidth: 1.5)
                    )
                }
                .padding(.bottom, 6)

                // ¿Olvidaste tu contraseña?
                HStack {
                    Spacer()
                    Button {
                        Task {
                            guard !correo.trimmed.isEmpty else { mensajeError = "Ingresa tu correo."; return }
                            do {
                                try await Auth.auth().sendPasswordReset(withEmail: correo.trimmed)
                                mensajeError = "Si el correo está registrado, recibirás instrucciones de recuperación."
                            } catch { mensajeError = FirebaseMensaje.explicar(error) }
                        }
                    } label: {
                        Text("¿Olvidaste tu contraseña?")
                            .font(TempoTypography.nota.weight(.semibold))
                            .foregroundStyle(TempoColors.azulTempo)
                            .frame(minHeight: TempoMetrics.touchTargetMinimo)
                    }
                }
                .padding(.bottom, 14)

                // Botón principal Iniciar sesión
                if estaCargando {
                    ProgressView()
                        .tint(TempoColors.azulTempo)
                        .padding(.bottom, 18)
                } else {
                    TempoButton(
                        titulo: "Iniciar sesión",
                        estilo: .primarioGradiente
                    ) {
                        let correoLimpio = correo.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !correoLimpio.isEmpty, !contrasena.isEmpty else {
                            mensajeError = "Ingresa tu correo y contraseña para continuar."
                            return
                        }
                        mensajeError = nil
                        estaCargando = true
                        Task {
                            defer { estaCargando = false }
                            do { try await onIniciarSesion(correoLimpio, contrasena) }
                            catch { mensajeError = FirebaseMensaje.explicar(error) }
                        }
                    }
                    .padding(.bottom, 18)
                }

                // Aviso de cuenta creada por administrador
                VStack(spacing: 3) {
                    Text("¿No tienes cuenta?")
                        .font(TempoTypography.nota.weight(.bold))
                        .foregroundStyle(TempoColors.azulTempo)
                    Text("Tu cuenta y contraseña temporal son asignadas directamente por tu administrador.")
                        .font(TempoTypography.nota)
                        .foregroundStyle(TempoColors.textoSecundario)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(TempoColors.tintAzulSuave)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                // Separador "o también"
                HStack(spacing: 12) {
                    Rectangle()
                        .fill(TempoColors.bordeSuave)
                        .frame(height: 1)
                    Text("O TAMBIÉN")
                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                        .foregroundStyle(TempoColors.textoApagado)
                    Rectangle()
                        .fill(TempoColors.bordeSuave)
                        .frame(height: 1)
                }
                .padding(.vertical, 18)

                // Botón Soy Administrador o Dueño
                Button {
                    onAccesoAdmin()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "briefcase.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(TempoColors.azulTempo)
                            .frame(width: 38, height: 38)
                            .background(TempoColors.tintAzulSuave)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Soy Administrador o Dueño")
                                .font(TempoTypography.cuerpoSecundario.weight(.bold))
                                .foregroundStyle(TempoColors.textoPrincipal)
                            Text("Acceder al Panel de Gestión")
                                .font(TempoTypography.nota)
                                .foregroundStyle(TempoColors.textoSecundario)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(TempoColors.textoApagado)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 64)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(TempoColors.bordeSuave, lineWidth: 1.5)
                    )
                    .shadow(color: TempoColors.azulTempo.opacity(0.08), radius: 10, x: 0, y: 4)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 24)
            }
            .padding(.horizontal, TempoMetrics.espacioLG)
        }
        .background(TempoColors.fondo.ignoresSafeArea())
    }
}

#Preview("03 Login Empleado") {
    LoginView()
}
