import XCTest
@testable import Tempo

final class AccesoYErroresTests: XCTestCase {
    func testIndiceNoMuestraURL() {
        let error = NSError(domain: "FIRFirestoreErrorDomain", code: 9, userInfo: [NSLocalizedDescriptionKey: "The query requires an index. https://console.firebase.google.com/project/demo/firestore/indexes"])
        let texto = FirebaseMensaje.explicar(error)
        XCTAssertTrue(texto.contains("índice"))
        XCTAssertFalse(texto.contains("https://"))
    }

    func testCuentaDuplicadaExplicaPerfil() {
        let error = NSError(domain: "FIRAuthErrorDomain", code: 17007)
        XCTAssertTrue(FirebaseMensaje.explicar(error).contains("correo ya tiene"))
    }

    @MainActor
    func testRutasDeAcceso() {
        let session = SessionStore()
        XCTAssertEqual(RootRouter.resolverRuta(session: session), .cargando)
        session.limpiar()
        XCTAssertEqual(RootRouter.resolverRuta(session: session), .noAutenticado)
        session.actualizar(desde: UsuarioCuenta(id: "empleado-demo", negocioId: "demo", email: "ejemplo@example.invalid", rol: .empleado, estado: .inactivo, debeCambiarPassword: true, creadoPor: nil, createdAt: nil))
        XCTAssertEqual(RootRouter.resolverRuta(session: session), .cuentaBloqueada)
        session.estado = .activo
        XCTAssertEqual(RootRouter.resolverRuta(session: session), .cambioPasswordObligatorio)
        session.debeCambiarPassword = false
        XCTAssertEqual(RootRouter.resolverRuta(session: session), .principalEmpleado(negocioId: "demo", empleadoId: "empleado-demo"))
        session.rol = .administrador
        XCTAssertEqual(RootRouter.resolverRuta(session: session), .principalAdmin(negocioId: "demo"))
    }
}
