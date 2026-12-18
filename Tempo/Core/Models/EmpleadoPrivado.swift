import Foundation
import FirebaseFirestore

struct EmpleadoPrivado: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var edad: Int?
    var correo: String
}
