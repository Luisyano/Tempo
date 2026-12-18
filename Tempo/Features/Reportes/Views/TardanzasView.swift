import SwiftUI

struct TardanzasView: View {
    let negocioId: String
    @Environment(\.dismiss) private var dismiss
    @State private var desde = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var hasta = Date()
    @State private var filas: [Fila] = []
    @State private var error: String?
    @State private var cargando = false
    private struct Fila: Identifiable {
        let id: String
        let nombre: String
        let cantidad: Int
        let minutos: Int
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    DatePicker("Desde", selection: $desde, displayedComponents: .date)
                    DatePicker("Hasta", selection: $hasta, displayedComponents: .date)
                    TempoButton(titulo: "Consultar", iconoSistema: "magnifyingglass") { Task { await cargar() } }.disabled(cargando || desde > hasta)
                    if cargando { ProgressView() }
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                    HStack {
                        VStack { Text("\(filas.reduce(0) { $0 + $1.cantidad })").font(.title.bold()); Text("Tardanzas").font(.caption) }
                        Spacer()
                        VStack { Text("\(filas.reduce(0) { $0 + $1.minutos }) min").font(.title.bold()); Text("Minutos acumulados").font(.caption) }
                    }.padding(16).tempoPanel()
                    Text("Ranking de tardanzas").font(.headline)
                    ForEach(filas) { f in
                        HStack {
                            TempoAvatar(nombre: f.nombre, tamaño: 38)
                            VStack(alignment: .leading) { Text(f.nombre).font(.headline); Text("\(f.cantidad) tardanzas").font(.caption) }
                            Spacer()
                            TempoBadge(texto: "\(f.minutos) min", tipo: .advertencia)
                        }.padding(14).tempoPanel()
                    }
                    if filas.isEmpty && !cargando { Text("Sin tardanzas en el rango consultado.").font(.footnote) }
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Tardanzas").toolbar { Button("Cerrar") { dismiss() } }.task { await cargar() }
        }
    }
    private func cargar() async {
        cargando = true; error = nil; defer { cargando = false }
        do {
            let inicio = Calendar.current.startOfDay(for: desde)
            let fin = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: hasta)) ?? hasta
            let r = try await ReporteRepository(negocioId: negocioId).obtenerTurnosYAsistencias(desde: inicio, hasta: fin)
            let nombres = try await EmpleadoRepository(negocioId: negocioId).listarEmpleados()
            let grupos = Dictionary(grouping: r.asistenciasPorTurnoId.values.filter { ($0.minutosTardanzaCorregido ?? $0.minutosTardanza ?? 0) > 0 }, by: \.empleadoId)
            filas = grupos.map { id, a in
                Fila(id: id, nombre: nombres.first { $0.id == id }?.nombre ?? "Colaborador", cantidad: a.count, minutos: a.reduce(0) { $0 + ($1.minutosTardanzaCorregido ?? $1.minutosTardanza ?? 0) })
            }.sorted { $0.minutos > $1.minutos }
        } catch { self.error = FirebaseMensaje.explicar(error) }
    }
}
