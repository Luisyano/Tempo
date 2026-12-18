import SwiftUI

struct AdminTabView: View {
    let negocioId: String
    let adminId: String
    @State private var tabSeleccionado: Int = 0
    @State private var pasoOpcional: Int?
    @EnvironmentObject var router: Router
    @EnvironmentObject var appContainer: AppContainer
    
    var body: some View {
        TabView(selection: $tabSeleccionado) {
            
            // Pestaña 1: Panel de Asistencia (Dashboard)
            PanelAdminView(negocioId: negocioId, adminId: adminId, onAbrirSolicitudes: { tabSeleccionado = 2 }, onAbrirConfiguracion: { tabSeleccionado = 4 })
                .environmentObject(appContainer)
                .tabItem {
                    Label("Panel", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)
            
            // Pestaña 2: Calendario Semanal de Turnos
            AdminCalendarioView(negocioId: negocioId, adminId: adminId, esPrimerTurno: pasoOpcional == 5, onFinalizarInicial: { pasoOpcional = nil; tabSeleccionado = 0 })
                .environmentObject(appContainer)
                .tabItem {
                    Label("Turnos", systemImage: "calendar")
                }
                .tag(1)
            
            // Pestaña 3: Bandeja de Solicitudes
            SolicitudesView(negocioId: negocioId, usuarioId: adminId, esAdmin: true)
                .environmentObject(appContainer)
                .tabItem {
                    Label("Solicitudes", systemImage: "checkmark.circle.fill")
                }
                .tag(2)
            
            // Pestaña 4: Lista de Empleados
            EmpleadosListView(negocioId: negocioId, adminId: adminId, esAltaInicial: pasoOpcional == 4, onContinuarInicial: { pasoOpcional = 5; tabSeleccionado = 1 })
                .environmentObject(appContainer)
                .tabItem {
                    Label("Equipo", systemImage: "person.2.fill")
                }
                .tag(3)
            
            // Pestaña 5: Configuración / Reportes / Auditoría
            NegocioConfigView(negocioId: negocioId, adminId: adminId, onPrimeraConfiguracion: { pasoOpcional = 4; tabSeleccionado = 3 })
                .environmentObject(appContainer)
                .tabItem {
                    Label("Más", systemImage: "ellipsis.circle.fill")
                }
                .tag(4)
        }
        .tint(TempoColors.azulTempo)
        .task {
            if let negocio = try? await NegocioRepository().obtenerNegocio(negocioId: negocioId), !negocio.configuracionCompleta { tabSeleccionado = 4 }
        }
    }
}