import Foundation

struct ResultadoPuntualidad: Equatable {
    let puntual: Bool
    let minutosTardanza: Int
    let toleranciaAplicada: Int
}

enum EstadoDerivadoAsistencia: String, Equatable {
    case normal
    case entradaPendiente = "entrada_pendiente"
    case salidaPendiente = "salida_pendiente"
}

enum CalculadorPuntualidad {
    static func evaluarEntrada(
        horaMarcacion: Date,
        inicioTurno: Date,
        toleranciaMinutos: Int
    ) -> ResultadoPuntualidad {
        let toleranciaSegundos = TimeInterval(max(0, toleranciaMinutos) * 60)
        let limitePuntual = inicioTurno.addingTimeInterval(toleranciaSegundos)

        if horaMarcacion <= limitePuntual {
            return ResultadoPuntualidad(
                puntual: true,
                minutosTardanza: 0,
                toleranciaAplicada: max(0, toleranciaMinutos)
            )
        } else {
            let retrasoSegundos = max(0, horaMarcacion.timeIntervalSince(inicioTurno))
            let minutos = Int(ceil(retrasoSegundos / 60.0))
            return ResultadoPuntualidad(
                puntual: false,
                minutosTardanza: minutos,
                toleranciaAplicada: max(0, toleranciaMinutos)
            )
        }
    }

    static func estadoDerivado(
        turno: Turno,
        asistencia: Asistencia?,
        toleranciaMinutos: Int,
        ahora: Date = Date(),
        margenSalidaMinutos: Int = 30
    ) -> EstadoDerivadoAsistencia {
        guard turno.estado != .cancelado else { return .normal }

        let entradaRegistrada = asistencia?.marcaciones.entrada != nil
        let salidaRegistrada = asistencia?.marcaciones.salida != nil

        let limiteEntrada = turno.fechaInicio.addingTimeInterval(TimeInterval(max(0, toleranciaMinutos) * 60))
        if !entradaRegistrada && ahora > limiteEntrada {
            return .entradaPendiente
        }

        let limiteSalida = turno.fechaFinCalculada.addingTimeInterval(TimeInterval(max(0, margenSalidaMinutos) * 60))
        if entradaRegistrada && !salidaRegistrada && ahora > limiteSalida {
            return .salidaPendiente
        }

        return .normal
    }
}
