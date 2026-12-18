import Foundation
import CoreLocation
import FirebaseAuth

struct PayloadMarcacionOffline: Codable {
    let turnoId: String
    let empleadoId: String
    let tipo: TipoMarcacion
    let marcacion: Marcacion
    let nuevoEstadoJornada: EstadoAsistencia
    let puntualidadEntrada: ResultadoPuntualidadPayload?
}

struct ResultadoPuntualidadPayload: Codable {
    let puntual: Bool
    let minutosTardanza: Int
    let toleranciaAplicada: Int
}

final class MarcarService {
    private let negocioId: String
    private let asistenciaRepository: AsistenciaRepository
    private let locationService: LocationService
    private let syncOutbox: SyncOutbox

    init(
        negocioId: String,
        asistenciaRepository: AsistenciaRepository? = nil,
        locationService: LocationService? = nil,
        syncOutbox: SyncOutbox = SyncOutbox()
    ) {
        self.negocioId = negocioId
        self.asistenciaRepository = asistenciaRepository ?? AsistenciaRepository(negocioId: negocioId)
        if let locationService {
            self.locationService = locationService
        } else {
            self.locationService = MainActor.assumeIsolated {
                LocationService()
            }
        }
        self.syncOutbox = syncOutbox
    }

    func marcar(
        turno: Turno,
        negocio: Negocio,
        empleadoId: String,
        tipo: TipoMarcacion,
        metodo: MetodoMarcacion,
        motivoManual: String? = nil,
        asistenciaActual: Asistencia?,
        estaConectado: Bool = NetworkMonitor.shared.estaConectado,
        ahora: Date = Date()
    ) async throws {
        guard let turnoId = turno.id, !turnoId.isEmpty else {
            throw TempoError.datosInvalidos("El turno no tiene ID.")
        }

        guard turno.empleadoId == empleadoId,
              turno.estado == .publicado || turno.estado == .editado else { throw TempoError.sinPermiso }
        if tipo == .entrada {
            guard ahora >= turno.fechaInicio.addingTimeInterval(-3600), ahora <= turno.fechaFinCalculada else {
                throw TempoError.datosInvalidos("La entrada solo está disponible desde una hora antes hasta el fin del turno.")
            }
        }
        let marcacionesPrevias = asistenciaActual?.marcaciones ?? MarcacionesJornada()
        try MaquinaMarcacion.validarMarcacion(
            tipo: tipo,
            actual: marcacionesPrevias,
            descansoHabilitado: negocio.configuracion.descansoHabilitado
        )

        var latitud: Double?
        var longitud: Double?
        var distanciaMetros: Double?
        var dentroGeozona = false

        if metodo == .ubicacion {
            let loc = try await locationService.obtenerUbicacionActual()
            latitud = loc.coordinate.latitude
            longitud = loc.coordinate.longitude

            let evalGeo = try GeozonaValidator.evaluar(
                latitud: loc.coordinate.latitude,
                longitud: loc.coordinate.longitude,
                geozona: negocio.geozona
            )
            distanciaMetros = evalGeo.distanciaMetros
            dentroGeozona = evalGeo.dentroGeozona

            if !dentroGeozona {
                if estaConectado {
                    Task { try? await asistenciaRepository.registrarIncidencia(empleadoId: empleadoId, turnoId: turnoId, metodo: .ubicacion, distanciaMetros: distanciaMetros, motivoRechazo: "Fuera de geozona", fecha: ahora) }
                }
                throw TempoError.fueraDeGeozona(distanciaMetros: distanciaMetros ?? 0)
            }
        } else {
            let motivoLimpio = (motivoManual ?? "").trimmed
            guard !motivoLimpio.isEmpty else {
                throw TempoError.datosInvalidos("La marcación manual requiere un motivo.")
            }
        }

        // Sin autenticación biométrica en ninguna marcación. El campo histórico
        // sigue presente para no romper documentos ni operaciones antiguas de la cola.
        let marcacion = Marcacion(
            fechaHoraDispositivo: ahora,
            fechaRecepcionServidor: nil,
            registradoOffline: !estaConectado,
            metodo: metodo,
            latitud: latitud,
            longitud: longitud,
            distanciaMetros: distanciaMetros,
            dentroGeozona: dentroGeozona,
            biometriaConfirmada: false,
            motivoManual: metodo == .manual ? motivoManual?.trimmed : nil,
            sospechosa: false,
            correccion: nil
        )

        var siguientesMarcaciones = marcacionesPrevias
        switch tipo {
        case .entrada: siguientesMarcaciones.entrada = marcacion
        case .inicioDescanso: siguientesMarcaciones.inicioDescanso = marcacion
        case .finDescanso: siguientesMarcaciones.finDescanso = marcacion
        case .salida: siguientesMarcaciones.salida = marcacion
        }

        let nuevoEstado = MaquinaMarcacion.estadoJornada(marcaciones: siguientesMarcaciones)
        let puntualidad: ResultadoPuntualidad? = (tipo == .entrada)
            ? CalculadorPuntualidad.evaluarEntrada(
                horaMarcacion: ahora,
                inicioTurno: turno.fechaInicio,
                toleranciaMinutos: negocio.configuracion.toleranciaMinutos
            )
            : nil

        if estaConectado {
            try await asistenciaRepository.guardarMarcacion(
                turnoId: turnoId,
                empleadoId: empleadoId,
                tipo: tipo,
                marcacion: marcacion,
                nuevoEstadoJornada: nuevoEstado,
                puntualidadEntrada: puntualidad
            )
        } else {
            let payload = PayloadMarcacionOffline(
                turnoId: turnoId,
                empleadoId: empleadoId,
                tipo: tipo,
                marcacion: marcacion,
                nuevoEstadoJornada: nuevoEstado,
                puntualidadEntrada: puntualidad.map {
                    ResultadoPuntualidadPayload(
                        puntual: $0.puntual,
                        minutosTardanza: $0.minutosTardanza,
                        toleranciaAplicada: $0.toleranciaAplicada
                    )
                }
            )
            let data = try JSONEncoder().encode(payload)
            try await syncOutbox.encolar(
                operacionId: "\(negocioId)_\(empleadoId)_\(turnoId)_\(tipo.rawValue)",
                tipo: .marcacionAsistencia,
                negocioId: negocioId,
                entidadId: turnoId,
                payloadJSON: data
            )
        }
    }

