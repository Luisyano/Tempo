import SwiftUI

struct EmpleadoTabView: View {
    let negocioId: String
    let empleadoId: String
    @State private var tabSeleccionado: Int = 0
    @State private var mostrarIntroduccion = false
    private var claveIntro: String { "tempo.intro.\(negocioId).\(empleadoId)" }
    @EnvironmentObject var router: Router
    @EnvironmentObject var appContainer: AppContainer
    
    var body: some View {
        TabView(selection: $tabSeleccionado) {
            
            // Pestaña 1: Inicio
            InicioEmpleadoView(negocioId: negocioId, empleadoId: empleadoId, onAbrirPerfil: { tabSeleccionado = 3 }, onIrMisTurnos: { tabSeleccionado = 1 }, onIrPedirCambio: { tabSeleccionado = 2 })
                .environmentObject(appContainer)
                .tabItem {
                    Label("Inicio", systemImage: "house.fill")
                }
                .tag(0)
            
            // Pestaña 2: Mis Turnos
            MisTurnosView(negocioId: negocioId, empleadoId: empleadoId)
                .environmentObject(appContainer)
                .tabItem {
                    Label("Turnos", systemImage: "calendar")
                }
                .tag(1)
            
            // Pestaña 3: Mis Solicitudes
            SolicitudesView(negocioId: negocioId, usuarioId: empleadoId, esAdmin: false)
                .environmentObject(appContainer)
                .tabItem {
                    Label("Solicitudes", systemImage: "arrow.left.arrow.right")
                }
                .tag(2)
            
            // Pestaña 4: Mi Perfil
            PerfilView(negocioId: negocioId, empleadoId: empleadoId)
                .environmentObject(appContainer)
                .tabItem {
                    Label("Perfil", systemImage: "person.crop.circle")
                }
                .tag(3)
        }
        .tint(TempoColors.azulTempo)
        .task { mostrarIntroduccion = !UserDefaults.standard.bool(forKey: claveIntro) }
        .fullScreenCover(isPresented: $mostrarIntroduccion) {
            EmpleadoOnboardingView { UserDefaults.standard.set(true, forKey: claveIntro); mostrarIntroduccion = false }
        }
    }
}