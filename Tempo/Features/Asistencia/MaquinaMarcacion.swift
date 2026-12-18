
import Foundation

enum MaquinaMarcacion {
    static func siguienteMarcacionPermitida(
        actual: MarcacionesJornada,
        descansoHabilitado: Bool
    ) -> [TipoMarcacion] {
        if actual.entrada == nil {
            return [.entrada]
        }

        if actual.salida != nil {
            return []
        }

        // Jornada ya iniciada (entrada existe, salida aún no)
        if descansoHabilitado {
            if actual.inicioDescanso == nil {
                return [.inicioDescanso, .salida]
            } else if actual.finDescanso == nil {
                return [.finDescanso]
            } else {
                return [.salida]
            }
        } else {
            return [.salida]
        }
    }

    static func validarMarcacion(
        tipo: TipoMarcacion,
        actual: MarcacionesJornada,
        descansoHabilitado: Bool
    ) throws {
        let permitidas = siguienteMarcacionPermitida(actual: actual, descansoHabilitado: descansoHabilitado)
        guard permitidas.contains(tipo) else {
            throw TempoError.transicionInvalida
        }
    }

    static func estadoJornada(marcaciones: MarcacionesJornada) -> EstadoAsistencia {
        if marcaciones.salida != nil {
            return .completa
        }
        if marcaciones.inicioDescanso != nil && marcaciones.finDescanso == nil {
            return .enDescanso
        }
        if marcaciones.entrada != nil {
            return .enCurso
        }
        return .sinMarcar
    }
}
