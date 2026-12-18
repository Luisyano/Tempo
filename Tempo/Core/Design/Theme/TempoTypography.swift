
import SwiftUI

enum TempoTypography {
    static let tituloGrande = Font.system(.largeTitle, design: .rounded).weight(.bold)
    static let tituloSeccion = Font.system(.title2, design: .rounded).weight(.bold)
    static let subtitulo = Font.system(.headline, design: .rounded).weight(.semibold)
    static let cuerpo = Font.system(.body, design: .default)
    static let cuerpoSecundario = Font.system(.subheadline, design: .default)
    static let nota = Font.system(.footnote, design: .default)
    static let etiqueta = Font.system(.caption, design: .default).weight(.semibold)
    static let etiquetaPequena = Font.system(.caption2, design: .default).weight(.medium)

    static let relojHero = Font.system(size: 34, weight: .bold, design: .rounded).monospacedDigit()
    static let horaTabular = Font.system(.body, design: .default).monospacedDigit()
}
