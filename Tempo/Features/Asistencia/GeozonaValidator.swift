
import Foundation
import CoreLocation

struct ResultadoGeozona: Equatable {
    let distanciaMetros: Double
    let dentroGeozona: Bool
}

enum GeozonaValidator {
    static func evaluar(
        latitud: Double,
        longitud: Double,
        geozona: Geozona?
    ) throws -> ResultadoGeozona {
        guard let geozona else {
            throw TempoError.datosInvalidos("El negocio no tiene una geozona configurada.")
        }

        let origen = CLLocation(latitude: geozona.latitud, longitude: geozona.longitud)
        let punto = CLLocation(latitude: latitud, longitude: longitud)
        let distancia = origen.distance(from: punto)
        let dentro = distancia <= geozona.radioMetros

        return ResultadoGeozona(distanciaMetros: distancia, dentroGeozona: dentro)
    }
}
