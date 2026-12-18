import SwiftUI

struct CorreccionSheet: View {
    let turno: Turno
    let asistencia: Asistencia?
    let negocioId: String
    let adminId: String
    let tolerancia: Int
    @Environment(\.dismiss) private var dismiss
    @State private var tipo: TipoMarcacion = .entrada
    @State private var hora = Date()
    @State private var motivo = ""
    @State private var guardando = false
    @State private var mensaje: String?
    private var salidaSinEntrada: Bool { tipo == .salida && asistencia?.marcaciones.entrada == nil }
    private var yaCorregida: Bool { existente?.correccion != nil }
    private var existente: Marcacion? { tipo == .entrada ? asistencia?.marcaciones.entrada : asistencia?.marcaciones.salida }
    var body: some View {
        NavigationStack {
            Form {
                Text(turno.tipoNombre + " · " + turno.fechaInicio.formatted(date: .abbreviated, time: .shortened))
                Picker("Marcación", selection: $tipo) { Text("Entrada").tag(TipoMarcacion.entrada); Text("Salida").tag(TipoMarcacion.salida) }
                if let existente { Text("Hora original: " + existente.horaEfectiva.formatted(date: .abbreviated, time: .shortened)) }
                else { Text("Marcación omitida. Se registrará como excepción administrativa, sin biometría ni GPS.") }
                if salidaSinEntrada { Text("Registra primero la entrada.").foregroundStyle(.secondary) }
                if yaCorregida { Text("Esta marcación ya tiene una corrección; el original se conserva.").foregroundStyle(.secondary) }
                DatePicker("Hora", selection: $hora, in: ...Date())
                TextField("Motivo obligatorio", text: $motivo, axis: .vertical).lineLimit(3...5)
                if let mensaje { Text(mensaje).foregroundStyle(.red) }
                Button(guardando ? "Guardando…" : "Guardar con auditoría") {
                    guardando = true
                    mensaje = nil
                    Task {
                        defer { guardando = false }
                        do {
                            let servicio = CorreccionService(negocioId: negocioId)
                            if existente == nil {
                                try await servicio.registrarMarcacionOlvidada(turno: turno, tipo: tipo, hora: hora, motivo: motivo, adminId: adminId, tolerancia: tolerancia)
                            } else if let asistencia {
                                try await servicio.corregirMarcacion(turno: turno, asistencia: asistencia, tipo: tipo, nuevaHora: hora, motivo: motivo, adminId: adminId, toleranciaMinutos: tolerancia)
                            }
                            dismiss()
                        } catch { mensaje = FirebaseMensaje.explicar(error, accion: "Guardar corrección de asistencia") }
                    }
                }.disabled(guardando || motivo.trimmed.isEmpty || salidaSinEntrada || yaCorregida)
            }
            .disabled(guardando)
            .navigationTitle("Corregir asistencia")
            .toolbar { Button("Cerrar") { dismiss() }.disabled(guardando) }
            .interactiveDismissDisabled(guardando)
            .onAppear { prepararHora() }
            .onChange(of: tipo) { _, _ in prepararHora() }
        }
    }

    private func prepararHora() {
        mensaje = nil
        hora = min(Date(), existente?.horaEfectiva ?? (tipo == .entrada ? turno.fechaInicio : turno.fechaFinCalculada))
    }
}
