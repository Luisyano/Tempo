import XCTest
@testable import Tempo

final class SolicitudEstadoTests: XCTestCase {
    func testDirectorioNoOcultaCompañerosValidosPorOtraFichaIncompleta() {
        let registros: [(id: String, datos: [String: Any])] = [
            ("yo", ["nombre": "Propio", "estado": "activo", "negocioId": "demo"]),
            ("otro", ["nombre": "Ana", "cargo": "Mesera", "estado": "activo", "negocioId": "demo"]),
            ("inactivo", ["nombre": "Luis", "estado": "inactivo"]),
            ("sin_estado", ["nombre": "Ficha incompleta"]),
            ("otro_negocio", ["nombre": "Externo", "estado": "activo", "negocioId": "otro"]),
            ("sin_nombre", ["estado": "activo"]),
            ("anterior", ["nombre": "Carlos", "estado": "activo", "disponibilidad": "campo antiguo"])
        ]
        let resultado = DirectorioSolicitudes(registros: registros, negocioId: "demo")
        XCTAssertEqual(resultado.fichasIncompatibles, 3)
        XCTAssertEqual(resultado.activos(excluyendo: "yo").map(\.id), ["otro", "anterior"])
        XCTAssertEqual(resultado.activos(excluyendo: "yo", busqueda: "mesera").map(\.id), ["otro"])
        XCTAssertTrue(resultado.activos(excluyendo: "yo", busqueda: "no existe").isEmpty)
    }

    func testFlujoSolicitud() throws {
        let ahora = Date()
        let limite = ahora.addingTimeInterval(60)
        let aceptada = try SolicitudEstado.siguienteEstado(actual: .pendienteCompanero, accion: .aceptarCompanero, rolActor: .empleado, esSolicitante: false, esCompanero: true, ahora: ahora, fechaLimite: limite)
        XCTAssertEqual(aceptada, .pendienteAdministrador)
        XCTAssertThrowsError(try SolicitudEstado.siguienteEstado(actual: aceptada, accion: .aprobarAdmin, rolActor: .empleado, esSolicitante: true, esCompanero: false, ahora: ahora, fechaLimite: limite))
        XCTAssertEqual(try SolicitudEstado.siguienteEstado(actual: aceptada, accion: .aprobarAdmin, rolActor: .administrador, esSolicitante: false, esCompanero: false, ahora: ahora, fechaLimite: limite), .aprobada)
    }
    func testVencimiento() throws {
        let ahora = Date()
        XCTAssertEqual(try SolicitudEstado.siguienteEstado(actual: .pendienteCompanero, accion: .marcarVencida, rolActor: .empleado, esSolicitante: true, esCompanero: false, ahora: ahora, fechaLimite: ahora.addingTimeInterval(-1)), .vencida)
    }
}
