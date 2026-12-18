
import Foundation
import UIKit

final class MediaService {
    static let maxBytesDocumentoFirestore = 900_000 // Margen bajo el límite de 1 MiB por documento

    func comprimirImagenJPEG(_ image: UIImage, pesoObjetivoBytes: Int = 200_000) throws -> Data {
        var calidad: CGFloat = 0.8
        var data = image.jpegData(compressionQuality: calidad)

        while let current = data, current.count > pesoObjetivoBytes, calidad > 0.1 {
            calidad -= 0.1
            data = image.jpegData(compressionQuality: calidad)
        }

        guard let finalData = data else {
            throw TempoError.datosInvalidos("No se pudo comprimir la imagen.")
        }

        guard finalData.count <= Self.maxBytesDocumentoFirestore else {
            throw TempoError.archivoMuyGrande(maxBytes: Self.maxBytesDocumentoFirestore)
        }

        return finalData
    }

    func validarAudio(data: Data, duracionSegundos: Int, maxSegundos: Int = 60) throws {
        guard duracionSegundos > 0, duracionSegundos <= maxSegundos else {
            throw TempoError.datosInvalidos("La nota de voz debe durar entre 1 y \(maxSegundos) segundos.")
        }
        guard data.count <= Self.maxBytesDocumentoFirestore else {
            throw TempoError.archivoMuyGrande(maxBytes: Self.maxBytesDocumentoFirestore)
        }
    }
}
