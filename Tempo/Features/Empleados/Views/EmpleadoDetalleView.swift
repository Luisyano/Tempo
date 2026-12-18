import SwiftUI

struct EmpleadoDetalleView: View {
    let negocioId: String
    let adminId: String
    let empleado: Empleado
    @Environment(\.dismiss) private var dismiss
    @State private var privado: EmpleadoPrivado?
    @State private var ausencias = false
    @State private var historial = false
    @State private var error: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        TempoAvatar(nombre: empleado.nombre, tamaño: 60, negocioId: negocioId, empleadoId: empleado.id)
                        VStack(alignment: .leading) {
                            Text(empleado.nombre).font(.title2.bold())
                            Text(empleado.cargo).font(.subheadline)
                            TempoBadge(texto: empleado.estado == .activo ? "Activo" : "Inactivo", tipo: empleado.estado == .activo ? .exito : .neutral)
                        }
                        Spacer()
                    }.padding(16).tempoPanel()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Datos personales").font(.headline)
                        LabeledContent("Teléfono", value: empleado.telefono)
                        if let privado {
                            LabeledContent("Correo", value: privado.correo)
                            if let edad = privado.edad { LabeledContent("Edad", value: String(edad)) }
                        }
                    }.padding(16).tempoPanel()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Disponibilidad habitual").font(.headline)
                        ForEach(empleado.disponibilidad) { d in
                            HStack {
                                Text(d.diaSemana.rawValue.capitalized)
                                Spacer()
                                Text(d.disponible ? [d.horaInicio, d.horaFin].compactMap { $0 }.joined(separator: " – ") : "No disponible").font(.caption)
                            }
                        }
                        Text(empleado.notasDisponibilidad ?? "Sin notas").font(.footnote)
                    }.padding(16).tempoPanel()
                    if let id = empleado.id {
                        TempoActionTile(titulo: "Ausencias y vacaciones", subtitulo: "Programar o consultar", icono: "airplane") { ausencias = true }
                            .sheet(isPresented: $ausencias) { AusenciasView(negocioId: negocioId, empleadoId: id, adminId: adminId) }
                        TempoActionTile(titulo: "Historial de asistencia", subtitulo: "Marcaciones reales", icono: "clock") { historial = true }
                            .sheet(isPresented: $historial) { HistorialAsistenciaView(negocioId: negocioId, empleadoId: id) }
                    }
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Ficha del empleado").toolbar { Button("Cerrar") { dismiss() } }
                .task {
                    if let id = empleado.id {
                        do { privado = try await EmpleadoRepository(negocioId: negocioId).obtenerPerfilPrivado(empleadoId: id) }
                        catch { self.error = FirebaseMensaje.explicar(error) }
                    }
                }
        }
    }
}
