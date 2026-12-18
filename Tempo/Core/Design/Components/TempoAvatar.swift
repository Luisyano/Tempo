import SwiftUI
import UIKit
import FirebaseFirestore

struct TempoAvatar: View {
    let nombre: String
    var urlFoto: String? = nil
    var tamaño: CGFloat = 44
    var negocioId: String? = nil
    var empleadoId: String? = nil
    @State private var foto: Data?

    init(nombre: String, urlFoto: String? = nil, tamaño: CGFloat = 44, negocioId: String? = nil, empleadoId: String? = nil) {
        self.nombre = nombre
        self.urlFoto = urlFoto
        self.tamaño = tamaño
        self.negocioId = negocioId
        self.empleadoId = empleadoId
    }

    private var claveFoto: String {
        guard let negocioId, let empleadoId else { return "" }
        return negocioId + "/" + empleadoId
    }

    var body: some View {
        ZStack {
            if let foto, let imagen = UIImage(data: foto) {
                Image(uiImage: imagen).resizable().scaledToFill()
            } else if let urlString = urlFoto, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    inicialesView
                }
            } else {
                inicialesView
            }
        }
        .frame(width: tamaño, height: tamaño)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white, lineWidth: 2))
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .task(id: claveFoto) {
            foto = nil
            guard let negocioId, let empleadoId, !negocioId.isEmpty, !empleadoId.isEmpty else { return }
            do {
                let snap = try await FirestorePaths.foto(negocioId: negocioId, empleadoId: empleadoId).getDocument()
                guard !Task.isCancelled else { return }
                if snap.exists { foto = snap.data()?["archivo"] as? Data }
            } catch {
                // Si no hay permiso, conexión o fotografía, mantener las iniciales.
            }
        }
    }

    private var inicialesView: some View {
        Text(iniciales)
            .font(.system(size: tamaño * 0.4, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TempoColors.degradadoPrincipal)
    }

    private var iniciales: String {
        let partes = nombre.split(separator: " ")
        if partes.count >= 2 {
            return "\(partes[0].prefix(1))\(partes[1].prefix(1))".uppercased()
        }
        return String(nombre.prefix(2)).uppercased()
    }
}