    func sincronizarPendientes(empleadoId: String) async {
        guard Auth.auth().currentUser?.uid == empleadoId, NetworkMonitor.shared.estaConectado else { return }
        let pendientes = (try? await syncOutbox.listarPendientes(negocioId: negocioId)) ?? []
        for op in pendientes where op.tipoOperacion == .marcacionAsistencia {
            do {
                let payload = try JSONDecoder().decode(PayloadMarcacionOffline.self, from: op.payloadJSON)
                guard payload.empleadoId == empleadoId, Auth.auth().currentUser?.uid == empleadoId else { continue }
                let punt = payload.puntualidadEntrada.map {
                    ResultadoPuntualidad(
                        puntual: $0.puntual,
                        minutosTardanza: $0.minutosTardanza,
                        toleranciaAplicada: $0.toleranciaAplicada
                    )
                }
                try await asistenciaRepository.guardarMarcacion(
                    turnoId: payload.turnoId,
                    empleadoId: payload.empleadoId,
                    tipo: payload.tipo,
                    marcacion: payload.marcacion,
                    nuevoEstadoJornada: payload.nuevoEstadoJornada,
                    puntualidadEntrada: punt
                )
                try await syncOutbox.marcarSincronizado(operacionId: op.operacionId)
            } catch {
                try? await syncOutbox.registrarFallo(operacionId: op.operacionId, mensajeError: error.localizedDescription)
            }
        }
    }
}
