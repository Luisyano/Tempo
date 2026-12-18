import Foundation
import Combine

@MainActor
final class EmpleadosViewModel: ObservableObject {
    @Published var empleados: [Empleado] = []
    @Published var estaCargando: Bool = false
    @Published var mensajeError: String?
    @Published var mensajeExito: String?

    private let negocioId: String
    private let repository: EmpleadoRepository
    private let inactivacionService: InactivacionService

    init(negocioId: String) {
        self.negocioId = negocioId
        self.repository = EmpleadoRepository(negocioId: negocioId)
        self.inactivacionService = InactivacionService()
    }

    func cargarEmpleados() async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }

        do {
            empleados = try await repository.listarEmpleados()
        } catch {
            mensajeError = FirebaseMensaje.explicar(error)
        }
    }

    func altaEmpleado(
        email: String,
        passwordTemporal: String,
        nombre: String,
        cargo: String,
        telefono: String,
        edad: Int?,
        adminId: String,
        notasDisponibilidad: String? = nil,
        fotoJPEG: Data? = nil
    ) async -> Bool {
        guard !estaCargando else { return false }
        estaCargando = true
        mensajeError = nil
        mensajeExito = nil
        defer { estaCargando = false }

        do {
            _ = try await repository.darDeAltaEmpleado(
                email: email,
                passwordTemporal: passwordTemporal,
                nombre: nombre,
                cargo: cargo,
                telefono: telefono,
                edad: edad,
                creadoPorAdminId: adminId,
                notasDisponibilidad: notasDisponibilidad,
                fotoJPEG: fotoJPEG
            )
            mensajeExito = "Cuenta de colaborador creada."
            // El alta ya se confirmó; una falla al refrescar no debe ofrecer duplicarla.
            if let nuevos = try? await repository.listarEmpleados() { empleados = nuevos }
            return true
        } catch let error as TempoError {
            mensajeError = error.errorDescription
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: "Crear colaborador")
        }
        return false
    }

    func cambiarEstado(empleadoId: String, adminId: String, estado: EstadoCuenta) async {
        guard !estaCargando else { return }
        estaCargando = true
        mensajeError = nil
        mensajeExito = nil
        defer { estaCargando = false }
        do {
            try await inactivacionService.cambiarEstado(negocioId: negocioId, empleadoId: empleadoId, adminId: adminId, estado: estado)
            await cargarEmpleados()
            mensajeExito = estado == .activo ? "Colaborador reactivado." : "Colaborador inactivado. Revisa los turnos por reasignar."
        } catch {
            mensajeError = FirebaseMensaje.explicar(error, accion: estado == .activo ? "Reactivar colaborador" : "Inactivar colaborador")
        }
    }

    func inactivar(empleadoId: String, adminId: String) async {
        await cambiarEstado(empleadoId: empleadoId, adminId: adminId, estado: .inactivo)
    }
}
