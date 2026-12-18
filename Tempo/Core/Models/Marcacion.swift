import Foundation

struct CorreccionMarcacion: Codable, Hashable {
    var horaOriginal: Date
    var horaNueva: Date
    var motivo: String
    var corregidoPor: String
}

struct Marcacion: Codable, Hashable {
    var fechaHoraDispositivo: Date
    var fechaRecepcionServidor: Date?
    var registradoOffline: Bool
    var metodo: MetodoMarcacion
    var latitud: Double?
    var longitud: Double?
    var distanciaMetros: Double?
    var dentroGeozona: Bool
    var biometriaConfirmada: Bool
    var motivoManual: String?
    var sospechosa: Bool
    var correccion: CorreccionMarcacion?

    var horaEfectiva: Date {
        correccion?.horaNueva ?? fechaHoraDispositivo
    }
}
