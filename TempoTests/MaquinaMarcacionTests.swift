import XCTest
@testable import Tempo

final class MaquinaMarcacionTests: XCTestCase {
    private func marca() -> Marcacion {
        Marcacion(fechaHoraDispositivo: Date(), fechaRecepcionServidor: nil, registradoOffline: false, metodo: .manual, latitud: nil, longitud: nil, distanciaMetros: nil, dentroGeozona: false, biometriaConfirmada: false, motivoManual: "Prueba", sospechosa: false, correccion: nil)
    }
    func testSecuenciaCompleta() throws {
        var jornada = MarcacionesJornada()
        XCTAssertEqual(MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: true), [.entrada])
        XCTAssertThrowsError(try MaquinaMarcacion.validarMarcacion(tipo: .salida, actual: jornada, descansoHabilitado: true))
        jornada.entrada = marca()
        XCTAssertEqual(MaquinaMarcacion.estadoJornada(marcaciones: jornada), .enCurso)
        XCTAssertEqual(MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: true), [.inicioDescanso, .salida])
        jornada.inicioDescanso = marca()
        XCTAssertEqual(MaquinaMarcacion.estadoJornada(marcaciones: jornada), .enDescanso)
        XCTAssertEqual(MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: true), [.finDescanso])
        jornada.finDescanso = marca()
        XCTAssertEqual(MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: true), [.salida])
        jornada.salida = marca()
        XCTAssertEqual(MaquinaMarcacion.estadoJornada(marcaciones: jornada), .completa)
        XCTAssertEqual([jornada.entrada, jornada.inicioDescanso, jornada.finDescanso, jornada.salida].compactMap { $0?.biometriaConfirmada }, [false, false, false, false])
        XCTAssertTrue(MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: true).isEmpty)
    }
    func testDescansoDeshabilitado() {
        var jornada = MarcacionesJornada()
        jornada.entrada = marca()
        XCTAssertEqual(MaquinaMarcacion.siguienteMarcacionPermitida(actual: jornada, descansoHabilitado: false), [.salida])
        XCTAssertThrowsError(try MaquinaMarcacion.validarMarcacion(tipo: .entrada, actual: jornada, descansoHabilitado: false))
    }
}
