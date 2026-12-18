import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class AsistenciaViewModel: ObservableObject {
    @Published var turnoActual: Turno?
    @Published var asistencia: Asistencia?
    @Published var accionesPermitidas: [TipoMarcacion] = []
    @Published var pendientesSyncCount: Int = 0
    @Published var estaMarcando: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String
    private let repository: AsistenciaRepository
    private let marcarService: MarcarService
    private let syncOutbox: SyncOutbox
    private var listener: ListenerRegistration?
    private var empleadoObservado: String?
    private var sincronizando = false

    init(negocioId: String, syncOutbox: SyncOutbox = SyncOutbox()) {
        self.negocioId = negocioId
        self.repository = AsistenciaRepository(negocioId: negocioId)
        self.marcarService = MarcarService(negocioId: negocioId, syncOutbox: syncOutbox)
        self.syncOutbox = syncOutbox
    }

    deinit {
        listener?.remove()
    }

    func obtenerTurnoActual(empleadoId: String) async -> Turno? {
        empleadoObservado = empleadoId
        do {
            let turno = try await repository.obtenerTurnoActual(empleadoId: empleadoId)
            self.turnoActual = turno
            return turno
        } catch {
            self.mensajeError = FirebaseMensaje.explicar(error)
            return nil
        }
    }

    func observarTurno(turnoId: String, descansoHabilitado: Bool) {
        listener?.remove()
        asistencia = nil
        accionesPermitidas = []
        listener = repository.escucharAsistencia(turnoId: turnoId) { [weak self] result in
            Task { @MainActor in
                switch result {
                case .success(let item):
                    guard let self else { return }
                    self.asistencia = item
                    self.mensajeError = nil
                    await self.aplicarPendientes(turnoId: turnoId, descansoHabilitado: descansoHabilitado)
                case .failure(let error):
                    self?.mensajeError = FirebaseMensaje.explicar(error)
                }
            }
        }
        Task { await refrescarPendientesSync() }
    }

    func refrescarPendientesSync() async {
        let pendientes = (try? await syncOutbox.listarPendientes(negocioId: negocioId)) ?? []
        pendientesSyncCount = pendientes.filter { op in
            guard let payload = try? JSONDecoder().decode(PayloadMarcacionOffline.self, from: op.payloadJSON) else { return false }
            return payload.empleadoId == empleadoObservado
        }.count
    }

    func aplicarPendientes(turnoId: String, descansoHabilitado: Bool) async {
        let ops = (try? await syncOutbox.listarPendientes(negocioId: negocioId)) ?? []
        var jornada = asistencia?.marcaciones ?? MarcacionesJornada()
        for op in ops {
            guard let payload = try? JSONDecoder().decode(PayloadMarcacionOffline.self, from: op.payloadJSON),
                  payload.empleadoId == empleadoObservado, payload.turnoId == turnoId else { continue }
            switch payload.tipo {
            case .entrada: if jornada.entrada == nil { jornada.entrada = payload.marcacion }
            case .inicioDescanso: if jornada.inicioDescanso == nil { jornada.inicioDescanso = payload.marcacion }
            case .finDescanso: if jornada.finDescanso == nil { jornada.finDescanso = payload.marcacion }
            case .salida: if jornada.salida == nil { jornada.salida = payload.marcacion }
            }
        }
        if let empleadoObservado {
            var item = asistencia ?? Asistencia(id: turnoId, empleadoId: empleadoObservado, estado: .sinMarcar, puntual: nil, minutosTardanza: nil, toleranciaAplicada: nil, puntualCorregido: nil, minutosTardanzaCorregido: nil, marcaciones: MarcacionesJornada())
            item.marcaciones = jornada
            item.estado = MaquinaMarcacion.estadoJornada(marcaciones: jornada)
            asistencia = item
        }
        accionesPermitidas = MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: descansoHabilitado)
        await refrescarPendientesSync()
    }

    func sincronizar(empleadoId: String) async {
        guard !sincronizando, NetworkMonitor.shared.estaConectado else { return }
        sincronizando = true
        defer { sincronizando = false }
        await marcarService.sincronizarPendientes(empleadoId: empleadoId)
        await refrescarPendientesSync()
    }

    func marcar(
        turno: Turno,
        negocio: Negocio,
        empleadoId: String,
        tipo: TipoMarcacion,
        metodo: MetodoMarcacion,
        motivoManual: String? = nil
    ) async {
        estaMarcando = true
        mensajeError = nil
        defer { estaMarcando = false }

        do {
            try await marcarService.marcar(
                turno: turno,
                negocio: negocio,
                empleadoId: empleadoId,
                tipo: tipo,
                metodo: metodo,
                motivoManual: motivoManual,
                asistenciaActual: asistencia
            )
            if let turnoId = turno.id {
                if NetworkMonitor.shared.estaConectado {
                    asistencia = try await repository.obtenerAsistencia(turnoId: turnoId)
                }
                await aplicarPendientes(turnoId: turnoId, descansoHabilitado: negocio.configuracion.descansoHabilitado)
            }
            await refrescarPendientesSync()
        } catch let error as TempoError {
            mensajeError = error.errorDescription
        } catch {
            mensajeError = FirebaseMensaje.explicar(error)
        }
    }
}
