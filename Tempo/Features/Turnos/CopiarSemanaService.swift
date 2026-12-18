import Foundation
import FirebaseFirestore

struct ResultadoCopiaSemana {
    let creados: Int
    let omitidos: [String]
}

final class CopiarSemanaService {
    private let negocioId: String
    private let auditoriaService: AuditoriaService

    init(negocioId: String, auditoriaService: AuditoriaService = AuditoriaService()) {
        self.negocioId = negocioId
        self.auditoriaService = auditoriaService
    }

    func copiarSemana(
        inicioSemanaOrigen: Date,
        inicioSemanaDestino: Date,
        empleadosPorId: [String: Empleado],
        negocio: Negocio,
        adminId: String,
        ahora: Date = Date()
    ) async throws -> ResultadoCopiaSemana {
        let finSemanaOrigen = inicioSemanaOrigen.addingTimeInterval(7 * 86400)
        let deltaTiempo = inicioSemanaDestino.timeIntervalSince(inicioSemanaOrigen)
        let timeZone = TimeZone(identifier: negocio.zonaHoraria) ?? .current

        let snapOrigen = try await FirestorePaths.turnos(negocioId: negocioId)
            .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: inicioSemanaOrigen))
            .whereField("fechaInicio", isLessThan: Timestamp(date: finSemanaOrigen))
            .getDocuments()

        let turnosOrigen = try snapOrigen.documents.map { try $0.data(as: Turno.self) }
            .filter { $0.estado != .cancelado }

        let finSemanaDestino = inicioSemanaDestino.addingTimeInterval(7 * 86400)
        let snapDestino = try await FirestorePaths.turnos(negocioId: negocioId)
            .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: inicioSemanaDestino.addingTimeInterval(-86400)))
            .whereField("fechaInicio", isLessThan: Timestamp(date: finSemanaDestino.addingTimeInterval(86400)))
            .getDocuments()

        var turnosAcumulados = try snapDestino.documents.map { try $0.data(as: Turno.self) }
        var omitidos: [String] = []
        var nuevosTurnos: [(DocumentReference, Turno)] = []

        let turnosCol = FirestorePaths.turnos(negocioId: negocioId)

        for original in turnosOrigen {
            guard let empleado = empleadosPorId[original.empleadoId], empleado.estado == .activo else {
                omitidos.append("Empleado inactivo o no encontrado para turno \(original.tipoNombre).")
                continue
            }

            let nuevoInicio = original.fechaInicio.addingTimeInterval(deltaTiempo)
            let cercanos = turnosAcumulados.filter { $0.empleadoId == original.empleadoId }

            let validacion = ValidadorTurnos.validar(
                empleadoActivo: true,
                inicio: nuevoInicio,
                duracionHoras: original.duracionHoras,
                turnosCercanos: cercanos,
                ausencias: empleado.ausencias,
                disponibilidad: empleado.disponibilidad,
                descansoMinimoHoras: negocio.configuracion.descansoMinimoHoras,
                zonaHoraria: timeZone,
                ahora: ahora
            )

            guard validacion.esValido else {
                omitidos.append("\(empleado.nombre) (\(Dates.claveDia(nuevoInicio, en: timeZone))): \(validacion.bloqueos.joined(separator: ", "))")
                continue
            }

            let ref = turnosCol.document()
            let clon = Turno(
                id: ref.documentID,
                negocioId: negocioId,
                empleadoId: original.empleadoId,
                tipoTurnoId: original.tipoTurnoId,
                tipoNombre: original.tipoNombre,
                fechaInicio: nuevoInicio,
                duracionHoras: original.duracionHoras,
                fechaFin: Dates.finTurno(inicio: nuevoInicio, duracionHoras: original.duracionHoras),
                estado: .borrador,
                version: 1,
                creadoPor: adminId,
                fechaPublicacion: nil,
                updatedAt: ahora
            )

            nuevosTurnos.append((ref, clon))
            turnosAcumulados.append(clon)
        }

        if !nuevosTurnos.isEmpty {
            let batch = FirestorePaths.db().batch()
            for (ref, turno) in nuevosTurnos {
                try batch.setData(from: turno, forDocument: ref)
            }
            auditoriaService.agregarABatch(
                batch,
                negocioId: negocioId,
                usuarioId: adminId,
                accion: "copiar_semana",
                entidad: "turno",
                entidadId: "semana_\(Dates.claveDia(inicioSemanaDestino, en: timeZone))",
                valorNuevo: ["creados": "\(nuevosTurnos.count)", "omitidos": "\(omitidos.count)"]
            )
            try await batch.commit()
        }

        return ResultadoCopiaSemana(creados: nuevosTurnos.count, omitidos: omitidos)
    }
}
