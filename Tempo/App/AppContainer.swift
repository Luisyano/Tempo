import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class AppContainer: ObservableObject {
    let sessionStore = SessionStore()
    @Published var mensajeError: String?
    private var authListener: AuthStateDidChangeListenerHandle?
    private var perfilListener: ListenerRegistration?
    private var eventos: EventListenerService?
    private var claveEventos: String?
    private var syncTask: Task<Void, Never>?
    private var operacionAutenticacionEnCurso = false

    func iniciarSesionListener() {
        guard authListener == nil else { return }
        FirebaseSetup.configurarSiHaceFalta()
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            let uid = user?.uid
            Task { @MainActor in
                guard let self,
                      !self.operacionAutenticacionEnCurso,
                      Auth.auth().currentUser?.uid == uid else { return }
                self.observarPerfil(uid: uid, mostrarCarga: self.sessionStore.uid != uid)
            }
        }
    }

    private func observarPerfil(uid: String?, mostrarCarga: Bool = true) {
        perfilListener?.remove()
        perfilListener = nil
        syncTask?.cancel()
        syncTask = nil
        eventos?.detenerEscucha()
        eventos = nil
        claveEventos = nil
        guard let uid else {
            sessionStore.limpiar()
            return
        }
        if mostrarCarga { sessionStore.estaCargandoSesion = true }
        perfilListener = FirestorePaths.usuario(uid: uid)
            .addSnapshotListener(includeMetadataChanges: true) { [weak self] doc, error in
            Task { @MainActor in
                guard let self,
                      !self.operacionAutenticacionEnCurso,
                      Auth.auth().currentUser?.uid == uid else { return }
                do {
                    if let error { throw error }

                    // No abrir el panel con documentos todavía pendientes de confirmar.
                    if let doc, doc.metadata.hasPendingWrites { return }
                    if let doc, !doc.exists, doc.metadata.isFromCache { return }

                    guard let doc, doc.exists else {
                        self.syncTask?.cancel()
                        self.eventos?.detenerEscucha()
                        self.claveEventos = nil
                        self.mensajeError = "No existe un perfil de Tempo para esta cuenta."
                        self.sessionStore.limpiar()
                        return
                    }
                    let perfil = try doc.data(as: UsuarioCuenta.self)
                    self.sessionStore.actualizar(desde: perfil)
                    let clave = "\(uid)_\(perfil.negocioId)_\(perfil.rol.rawValue)"
                    if perfil.estado == .activo && !perfil.debeCambiarPassword {
                        if self.claveEventos != clave {
                            self.eventos?.detenerEscucha()
                            let evento = EventListenerService(negocioId: perfil.negocioId)
                            evento.iniciarEscuchaSolicitudes(paraUsuarioId: uid, esAdmin: perfil.rol == .administrador)
                            self.eventos = evento
                            self.claveEventos = clave
                            self.syncTask?.cancel()
                            if perfil.rol == .empleado {
                                self.syncTask = Task { @MainActor in
                                    let servicio = MarcarService(negocioId: perfil.negocioId)
                                    while !Task.isCancelled && Auth.auth().currentUser?.uid == uid {
                                        await servicio.sincronizarPendientes(empleadoId: uid)
                                        try? await Task.sleep(for: .seconds(10))
                                    }
                                }
                            }
                        }
                    } else {
                        self.syncTask?.cancel()
                        self.syncTask = nil
                        self.eventos?.detenerEscucha()
                        self.eventos = nil
                        self.claveEventos = nil
                    }
                    self.mensajeError = nil
                } catch {
                    self.syncTask?.cancel()
                    self.eventos?.detenerEscucha()
                    self.claveEventos = nil
                    self.mensajeError = "No se pudo cargar el perfil: \(FirebaseMensaje.explicar(error))"
                    self.sessionStore.limpiar()
                }
            }
        }
    }

    func iniciarSesion(email: String, password: String) async throws {
        guard !operacionAutenticacionEnCurso else {
            throw TempoError.datosInvalidos("Ya hay una operación de autenticación en curso.")
        }

        operacionAutenticacionEnCurso = true
        defer { operacionAutenticacionEnCurso = false }

        do {
            let perfil = try await AuthRepository().iniciarSesion(email: email, password: password)
            operacionAutenticacionEnCurso = false
            sessionStore.actualizar(desde: perfil)
            observarPerfil(uid: perfil.id, mostrarCarga: false)
        } catch {
            try? Auth.auth().signOut()
            observarPerfil(uid: nil)
            throw error
        }
    }

    func registrarAdministrador(
        email: String,
        password: String,
        nombreNegocio: String,
        direccion: String,
        telefono: String
    ) async throws {
        guard !operacionAutenticacionEnCurso else {
            throw TempoError.datosInvalidos("Ya hay una operación de autenticación en curso.")
        }

        operacionAutenticacionEnCurso = true
        defer { operacionAutenticacionEnCurso = false }

        do {
            let registro = try await RegistroAdminService().registrarAdministrador(
                email: email,
                password: password,
                nombreNegocio: nombreNegocio,
                direccion: direccion,
                telefono: telefono
            )

            // El servicio ya esperó la confirmación del batch de negocio y perfil.
            let documento = try await FirestorePaths.usuario(uid: registro.uid)
                .getDocument(source: .server)
            guard documento.exists else {
                throw TempoError.datosInvalidos("El perfil de administrador no está disponible. Revisa Firestore.")
            }

            let perfil = try documento.data(as: UsuarioCuenta.self)
            operacionAutenticacionEnCurso = false
            sessionStore.actualizar(desde: perfil)
            observarPerfil(uid: registro.uid, mostrarCarga: false)
        } catch {
            try? Auth.auth().signOut()
            observarPerfil(uid: nil)
            throw error
        }
    }

    func cerrarSesion() {
        do {
            try Auth.auth().signOut()
            sessionStore.limpiar()
            syncTask?.cancel()
            syncTask = nil
            eventos?.detenerEscucha()
            eventos = nil
            claveEventos = nil
            Task { await NotificationService().cancelarPorPrefijo("turno_"); await NotificationService().cancelarPorPrefijo("sol_") }
        } catch {
            mensajeError = FirebaseMensaje.explicar(error)
        }
    }
}
