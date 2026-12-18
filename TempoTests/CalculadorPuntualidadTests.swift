import XCTest
@testable import Tempo

final class CalculadorPuntualidadTests: XCTestCase {
    let inicio = Date(timeIntervalSince1970: 1800000000)
    func testDentroYLimite() {
        XCTAssertTrue(CalculadorPuntualidad.evaluarEntrada(horaMarcacion: inicio, inicioTurno: inicio, toleranciaMinutos: 5).puntual)
        XCTAssertTrue(CalculadorPuntualidad.evaluarEntrada(horaMarcacion: inicio.addingTimeInterval(300), inicioTurno: inicio, toleranciaMinutos: 5).puntual)
    }
    func testTardanzaRedondea() {
        let r = CalculadorPuntualidad.evaluarEntrada(horaMarcacion: inicio.addingTimeInterval(301), inicioTurno: inicio, toleranciaMinutos: 5)
        XCTAssertFalse(r.puntual)
        XCTAssertEqual(r.minutosTardanza, 6)
    }
    func testEntradaPendiente() {
        var t = PreviewData.turnoManana
        t.fechaInicio = inicio
        XCTAssertEqual(CalculadorPuntualidad.estadoDerivado(turno: t, asistencia: nil, toleranciaMinutos: 5, ahora: inicio.addingTimeInterval(301)), .entradaPendiente)
    }
}
