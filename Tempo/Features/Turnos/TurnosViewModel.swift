import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class TurnosViewModel: ObservableObject {
    @Published var turnos: [Turno] = []
    @Published var feriados: [Feriado] = []
    @Published var avisos: [String] = []
    @Published var bloqueos: [String] = []
    @Published var estaCargando: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String
    private let turnoRepository: TurnoRepository
    private let feriadoRepository: FeriadoRepository
    private let publicacionService: PublicacionService
    private let copiarSemanaService: CopiarSemanaService
    private var listener: ListenerRegistration?

    init(negocioId: String) {
        self.negocioId = negocioId
        self.turnoRepository = TurnoRepository(negocioId: negocioId)
        self.feriadoRepository = FeriadoRepository(negocioId: negocioId)
        self.publicacionService = PublicacionService(negocioId: negocioId)
        self.copiarSemanaService = CopiarSemanaService(negocioId: negocioId)
    }

    func detenerEscucha() {
        listener?.remove()
        listener = nil
    }

    func observarRango(desde: Date, hasta: Date, soloPublicados: Bool) {
        listener?.remove()
        listener = turnoRepository.escucharTurnos(desde: desde, hasta: hasta, soloPublicados: soloPublicados) { [weak self] result in
            Task { @MainActor in
                switch result {
                case .success(let items):
                    self?.turnos = items
                case .failure(let error):
                    self?.mensajeError = FirebaseMensaje.explicar(error)
                }
            }
        }
    }

    func cargarFeriados() async {
        do {
            feriados = try await feriadoRepository.listarFeriados()
        } catch {
            mensajeError = "No se pudieron cargar los feriados."
        }
    }

    func publicarSemana(desde: Date, hasta: Date, adminId: String) async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }

        do {
            try await publicacionService.publicarBorradores(desde: desde, hasta: hasta, adminId: adminId)
        } catch let error as TempoError {
            mensajeError = error.errorDescription
        } catch {
            mensajeError = "No se pudieron publicar los turnos."
        }
    }
}
