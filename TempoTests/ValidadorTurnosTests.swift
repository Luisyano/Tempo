import XCTest
@testable import Tempo

final class ValidadorTurnosTests: XCTestCase {
    private let inicio = Date(timeIntervalSince1970: 1800000000)
    private let zona = TimeZone(identifier: "America/Lima")!
    private func validar(otros: [Turno] = [], activo: Bool = true, ahora: Date? = nil, ausencias: [Ausencia] = []) -> ResultadoValidacion {
        ValidadorTurnos.validar(empleadoActivo: activo, inicio: inicio, duracionHoras: 6, turnosCercanos: otros, ausencias: ausencias, disponibilidad: [], descansoMinimoHoras: 11, zonaHoraria: zona, ahora: ahora ?? inicio.addingTimeInterval(-3600))
    }
    func testSinBloqueos() { XCTAssertTrue(validar().esValido) }
    func testInactivoYPasado() {
        XCTAssertFalse(validar(activo: false).esValido)
        XCTAssertFalse(validar(ahora: inicio.addingTimeInterval(1)).esValido)
    }
    func testSolapamientoYDescansoMinimo() {
        var t = PreviewData.turnoManana
        t.fechaInicio = inicio.addingTimeInterval(3600)
        XCTAssertFalse(validar(otros: [t]).esValido)
        t.fechaInicio = inicio.addingTimeInterval(7 * 3600)
        XCTAssertFalse(validar(otros: [t]).esValido)
    }
    func testAusencia() {
        let dia = Dates.claveDia(inicio, en: zona)
        let ausencia = Ausencia(tipo: "vacaciones", fechaInicio: dia, fechaFin: dia, motivo: nil, creadoPor: "admin")
        XCTAssertFalse(validar(ausencias: [ausencia]).esValido)
    }
}
