import Foundation
import Combine

@MainActor
final class DisponibilidadViewModel: ObservableObject {
    @Published var disponibilidad: [DisponibilidadDia] = []
    @Published var ausencias: [Ausencia] = []
    @Published var notasDisponibilidad: String = ""
    @Published var estaGuardando: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String
    private let empleadoId: String
    private let repository: EmpleadoRepository

    init(negocioId: String, empleadoId: String) {
        self.negocioId = negocioId
        self.empleadoId = empleadoId
        self.repository = EmpleadoRepository(negocioId: negocioId)
    }

    func cargar() async {
        do {
            if let emp = try await repository.obtenerEmpleado(empleadoId: empleadoId) {
                disponibilidad = emp.disponibilidad
                ausencias = emp.ausencias
                notasDisponibilidad = emp.notasDisponibilidad ?? ""
            } else { throw TempoError.datosInvalidos("No existe el perfil del empleado.") }
        } catch {
            mensajeError = FirebaseMensaje.explicar(error)
        }
    }

    func guardarDisponibilidad() async {
        estaGuardando = true
        mensajeError = nil
        defer { estaGuardando = false }

        do {
            let notasLimpias = notasDisponibilidad.trimmed
            try await repository.actualizarDisponibilidadYNotas(
                empleadoId: empleadoId,
                disponibilidad: disponibilidad,
                notasDisponibilidad: notasLimpias.isEmpty ? nil : notasLimpias
            )
        } catch {
            mensajeError = "No se pudo guardar tu disponibilidad."
        }
    }
}
