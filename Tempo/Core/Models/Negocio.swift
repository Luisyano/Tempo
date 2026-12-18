import Foundation
import FirebaseFirestore

struct ConfiguracionNegocio: Codable, Hashable {
    var descansoHabilitado: Bool
    var descansoMinimoHoras: Double
    var horasAnticipacionSolicitud: Int
    var nombreDescanso: String
    var toleranciaMinutos: Int
}

struct Geozona: Codable, Hashable {
    var latitud: Double
    var longitud: Double
    var nombre: String
    var radioMetros: Double
}

struct TipoTurno: Codable, Identifiable, Hashable {
    var id: String
    var nombre: String
    var horaInicio: String
    var duracionHoras: Double
    var colorHex: String
    var activo: Bool
}

struct Negocio: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var nombre: String
    var direccion: String
    var telefono: String
    var administradorId: String
    var zonaHoraria: String
    var configuracionCompleta: Bool
    var createdAt: Date?
    var updatedAt: Date?
    var configuracion: ConfiguracionNegocio
    var geozona: Geozona?
    var tiposTurno: [TipoTurno]
}
