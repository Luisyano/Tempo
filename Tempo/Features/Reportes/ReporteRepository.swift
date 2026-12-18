import Foundation
import FirebaseFirestore

final class ReporteRepository {
    private let negocioId: String

    init(negocioId: String) {
        self.negocioId = negocioId
    }

    func obtenerTurnosYAsistencias(
        desde: Date,
        hasta: Date,
        empleadoId: String? = nil
    ) async throws -> (turnos: [Turno], asistenciasPorTurnoId: [String: Asistencia]) {
        var query: Query = FirestorePaths.turnos(negocioId: negocioId)
            .whereField("fechaInicio", isGreaterThanOrEqualTo: Timestamp(date: desde))
            .whereField("fechaInicio", isLessThan: Timestamp(date: hasta))

        if let empleadoId, !empleadoId.isEmpty {
            query = query.whereField("empleadoId", isEqualTo: empleadoId)
        }

        let snapTurnos = try await query.getDocuments()
        let turnos = try snapTurnos.documents.map { try $0.data(as: Turno.self) }

        let turnoIds = Array(Set(turnos.compactMap(\.id).filter { !$0.isEmpty }))
        guard !turnoIds.isEmpty else {
            return (turnos, [:])
        }

        var mapa: [String: Asistencia] = [:]
        let tamanoLote = 30
        var indice = 0

        while indice < turnoIds.count {
            let fin = min(indice + tamanoLote, turnoIds.count)
            let lote = Array(turnoIds[indice..<fin])

            let snapAsistencias = try await FirestorePaths.asistencias(negocioId: negocioId)
                .whereField(FieldPath.documentID(), in: lote)
                .getDocuments()

            for doc in snapAsistencias.documents {
                let asis = try doc.data(as: Asistencia.self)
                mapa[doc.documentID] = asis
            }

            indice = fin
        }

        return (turnos, mapa)
    }
}
