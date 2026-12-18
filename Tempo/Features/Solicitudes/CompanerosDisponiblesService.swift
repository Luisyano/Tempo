
import Foundation

// Directorio ligero para solicitudes. No depende de datos de asistencia,
// teléfono, disponibilidad o ausencias que solo se necesitan al aprobar.
struct ResumenEmpleadoSolicitud: Identifiable, Hashable {
    let id: String
    let nombre: String
    let cargo: String
    let estado: EstadoCuenta

    init?(id: String, datos: [String: Any], negocioId: String) {
        guard !id.isEmpty,
              let nombre = datos["nombre"] as? String, !nombre.trimmed.isEmpty,
              let valorEstado = datos["estado"] as? String,
              let estado = EstadoCuenta(rawValue: valorEstado) else { return nil }
        if let declarado = datos["negocioId"], !(declarado is NSNull) {
            guard let identificador = declarado as? String, identificador == negocioId else { return nil }
        }
        self.id = id
        self.nombre = nombre.trimmed
        self.cargo = (datos["cargo"] as? String)?.trimmed ?? ""
        self.estado = estado
    }
}

struct DirectorioSolicitudes {
    let empleados: [ResumenEmpleadoSolicitud]
    let fichasIncompatibles: Int

    init(registros: [(id: String, datos: [String: Any])], negocioId: String) {
        empleados = registros.compactMap {
            ResumenEmpleadoSolicitud(id: $0.id, datos: $0.datos, negocioId: negocioId)
        }.sorted { $0.nombre.localizedCaseInsensitiveCompare($1.nombre) == .orderedAscending }
        fichasIncompatibles = registros.count - empleados.count
    }

    func activos(excluyendo empleadoId: String, busqueda: String = "") -> [ResumenEmpleadoSolicitud] {
        let texto = busqueda.trimmed
        return empleados.filter {
            $0.estado == .activo && $0.id != empleadoId &&
            (texto.isEmpty || $0.nombre.localizedCaseInsensitiveContains(texto) ||
             $0.cargo.localizedCaseInsensitiveContains(texto))
        }
    }
}

struct CandidatoCompanero: Identifiable, Hashable {
    var id: String { empleado.id ?? UUID().uuidString }
    let empleado: Empleado
    let disponibleEnDia: Bool
    let urlTelefono: URL?
    let urlWhatsApp: URL?
}

enum CompanerosDisponiblesService {
    static func sugerir(
        para turno: Turno,
        solicitanteId: String,
        empleados: [Empleado],
        turnosExistentes: [Turno],
        zonaHoraria: TimeZone,
        mensajePredefinido: String = "Hola, ¿podrías apoyarme con un turno en Tempo?"
    ) -> [CandidatoCompanero] {
        let diaSemana = Dates.nombreDia(turno.fechaInicio, en: zonaHoraria)
        let claveDia = Dates.claveDia(turno.fechaInicio, en: zonaHoraria)

        return empleados
            .filter { emp in
                guard let empId = emp.id else { return false }
                return empId != solicitanteId && emp.estado == .activo
            }
            .compactMap { emp in
                guard let empId = emp.id else { return nil }

                let tieneAusencia = emp.ausencias.contains { $0.fechaInicio <= claveDia && claveDia <= $0.fechaFin }
                if tieneAusencia { return nil }

                let tieneSolapamiento = turnosExistentes.contains { otro in
                    guard otro.empleadoId == empId, otro.estado != .cancelado else { return false }
                    return Dates.haySolapamiento(
                        inicioA: turno.fechaInicio,
                        finA: turno.fechaFinCalculada,
                        inicioB: otro.fechaInicio,
                        finB: otro.fechaFinCalculada
                    )
                }
                if tieneSolapamiento { return nil }

                let dispDia = emp.disponibilidad.first(where: { $0.diaSemana == diaSemana })?.disponible ?? false
                let soloDigitos = emp.telefono.filter(\.isNumber)
                let urlTel = soloDigitos.isEmpty ? nil : URL(string: "tel://\(soloDigitos)")
                let encodedMsg = mensajePredefinido.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                let urlWa = soloDigitos.isEmpty ? nil : URL(string: "https://wa.me/\(soloDigitos)?text=\(encodedMsg)")

                return CandidatoCompanero(
                    empleado: emp,
                    disponibleEnDia: dispDia,
                    urlTelefono: urlTel,
                    urlWhatsApp: urlWa
                )
            }
            .sorted { $0.disponibleEnDia && !$1.disponibleEnDia }
    }
}
