import Foundation
import FirebaseFirestore

struct Incidencia: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var empleadoId: String
    var turnoId: String
    var fecha: Date
    var metodo: MetodoMarcacion
    var distanciaMetros: Double?
    var motivoRechazo: String
}
