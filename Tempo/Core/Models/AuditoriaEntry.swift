import Foundation
import FirebaseFirestore

struct AuditoriaEntry: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var accion: String
    var entidad: String
    var entidadId: String
    var usuarioId: String
    var fechaHora: Date?
    var valorNuevo: [String: String]?
}

struct DocumentoMedia: Codable, Identifiable {
    @DocumentID var id: String?
    var archivo: Data
    var formato: String
    var duracionSegundos: Int?
    var propietarioId: String
    var tamanioBytes: Int
    var fechaCreacion: Date?
}
