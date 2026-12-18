import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appContainer: AppContainer
    @EnvironmentObject var session: SessionStore
    @EnvironmentObject var router: Router
    @State private var mostrarAdmin = false

    var body: some View {
        Group {
            switch RootRouter.resolverRuta(session: session) {
            case .cargando:
                TempoSplashView()
            case .noAutenticado:
                LoginView(
                    onIniciarSesion: { email, password in
                        try await appContainer.iniciarSesion(email: email, password: password)
                    },
                    onAccesoAdmin: { mostrarAdmin = true }
                )
                .sheet(isPresented: $mostrarAdmin) {
                    LoginAdminView(onIniciarSesion: { email, password in
                        try await appContainer.iniciarSesion(email: email, password: password)
                        mostrarAdmin = false
                    })
                }
            case .cuentaBloqueada:
                CuentaBloqueadaView()
            case .cambioPasswordObligatorio:
                CambiarPasswordView()
            case .principalAdmin(let negocioId):
                AdminTabView(negocioId: negocioId, adminId: session.uid ?? "")
                    .id(negocioId)
            case .principalEmpleado(let negocioId, let empleadoId):
                EmpleadoTabView(negocioId: negocioId, empleadoId: empleadoId)
                    .id(empleadoId)
            }
        }
        .animation(.easeInOut, value: session.estaCargandoSesion)
        .alert("Tempo", isPresented: Binding(
            get: { appContainer.mensajeError != nil },
            set: { if !$0 { appContainer.mensajeError = nil } }
        )) { Button("Aceptar", role: .cancel) {} } message: {
            Text(appContainer.mensajeError ?? "")
        }
    }
}
