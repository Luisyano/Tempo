import Foundation
import FirebaseFirestore

struct MarcacionesJornada: Codable, Hashable {
    var entrada: Marcacion?
    var inicioDescanso: Marcacion?
    var finDescanso: Marcacion?
    var salida: Marcacion?
}

struct Asistencia: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var empleadoId: String
    var estado: EstadoAsistencia
    var puntual: Bool?
    var minutosTardanza: Int?
    var toleranciaAplicada: Int?
    var puntualCorregido: Bool?
    var minutosTardanzaCorregido: Int?
    var marcaciones: MarcacionesJornada
}
