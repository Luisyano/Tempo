
import Foundation

struct ResultadoValidacion: Equatable {
    var bloqueos: [String] = []
    var avisos: [String] = []
    var esValido: Bool { bloqueos.isEmpty }
}

enum ValidadorTurnos {
    static func validar(
        empleadoActivo: Bool,
        inicio: Date,
        duracionHoras: Double,
        turnoIdAEditar: String? = nil,
        turnosCercanos: [Turno],
        ausencias: [Ausencia],
        disponibilidad: [DisponibilidadDia],
        descansoMinimoHoras: Double,
        zonaHoraria: TimeZone,
        ahora: Date = Date()
    ) -> ResultadoValidacion {
        var resultado = ResultadoValidacion()

        guard duracionHoras > 0 else {
            resultado.bloqueos.append("La duración del turno debe ser mayor a 0 horas.")
            return resultado
        }

        let fin = Dates.finTurno(inicio: inicio, duracionHoras: duracionHoras)
        let descansoSegundos = descansoMinimoHoras * 3600

        if inicio < ahora {
            resultado.bloqueos.append("No se pueden crear o modificar turnos en el pasado.")
        }

        if !empleadoActivo {
            resultado.bloqueos.append("El empleado no está activo.")
        }

        let dia = Dates.claveDia(inicio, en: zonaHoraria)
        if ausencias.contains(where: { $0.fechaInicio <= dia && dia <= $0.fechaFin }) {
            resultado.bloqueos.append("El empleado tiene una ausencia o vacaciones registrada ese día.")
        }

        for otro in turnosCercanos where (turnoIdAEditar == nil || otro.id != turnoIdAEditar) && otro.estado != .cancelado {
            let otroFin = otro.fechaFinCalculada
            if Dates.haySolapamiento(inicioA: inicio, finA: fin, inicioB: otro.fechaInicio, finB: otroFin) {
                resultado.bloqueos.append("Se solapa con otro turno del empleado.")
            } else if otro.fechaInicio < fin.addingTimeInterval(descansoSegundos)
                        && otroFin > inicio.addingTimeInterval(-descansoSegundos) {
                resultado.bloqueos.append("No se respeta el descanso mínimo de \(descansoMinimoHoras) horas entre turnos.")
            }
        }

        let diaSemana = Dates.nombreDia(inicio, en: zonaHoraria)
        let dispDia = disponibilidad.first(where: { $0.diaSemana == diaSemana })
        if dispDia == nil || dispDia?.disponible == false {
            resultado.avisos.append("El empleado no declaró disponibilidad para el \(diaSemana.rawValue).")
        }

        return resultado
    }
}
