import SwiftUI
import UIKit
import PhotosUI

struct EmpleadoFormView: View {
    @ObservedObject var viewModel: EmpleadosViewModel
    let adminId: String
    var onAltaConfirmada: (() -> Void)? = nil
    @State private var altaConfirmada = false
    @State private var copiado = false
    @State private var errorFormulario: String?
    @Environment(\.dismiss) private var dismiss
    
    // Datos
    @State private var nombre = ""
    @State private var cargo = ""
    @State private var telefono = ""
    @State private var edad = ""
    @State private var email = ""
    @State private var contrasenaTemporal = "Tmp-" + String(UUID().uuidString.prefix(12))
    @State private var turnosPreferidos: Set<String> = ["Mañana", "Tarde"]
    @State private var mostrarFoto = false
    @State private var imagenData: Data?
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    
                    // 1. Header de Foto
                    VStack(spacing: 8) {
                        Button { mostrarFoto = true } label: {
                            ZStack(alignment: .bottomTrailing) {
                                if let imagenData, let uiImage = UIImage(data: imagenData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 96, height: 96)
                                        .clipShape(Circle())
                                } else {
                                    Circle()
                                        .fill(TempoColors.tintAzulSuave)
                                        .frame(width: 96, height: 96)
                                        .overlay(
                                            Image(systemName: "camera.fill")
                                                .font(.system(size: 30))
                                                .foregroundStyle(TempoColors.azulTempo)
                                        )
                                }
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundStyle(TempoColors.azulTempo)
                                    .background(Circle().fill(.white))
                                    .offset(x: 4, y: 4)
                            }
                        }
                        Text("+ Subir foto de perfil").font(TempoTypography.cuerpoSecundario.weight(.semibold)).foregroundStyle(TempoColors.azulTempo)
                        Text("Optimizado a ~200KB").font(.system(size: 10)).foregroundStyle(TempoColors.textoApagado)
                    }
                    .padding(.top, 10)

                    // 2. Datos Generales
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Datos Generales").font(TempoTypography.cuerpoSecundario.weight(.bold))
                            Spacer()
                            TempoBadge(texto: "Requerido", tipo: .info)
                        }
                        
                        TempoTextField(titulo: "Nombre completo", placeholder: "Ej. Mariana Castro", texto: $nombre, iconoSistema: "person")
                        TempoTextField(titulo: "Cargo / Puesto", placeholder: "Ej. Mesero", texto: $cargo, iconoSistema: "briefcase")
                        TempoTextField(titulo: "Teléfono de contacto", placeholder: "+51 987 654 321", texto: $telefono, iconoSistema: "phone", keyboardType: .phonePad)
                        
                        // Edad (Privado)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Edad").font(TempoTypography.etiquetaPequena.weight(.bold)).foregroundStyle(TempoColors.textoSecundario)
                                Spacer()
                                TempoBadge(texto: "Solo admin", tipo: .neutral, iconoSistema: "lock")
                            }
                            TempoTextField(titulo: "", placeholder: "Ej. 24 años", texto: $edad, iconoSistema: "calendar", keyboardType: .numberPad)
                        }
                        
                        // Email (Privado)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Correo electrónico").font(TempoTypography.etiquetaPequena.weight(.bold)).foregroundStyle(TempoColors.textoSecundario)
                                Spacer()
                                TempoBadge(texto: "EmpleadoPrivado", tipo: .neutral, iconoSistema: "lock")
                            }
                            TempoTextField(titulo: "", placeholder: "correo@empresa.pe", texto: $email, iconoSistema: "envelope", keyboardType: .emailAddress)
                        }
                    }
                    .padding(16)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.03), radius: 5, y: 2)
                    .padding(.horizontal, 20)

                    // 3. Preferencia de Turnos
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Preferencia de Turnos").font(TempoTypography.cuerpoSecundario.weight(.bold))
                        Text("Selecciona las franjas horarias prioritarias.").font(TempoTypography.etiquetaPequena).foregroundStyle(TempoColors.textoSecundario)
                        
                        HStack(spacing: 8) {
                            chipTurno(titulo: "Mañana", color: TempoColors.turnoManana)
                            chipTurno(titulo: "Tarde", color: TempoColors.turnoTarde)
                            chipTurno(titulo: "Noche", color: TempoColors.turnoNoche)
                        }
                    }
                    .padding(16)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.03), radius: 5, y: 2)
                    .padding(.horizontal, 20)

                    // 4. Contraseña Temporal
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "key.fill").foregroundStyle(TempoColors.azulTempo)
                            Text("Contraseña temporal").font(TempoTypography.cuerpoSecundario.weight(.bold))
                            Spacer()
                            TempoBadge(texto: "Segura", tipo: .exito)
                        }
                        
                        HStack {
                            Text(contrasenaTemporal).font(TempoTypography.cuerpoSecundario.weight(.bold)).monospaced()
                            Spacer()
                            Button(copiado ? "Copiado" : "Copiar") { copiarPassword() }
                                .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                .foregroundStyle(TempoColors.azulTempo)
                        }
                        .padding(12)
                        .background(TempoColors.tarjeta)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        
                        Text("Se exigirá cambio de contraseña en su primer inicio de sesión.")
                            .font(TempoTypography.etiquetaPequena)
                            .foregroundStyle(TempoColors.textoSecundario)
                    }
                    .padding(16)
                    .background(TempoColors.tintAzulSuave.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 20)

                    // 5. Botón Crear
                    VStack(spacing: 8) {
                        TempoButton(titulo: "Crear Cuenta de Colaborador", estilo: .primarioGradiente, iconoSistema: "person.badge.plus") {
                            guardar()
                        }
                        .disabled(viewModel.estaCargando)
                        if let errorFormulario { Text(errorFormulario).foregroundStyle(.red) }
                        if let error = viewModel.mensajeError { Text(error).foregroundStyle(.red) }
                        Text("La cuenta se crea sin cerrar tu sesión activa.")
                            .font(TempoTypography.etiquetaPequena)
                            .foregroundStyle(TempoColors.textoApagado)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
                .padding(.vertical, 16)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationTitle("Nuevo Colaborador")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(viewModel.estaCargando || altaConfirmada)
            .alert("Cuenta creada", isPresented: $altaConfirmada) {
                Button("Copiar contraseña") {
                    copiarPassword()
                    onAltaConfirmada?()
                    dismiss()
                }
                Button("Finalizar") {
                    onAltaConfirmada?()
                    dismiss()
                }
            } message: {
                Text("Correo: \(email.trimmed)\nContraseña temporal: \(contrasenaTemporal)\nEntrégala en privado; se cambiará en el primer acceso.")
            }
            .sheet(isPresented: $mostrarFoto) { FotoPicker(imagenSeleccionada: $imagenData) }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cerrar") { dismiss() }.disabled(viewModel.estaCargando)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Guardar") { guardar() }.disabled(viewModel.estaCargando)
                        .fontWeight(.bold)
                }
            }
        }
    }
    
    private func guardar() {
        guard !viewModel.estaCargando else { return }
        guard !nombre.trimmed.isEmpty, !cargo.trimmed.isEmpty, !email.trimmed.isEmpty, contrasenaTemporal.count >= 6 else {
            errorFormulario = "Completa nombre, cargo, correo y contraseña temporal."
            return
        }
        if !edad.isEmpty && (Int(edad) == nil || Int(edad)! < 0) { errorFormulario = "Edad inválida."; return }
        errorFormulario = nil
        Task {
            let creada = await viewModel.altaEmpleado(email: email, passwordTemporal: contrasenaTemporal, nombre: nombre, cargo: cargo, telefono: telefono, edad: Int(edad), adminId: adminId, notasDisponibilidad: turnosPreferidos.isEmpty ? nil : "Preferencia: " + turnosPreferidos.sorted().joined(separator: ", "), fotoJPEG: imagenData)
            if creada { altaConfirmada = true }
        }
    }
    private func copiarPassword() {
        // Copia temporal solo local; evita sincronizar la credencial con otros dispositivos.
        UIPasteboard.general.setItems([["public.utf8-plain-text": contrasenaTemporal]], options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(300)])
        copiado = true
    }
    private func chipTurno(titulo: String, color: Color) -> some View {
        let seleccionado = turnosPreferidos.contains(titulo)
        return Button(action: {
            if seleccionado {
                turnosPreferidos.remove(titulo)
            } else {
                turnosPreferidos.insert(titulo)
            }
        }) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(titulo).font(TempoTypography.etiquetaPequena.weight(.semibold))
                if seleccionado {
                    Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                }
            }
            .foregroundStyle(seleccionado ? .white : TempoColors.textoSecundario)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(seleccionado ? TempoColors.azulTempo : TempoColors.fondo)
            .clipShape(Capsule())
        }
    }
}