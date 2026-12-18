import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class PanelAdminViewModel: ObservableObject {
    @Published private(set) var turnos: [Turno] = []
    @Published private(set) var asistencias: [Asistencia] = []
    @Published private(set) var estadosDerivadosPorTurno: [String: EstadoDerivadoAsistencia] = [:]
    @Published private(set) var solicitudesPendientes: [Solicitud] = []
    @Published private(set) var datosCargados = false
    @Published private(set) var turnosDesdeCache = true
    @Published private(set) var lotesDesdeCache: [Int: Bool] = [:]
    var confirmadosPorServidor: Bool {
        datosCargados && !turnosDesdeCache && lotesDesdeCache.count == cantidadLotes && !lotesDesdeCache.values.contains(true)
    }
    @Published private(set) var solicitudesCargadas = false
    @Published var mensajeError: String?
    @Published var errorSolicitudes: String?
    private let repository: AsistenciaRepository
    private let turnosRepository: TurnoRepository
    private let solicitudRepository: SolicitudRepository
    private var turnoListener: ListenerRegistration?
    private var solicitudListener: ListenerRegistration?
    private var listeners: [ListenerRegistration] = []
    private var porLote: [Int: [Asistencia]] = [:]
    private var erroresPorLote: [Int: String] = [:]
    private var cantidadLotes = 0
    private var generacion = UUID()
    private var generacionTurnos = UUID()
    private var tolerancia = 5

    init(negocioId: String) {
        repository = AsistenciaRepository(negocioId: negocioId)
        turnosRepository = TurnoRepository(negocioId: negocioId)
        solicitudRepository = SolicitudRepository(negocioId: negocioId)
    }

    deinit {
        turnoListener?.remove()
        solicitudListener?.remove()
        listeners.forEach { $0.remove() }
    }

    func observarDia(desde: Date, hasta: Date, toleranciaMinutos: Int) {
        turnoListener?.remove()
        cancelarAsistencias()
        generacionTurnos = UUID()
        let token = generacionTurnos
        tolerancia = toleranciaMinutos
        turnos = []
        datosCargados = false
        turnosDesdeCache = true
        mensajeError = nil
        turnoListener = turnosRepository.escucharTurnos(desde: desde, hasta: hasta, soloPublicados: true, onCache: { [weak self] cache in
            Task { @MainActor in
                guard let self, self.generacionTurnos == token else { return }
                self.turnosDesdeCache = cache
            }
        }) { [weak self] result in
            Task { @MainActor in
                guard let self, self.generacionTurnos == token else { return }
                switch result {
                case .success(let datos):
                    let idsAnteriores = Set(self.turnos.compactMap(\.id))
                    let nuevos = datos.sorted { $0.fechaInicio < $1.fechaInicio }
                    let ids = Set(nuevos.compactMap(\.id))
                    self.turnos = nuevos
                    if ids != idsAnteriores || (self.listeners.isEmpty && !ids.isEmpty) {
                        self.observarAsistencias(ids: Array(ids).sorted())
                    } else if ids.isEmpty {
                        self.mensajeError = nil
                        self.datosCargados = true
                        self.recalcular()
                    } else {
                        self.recalcular()
                    }
                case .failure(let error):
                    self.cancelarAsistencias()
                    self.turnos = []
                    self.datosCargados = false
                    self.mensajeError = FirebaseMensaje.explicar(error, accion: "Consultar turnos del panel")
                }
            }
        }
    }

    func observarSolicitudes(adminId: String) {
        solicitudListener?.remove()
        solicitudesCargadas = false
        errorSolicitudes = nil
        solicitudListener = solicitudRepository.escucharSolicitudes(usuarioId: adminId, esAdmin: true) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success(let items):
                    self.solicitudesPendientes = items.filter { $0.estado == .pendienteAdministrador && $0.fechaLimite > Date() }
                    self.solicitudesCargadas = true
                    self.errorSolicitudes = nil
                case .failure(let error):
                    self.solicitudesCargadas = false
                    self.errorSolicitudes = FirebaseMensaje.explicar(error)
                }
            }
        }
    }

    private func cancelarAsistencias() {
        listeners.forEach { $0.remove() }
        listeners.removeAll()
        generacion = UUID()
        porLote = [:]
        erroresPorLote = [:]
        cantidadLotes = 0
        lotesDesdeCache = [:]
        asistencias = []
        estadosDerivadosPorTurno = [:]
    }

    private func observarAsistencias(ids: [String]) {
        cancelarAsistencias()
        let token = generacion
        cantidadLotes = (ids.count + 29) / 30
        datosCargados = ids.isEmpty
        mensajeError = nil
        for inicio in stride(from: 0, to: ids.count, by: 30) {
            let lote = Array(ids[inicio..<min(inicio + 30, ids.count)])
            listeners.append(repository.escucharAsistencias(turnoIds: lote, onCache: { [weak self] cache in
                Task { @MainActor in
                    guard let self, self.generacion == token else { return }
                    self.lotesDesdeCache[inicio] = cache
                }
            }) { [weak self] result in
                Task { @MainActor in
                    guard let self, self.generacion == token else { return }
                    switch result {
                    case .success(let datos):
                        self.porLote[inicio] = datos
                        self.erroresPorLote.removeValue(forKey: inicio)
                    case .failure(let error):
                        self.porLote.removeValue(forKey: inicio)
                        self.erroresPorLote[inicio] = FirebaseMensaje.explicar(error, accion: "Consultar asistencia")
                    }
                    self.mensajeError = self.erroresPorLote.values.first
                    self.asistencias = self.porLote.values.flatMap { $0 }
                    self.datosCargados = self.porLote.count == self.cantidadLotes && self.erroresPorLote.isEmpty
                    self.recalcular()
                }
            })
        }
    }

    func recalcular() {
        guard datosCargados else { estadosDerivadosPorTurno = [:]; return }
        let mapa = Dictionary(asistencias.compactMap { a in a.id.map { ($0, a) } }, uniquingKeysWith: { _, ultimo in ultimo })
        estadosDerivadosPorTurno = Dictionary(turnos.compactMap { t in
            t.id.map { id in (id, CalculadorPuntualidad.estadoDerivado(turno: t, asistencia: mapa[id], toleranciaMinutos: tolerancia)) }
        }, uniquingKeysWith: { _, ultimo in ultimo })
    }
}
