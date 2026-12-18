import SwiftUI
import PhotosUI
import UIKit

struct FotoPicker: View {
    @Binding var imagenSeleccionada: Data?
    @Environment(\.dismiss) private var dismiss
    @State private var item: PhotosPickerItem?
    @State private var candidato: Data?
    @State private var error: String?
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                if let data = candidato, let imagen = UIImage(data: data) {
                    Image(uiImage: imagen).resizable().scaledToFill().frame(width: 160, height: 160).clipShape(Circle())
                } else {
                    Image(systemName: "person.crop.circle.fill").font(.system(size: 125)).foregroundStyle(TempoColors.azulTempo)
                }
                if let candidato { TempoBadge(texto: "JPEG · \(candidato.count / 1024) KB", tipo: .exito) }
                PhotosPicker(selection: $item, matching: .images) {
                    Label("Elegir de la galería", systemImage: "photo.on.rectangle").font(.headline)
                        .frame(maxWidth: .infinity).padding(16).foregroundStyle(.white)
                        .background(TempoColors.degradadoPrincipal, in: RoundedRectangle(cornerRadius: 16))
                }
                if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                TempoInfoNote(texto: "La imagen se comprime automáticamente antes de enviar a Firestore.", icono: "icloud")
                Spacer()
                TempoButton(titulo: "Confirmar foto", iconoSistema: "checkmark.circle") {
                    imagenSeleccionada = candidato; dismiss()
                }.disabled(candidato == nil)
            }.padding(20).background(TempoColors.fondo).navigationTitle("Foto de perfil")
                .toolbar { Button("Cancelar") { dismiss() } }
                .onAppear { candidato = imagenSeleccionada }
                .onChange(of: item) { _, nuevo in
                    Task {
                        do {
                            guard let data = try await nuevo?.loadTransferable(type: Data.self), let img = UIImage(data: data) else { return }
                            candidato = try MediaService().comprimirImagenJPEG(img)
                        } catch { self.error = FirebaseMensaje.explicar(error) }
                    }
                }
        }
    }
}
