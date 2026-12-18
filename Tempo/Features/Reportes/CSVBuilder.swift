import Foundation

enum CSVBuilder {
    static func construirReporteAsistencia(
        turnos: [Turno],
        asistenciasPorTurnoId: [String: Asistencia],
        nombresEmpleados: [String: String],
        timeZone: TimeZone = .current
    ) -> Data {
        let encabezados = [
            "TurnoID",
            "Empleado",
            "Fecha",
            "TipoTurno",
            "EstadoTurno",
            "EstadoAsistencia",
            "Puntual",
            "MinutosTardanza"
        ]

        var lineas: [String] = [encabezados.map(escaparCSV).joined(separator: ",")]

        for turno in turnos.sorted(by: { $0.fechaInicio < $1.fechaInicio }) {
            let turnoId = turno.id ?? ""
            let asistencia = asistenciasPorTurnoId[turnoId]
            let nombreEmpleado = nombresEmpleados[turno.empleadoId] ?? turno.empleadoId
            let fechaStr = Dates.claveDia(turno.fechaInicio, en: timeZone)

            let puntualStr: String = {
                if let pCorregido = asistencia?.puntualCorregido { return pCorregido ? "Si" : "No" }
                if let p = asistencia?.puntual { return p ? "Si" : "No" }
                return ""
            }()

            let tardanzaMin: String = {
                if let tCorregido = asistencia?.minutosTardanzaCorregido { return "\(tCorregido)" }
                if let t = asistencia?.minutosTardanza { return "\(t)" }
                return "0"
            }()

            let fila = [
                turnoId,
                nombreEmpleado,
                fechaStr,
                turno.tipoNombre,
                turno.estado.rawValue,
                asistencia?.estado.rawValue ?? EstadoAsistencia.sinMarcar.rawValue,
                puntualStr,
                tardanzaMin
            ]
            lineas.append(fila.map(escaparCSV).joined(separator: ","))
        }

        let csvTexto = lineas.joined(separator: "\n")
        var data = Data([0xEF, 0xBB, 0xBF]) // BOM UTF-8
        if let utf8Data = csvTexto.data(using: .utf8) {
            data.append(utf8Data)
        }
        return data
    }

    private static func escaparCSV(_ valor: String) -> String {
        let limpio = valor.replacingOccurrences(of: "\"", with: "\"\"")
        if limpio.contains(",") || limpio.contains("\"") || limpio.contains("\n") || limpio.contains("\r") {
            return "\"\(limpio)\""
        }
        return limpio
    }
}
