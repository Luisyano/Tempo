import XCTest
@testable import Tempo

final class CSVBuilderTests: XCTestCase {
    func testEstimacionPagoFeriado() {
        var f = Feriado(id: "feriado-prueba", negocioId: "demo", fecha: "2026-12-25", nombre: "Prueba", pagoDoble: true, colorHex: nil)
        XCTAssertEqual(f.estimarPago(horas: 6, tarifaHora: 10), Decimal(120))
        f.pagoDoble = false
        XCTAssertEqual(f.estimarPago(horas: 6, tarifaHora: 10), Decimal(60))
        XCTAssertNil(f.estimarPago(horas: 25, tarifaHora: 10))
        XCTAssertNil(f.estimarPago(horas: 6, tarifaHora: 0))
    }
    func testBOMEscapeYEncabezado() throws {
        let turno = PreviewData.turnoManana
        let bytes = CSVBuilder.construirReporteAsistencia(turnos: [turno], asistenciasPorTurnoId: [:], nombresEmpleados: [turno.empleadoId: "Pérez, \"Juan\""])
        XCTAssertEqual(Array(bytes.prefix(3)), [0xEF, 0xBB, 0xBF])
        let texto = try XCTUnwrap(String(data: bytes.dropFirst(3), encoding: .utf8))
        XCTAssertTrue(texto.contains("TurnoID,Empleado"))
        XCTAssertTrue(texto.contains("\"Pérez, \"\"Juan\"\"\""))
    }
}
