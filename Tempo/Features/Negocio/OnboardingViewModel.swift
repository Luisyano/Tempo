import Foundation
import Combine

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var pasoActual: Int = 0
    @Published var configuracion: ConfiguracionNegocio = ConfiguracionNegocio(
        descansoHabilitado: true,
        descansoMinimoHoras: 11.0,
        horasAnticipacionSolicitud: 24,
        nombreDescanso: "Descanso",
        toleranciaMinutos: 5
    )
    @Published var geozona: Geozona?
    @Published var tiposTurno: [TipoTurno] = []
    @Published var zonaHoraria: String = "America/Lima"
    @Published var estaGuardando: Bool = false
    @Published var completado: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String
    private let repository: NegocioRepository

    init(negocioId: String, repository: NegocioRepository = NegocioRepository()) {
        self.negocioId = negocioId
        self.repository = repository
    }

    func cargarEstadoInicial() async {
        do {
            if let negocio = try await repository.obtenerNegocio(negocioId: negocioId) {
                self.configuracion = negocio.configuracion
                self.geozona = negocio.geozona
                self.tiposTurno = negocio.tiposTurno
                self.zonaHoraria = negocio.zonaHoraria
                self.completado = negocio.configuracionCompleta
            }
        } catch {
            mensajeError = "No se pudo cargar la configuración del negocio."
        }
    }

    func completarOnboarding(adminId: String) async {
        estaGuardando = true
        mensajeError = nil
        completado = false
        defer { estaGuardando = false }

        do {
            try await repository.actualizarConfiguracionYGeozona(
                negocioId: negocioId,
                configuracion: configuracion,
                geozona: geozona,
                tiposTurno: tiposTurno,
                zonaHoraria: zonaHoraria,
                configuracionCompleta: true,
                adminId: adminId
            )
            completado = true
        } catch {
            mensajeError = "No se pudo guardar la configuración inicial."
        }
    }
}
