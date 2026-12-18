import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class AuditoriaViewModel: ObservableObject {
    @Published var entradas: [AuditoriaEntry] = []
    @Published var filtroAccion: String?
    @Published var estaCargando: Bool = false
    @Published var mensajeError: String?

    private let negocioId: String

    init(negocioId: String) {
        self.negocioId = negocioId
    }

    func cargarAuditoria(limite: Int = 100) async {
        estaCargando = true
        mensajeError = nil
        defer { estaCargando = false }

        do {
            var query: Query = FirestorePaths.auditoria(negocioId: negocioId)
                .order(by: "fechaHora", descending: true)
                .limit(to: limite)

            if let filtroAccion, !filtroAccion.trimmed.isEmpty {
                query = FirestorePaths.auditoria(negocioId: negocioId)
                    .whereField("accion", isEqualTo: filtroAccion.trimmed)
                    .order(by: "fechaHora", descending: true)
                    .limit(to: limite)
            }

            let snap = try await query.getDocuments()
            entradas = try snap.documents.map { try $0.data(as: AuditoriaEntry.self) }
        } catch {
            mensajeError = "No se pudo cargar el registro de auditoría."
        }
    }
}
