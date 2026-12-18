import Foundation
import Combine

@MainActor
final class ReportesViewModel: ObservableObject {
    @Published var archivoCSVURL: URL?
    @Published var estaGenerando: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String
    private let repository: ReporteRepository

    init(negocioId: String, repository: ReporteRepository? = nil) {
        self.negocioId = negocioId
        self.repository = repository ?? ReporteRepository(negocioId: negocioId)
    }

    func generarCSV(
        desde: Date,
        hasta: Date,
        empleadoId: String? = nil,
        nombresEmpleados: [String: String],
        timeZone: TimeZone = .current
    ) async {
        estaGenerando = true
        mensajeError = nil
        archivoCSVURL = nil
        defer { estaGenerando = false }

        do {
            let resultado = try await repository.obtenerTurnosYAsistencias(
                desde: desde,
                hasta: hasta,
                empleadoId: empleadoId
            )
            let csvData = CSVBuilder.construirReporteAsistencia(
                turnos: resultado.turnos,
                asistenciasPorTurnoId: resultado.asistenciasPorTurnoId,
                nombresEmpleados: nombresEmpleados,
                timeZone: timeZone
            )

            let nombreArchivo = "reporte_tempo_\(Int(Date().timeIntervalSince1970)).csv"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(nombreArchivo)
            try csvData.write(to: url, options: .atomic)
            self.archivoCSVURL = url
        } catch {
            mensajeError = "No se pudo generar el reporte CSV."
        }
    }
}
