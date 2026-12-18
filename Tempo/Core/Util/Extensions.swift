import Foundation

extension Date {
    func addingHours(_ hours: Double) -> Date {
        addingTimeInterval(hours * 3600)
    }

    func addingMinutes(_ minutes: Int) -> Date {
        addingTimeInterval(Double(minutes) * 60)
    }
}

extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension Encodable {
    func asFirestoreDictionary() throws -> [String: Any] {
        let data = try JSONEncoder().encode(self)
        let json = try JSONSerialization.jsonObject(with: data, options: [])
        guard let dict = json as? [String: Any] else {
            throw TempoError.datosInvalidos("No se pudo serializar el modelo a diccionario.")
        }
        return dict
    }
}
