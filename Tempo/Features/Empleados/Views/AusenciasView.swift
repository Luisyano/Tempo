import SwiftUI

struct AusenciasView: View {
    let negocioId: String
    let empleadoId: String
    var adminId: String? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var ausencias: [Ausencia] = []
    @State private var desde = Date()
    @State private var hasta = Date()
    @State private var tipo = "Vacaciones"
    @State private var motivo = ""
    @State private var error: String?
    @State private var guardando = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Vacaciones y permisos").font(.title2.bold())
                        Text("\(ausencias.count) registros").font(.title.bold())
                        Text("Programadas e historial").font(.subheadline)
                    }.padding(20).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                        .background(TempoColors.degradadoPrincipal, in: RoundedRectangle(cornerRadius: 20))
                    ForEach(ausencias) { a in
                        HStack {
                            TempoIconTile(icono: "calendar.badge.clock")
                            VStack(alignment: .leading, spacing: 6) {
                                Text(a.tipo).font(.headline)
                                Text(a.fechaInicio + " – " + a.fechaFin).font(.caption)
                                if let motivo = a.motivo { Text(motivo).font(.footnote) }
                            }
                            Spacer()
                        }.padding(14).tempoPanel()
                    }
                    if ausencias.isEmpty { TempoInfoNote(texto: "No hay ausencias registradas.", icono: "calendar") }
                    if let adminId {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Programar nueva ausencia").font(.headline)
                            Picker("Tipo", selection: $tipo) { Text("Vacaciones").tag("Vacaciones"); Text("Permiso").tag("Permiso"); Text("Descanso médico").tag("Descanso médico") }
                            DatePicker("Desde", selection: $desde, displayedComponents: .date)
                            DatePicker("Hasta", selection: $hasta, displayedComponents: .date)
                            TextField("Motivo", text: $motivo).textFieldStyle(.roundedBorder)
                            TempoButton(titulo: "Registrar ausencia", iconoSistema: "calendar.badge.plus") {
                                guardando = true
                                Task {
                                    defer { guardando = false }
                                    do {
                                        try await EmpleadoRepository(negocioId: negocioId).registrarAusencia(empleadoId: empleadoId, ausencia: Ausencia(tipo: tipo, fechaInicio: Dates.claveDia(desde), fechaFin: Dates.claveDia(hasta), motivo: motivo.trimmed.isEmpty ? nil : motivo, creadoPor: adminId), adminId: adminId)
                                        await cargar()
                                    } catch { self.error = FirebaseMensaje.explicar(error) }
                                }
                            }.disabled(guardando || Calendar.current.startOfDay(for: desde) > Calendar.current.startOfDay(for: hasta))
                        }.padding(16).tempoPanel()
                    } else {
                        TempoInfoNote(texto: "Comunica nuevas ausencias al administrador del negocio. Aquí se muestran las registradas.")
                    }
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle(adminId == nil ? "Mis ausencias" : "Ausencias y vacaciones")
                .toolbar { Button("Cerrar") { dismiss() } }.task { await cargar() }
        }
    }
    private func cargar() async {
        do { ausencias = try await EmpleadoRepository(negocioId: negocioId).obtenerEmpleado(empleadoId: empleadoId)?.ausencias ?? [] }
        catch { self.error = FirebaseMensaje.explicar(error) }
    }
}
