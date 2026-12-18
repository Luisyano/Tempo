import SwiftUI

struct ReportesView: View {
    let negocioId: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ReportesViewModel
    @State private var desde = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
    @State private var hasta = Date()
    init(negocioId: String) {
        self.negocioId = negocioId
        _viewModel = StateObject(wrappedValue: ReportesViewModel(negocioId: negocioId))
    }
    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Desde", selection: $desde, displayedComponents: .date)
                DatePicker("Hasta", selection: $hasta, displayedComponents: .date)
                TempoButton(titulo: viewModel.estaGenerando ? "Generando…" : "Generar CSV", iconoSistema: "square.and.arrow.up") {
                    Task {
                        let empleados = (try? await EmpleadoRepository(negocioId: negocioId).listarEmpleados()) ?? []
                        let nombres = Dictionary(uniqueKeysWithValues: empleados.compactMap { emp in emp.id.map { ($0, emp.nombre) } })
                        let inicio = Calendar.current.startOfDay(for: desde)
                        let fin = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: hasta)) ?? hasta
                        await viewModel.generarCSV(desde: inicio, hasta: fin, nombresEmpleados: nombres)
                    }
                }.disabled(viewModel.estaGenerando || desde > hasta)
                if let url = viewModel.archivoCSVURL { ShareLink(item: url) { Label("Compartir CSV", systemImage: "square.and.arrow.up") } }
                if let mensaje = viewModel.mensajeError { Text(mensaje).foregroundStyle(.red) }
            }.navigationTitle("Reportes y CSV").toolbar { Button("Cerrar") { dismiss() } }
        }
    }
}
