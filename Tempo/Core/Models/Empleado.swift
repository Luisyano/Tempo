import Foundation
import FirebaseFirestore

struct UsuarioCuenta: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var negocioId: String
    var email: String
    var rol: RolUsuario
    var estado: EstadoCuenta
    var debeCambiarPassword: Bool
    var creadoPor: String?
    var createdAt: Date?
}

struct Empleado: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var negocioId: String?
    var nombre: String
    var cargo: String
    var telefono: String
    var estado: EstadoCuenta
    var notasDisponibilidad: String?
    var fechaAlta: Date?
    var fechaInactivacion: Date?
    var updatedAt: Date?
    var disponibilidad: [DisponibilidadDia]
    var ausencias: [Ausencia]
}
