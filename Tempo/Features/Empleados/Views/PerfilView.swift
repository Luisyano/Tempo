import SwiftUI
import UIKit
import FirebaseFirestore

struct PerfilView: View {
    let negocioId: String
    let empleadoId: String
    @EnvironmentObject private var appContainer: AppContainer
    @EnvironmentObject private var session: SessionStore
    @State private var empleado: Empleado?
    @State private var privado: EmpleadoPrivado?
    @State private var mostrarPassword = false
    @State private var mostrarDisponibilidad = false
    @State private var mensaje: String?
    @State private var historial = false
    @State private var ausencias = false
    @State private var excepciones = false
    @State private var notificaciones = false
    @State private var nombreNegocio = ""
    @State private var foto: Data?
    @State private var editarFoto = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(spacing: 6) {
                        Button { editarFoto = true } label: {
                            if let foto, let imagen = UIImage(data: foto) { Image(uiImage: imagen).resizable().scaledToFill().frame(width: 80, height: 80).clipShape(Circle()) }
                            else { TempoAvatar(nombre: empleado?.nombre ?? "Empleado", tamaño: 80) }
                        }.buttonStyle(.plain)
                        Text("Editar foto").font(.caption).foregroundStyle(TempoColors.azulTempo)
                        Text(empleado?.nombre ?? "Empleado").font(.title2.bold())
                        Text((empleado?.cargo ?? "") + (nombreNegocio.isEmpty ? "" : " · " + nombreNegocio)).font(.subheadline).foregroundStyle(TempoColors.textoSecundario)
                        if let empleado { TempoBadge(texto: empleado.estado == .activo ? "Activo" : "Inactivo", tipo: empleado.estado == .activo ? .exito : .neutral) }
                    }.frame(maxWidth: .infinity).padding(20).tempoPanel()
                    TempoInfoNote(texto: "Los datos privados de tu cuenta no son visibles para tus compañeros.", icono: "lock.shield")
                    Text("Datos personales").font(.headline)
                    VStack(spacing: 12) {
                        LabeledContent("Correo", value: privado?.correo ?? session.email ?? "—")
                        LabeledContent("Teléfono", value: empleado?.telefono ?? "—")
                        if let edad = privado?.edad { LabeledContent("Edad", value: "\(edad)") }
                    }.padding(16).tempoPanel()
                    Text("Gestión de turnos").font(.headline)
                    TempoActionTile(titulo: "Mi disponibilidad", subtitulo: "Editar horarios", icono: "calendar") { mostrarDisponibilidad = true }
                    TempoActionTile(titulo: "Historial de marcaciones", subtitulo: "Entradas y salidas", icono: "clock") { historial = true }
                    TempoActionTile(titulo: "Ausencias y vacaciones", subtitulo: "Consultar registros", icono: "airplane") { ausencias = true }
                    TempoActionTile(titulo: "Excepciones", subtitulo: "Manuales y correcciones", icono: "exclamationmark.shield") { excepciones = true }
                    Text("Dispositivo y seguridad").font(.headline)
                    TempoActionTile(titulo: "Notificaciones", subtitulo: "Avisos del sistema", icono: "bell") { notificaciones = true }
                    TempoInfoNote(texto: "La entrada, el descanso y la salida validan la ubicación GPS.", icono: "location.circle")
                    TempoActionTile(titulo: "Cambiar contraseña", subtitulo: "Seguridad", icono: "lock") { mostrarPassword = true }
                    Button("Cerrar sesión", role: .destructive) { appContainer.cerrarSesion() }.frame(maxWidth: .infinity).padding(14).background(TempoColors.tintRojoSuave, in: RoundedRectangle(cornerRadius: 12))
                    if let mensaje { Text(mensaje).font(.footnote) }
                }.padding(20)
            }.background(TempoColors.fondo)
            .navigationTitle("Perfil")
            .task {
                do {
                    let repo = EmpleadoRepository(negocioId: negocioId)
                    empleado = try await repo.obtenerEmpleado(empleadoId: empleadoId)
                    privado = try await repo.obtenerPerfilPrivado(empleadoId: empleadoId)
                    nombreNegocio = try await NegocioRepository().obtenerNegocio(negocioId: negocioId)?.nombre ?? ""
                    let snap = try await FirestorePaths.foto(negocioId: negocioId, empleadoId: empleadoId).getDocument()
                    foto = snap.data()?["archivo"] as? Data
                } catch { mensaje = FirebaseMensaje.explicar(error) }
            }
            .sheet(isPresented: $editarFoto) {
                FotoPicker(imagenSeleccionada: Binding(get: { foto }, set: { nueva in
                    guard let nueva else { return }
                    Task {
                        do {
                            try await FirestorePaths.foto(negocioId: negocioId, empleadoId: empleadoId).setData(["archivo": nueva, "formato": "jpeg", "propietarioId": empleadoId, "tamanioBytes": nueva.count, "fechaCreacion": FieldValue.serverTimestamp()])
                            foto = nueva
                        } catch { mensaje = FirebaseMensaje.explicar(error) }
                    }
                }))
            }
            .sheet(isPresented: $historial) { HistorialAsistenciaView(negocioId: negocioId, empleadoId: empleadoId) }
            .sheet(isPresented: $ausencias) { AusenciasView(negocioId: negocioId, empleadoId: empleadoId) }
            .sheet(isPresented: $excepciones) { ExcepcionesView(negocioId: negocioId, empleadoId: empleadoId) }
            .sheet(isPresented: $notificaciones) { NotificacionesView() }
            .sheet(isPresented: $mostrarPassword) { CambiarPasswordView() }
            .sheet(isPresented: $mostrarDisponibilidad) { DisponibilidadView(negocioId: negocioId, empleadoId: empleadoId) }
        }
    }
}
