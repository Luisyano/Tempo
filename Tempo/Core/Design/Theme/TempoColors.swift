
import SwiftUI

enum TempoColors {
    // Marca y degradado
    static let cianTempo = Color(hex: "#2BBCFB")
    static let azulTempo = Color(hex: "#567CF7")
    static let violetaTempo = Color(hex: "#7E5AF8")
    static let indigoTempo = Color(hex: "#4544C4")

    static let degradadoPrincipal = LinearGradient(
        colors: [cianTempo, violetaTempo],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Superficies y textos
    static let fondo = Color(hex: "#F7F8FC")
    static let tarjeta = Color(hex: "#FFFFFF")
    static let textoPrincipal = Color(hex: "#1F2430")
    static let textoSecundario = Color(hex: "#6B7280")
    static let textoApagado = Color(hex: "#8A93A6")
    static let bordeSuave = Color(hex: "#E5E7EB")

    // Estados semánticos
    static let verdePuntual = Color(hex: "#2E9E5B")
    static let ambarTardanza = Color(hex: "#E8A317")
    static let rojoError = Color(hex: "#E5484D")
    static let grisPendiente = Color(hex: "#8A93A6")

    // Turnos
    static let turnoManana = Color(hex: "#F5B82E")
    static let turnoTarde = Color(hex: "#F2685F")
    static let turnoNoche = Color(hex: "#4C95F0")

    // Tintes suaves para badges y botones secundarios
    static let tintAzulSuave = azulTempo.opacity(0.10)
    static let tintVerdeSuave = verdePuntual.opacity(0.12)
    static let tintAmbarSuave = ambarTardanza.opacity(0.12)
    static let tintRojoSuave = rojoError.opacity(0.12)
    static let tintVioletaSuave = violetaTempo.opacity(0.12)
    static let tintGrisSuave = grisPendiente.opacity(0.14)
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
