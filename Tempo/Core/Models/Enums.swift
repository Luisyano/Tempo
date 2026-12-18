import Foundation

enum RolUsuario: String, Codable, CaseIterable, Hashable {
    case administrador
    case empleado
}

enum EstadoCuenta: String, Codable, CaseIterable, Hashable {
    case activo
    case inactivo
}

enum EstadoTurno: String, Codable, CaseIterable, Hashable {
    case borrador
    case publicado
    case editado
    case cancelado
    case requiereReasignacion = "requiere_reasignacion"
}

enum TipoSolicitud: String, Codable, CaseIterable, Hashable {
    case cobertura
    case intercambio
}

enum EstadoSolicitud: String, Codable, CaseIterable, Hashable {
    case pendienteCompanero = "pendiente_companero"
    case rechazadaCompanero = "rechazada_companero"
    case pendienteAdministrador = "pendiente_administrador"
    case aprobada
    case rechazadaAdministrador = "rechazada_administrador"
    case cancelada
    case vencida

    var esPendiente: Bool {
        self == .pendienteCompanero || self == .pendienteAdministrador
    }
}

enum EstadoAsistencia: String, Codable, CaseIterable, Hashable {
    case sinMarcar = "sin_marcar"
    case enCurso = "en_curso"
    case enDescanso = "en_descanso"
    case completa
}

enum TipoMarcacion: String, Codable, CaseIterable, Hashable {
    case entrada
    case inicioDescanso
    case finDescanso
    case salida
}

enum MetodoMarcacion: String, Codable, CaseIterable, Hashable {
    case ubicacion
    case manual
}

enum DiaSemana: String, Codable, CaseIterable, Hashable {
    case lunes
    case martes
    case miercoles
    case jueves
    case viernes
    case sabado
    case domingo
}
