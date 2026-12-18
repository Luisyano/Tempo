import Foundation

enum AppRoute: Hashable {
    // Rutas generales
    case login
    case onboarding
    
    // Rutas del Empleado
    case inicioEmpleado
    case misTurnos
    case solicitudes
    case perfil
    case disponibilidad
    case historialAsistencia
    case marcarAsistencia
    
    // Rutas del Administrador
    case panelAdmin
    case empleados
    case turnosAdmin
    case solicitudesAdmin
    case reportes
    case configuracion
}