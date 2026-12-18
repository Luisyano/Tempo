import Foundation
import FirebaseFirestore

struct Feriado: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var negocioId: String
    var fecha: String
    var nombre: String
    var pagoDoble: Bool
    var colorHex: String?
}

extension Feriado {
    /// Estimación operativa por horas ingresadas, no liquidación de planilla.
    func estimarPago(horas: Decimal, tarifaHora: Decimal) -> Decimal? {
        guard horas > 0, horas <= 24, tarifaHora > 0 else { return nil }
        var importe = horas * tarifaHora * (pagoDoble ? 2 : 1)
        var redondeado = Decimal()
        NSDecimalRound(&redondeado, &importe, 2, .plain)
        return redondeado
    }
}
