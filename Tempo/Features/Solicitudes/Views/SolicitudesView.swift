import SwiftUI

struct SolicitudesView: View {
    let negocioId: String
    let usuarioId: String
    let esAdmin: Bool
    @StateObject private var viewModel: SolicitudesViewModel
    @State private var empleados: [ResumenEmpleadoSolicitud] = []
    @State private var errorDirectorio: String?
    @State private var cargandoDirectorio = false
    @State private var mostrarNueva = false
    @State private var rechazando: Solicitud?
    @State private var motivoRechazo = ""
    @State private var filtro = 0
    @State private var detalle: Solicitud?
    private var visibles: [Solicitud] {
        viewModel.solicitudes.filter { sol in
            esAdmin ? (filtro == 0 ? sol.estado.esPendiente : !sol.estado.esPendiente)
                : (filtro == 0 ? sol.companeroId == usuarioId : sol.solicitanteId == usuarioId)
        }.sorted { $0.fechaCreacion > $1.fechaCreacion }
    }
    init(negocioId: String, usuarioId: String, esAdmin: Bool) {
        self.negocioId = negocioId; self.usuarioId = usuarioId; self.esAdmin = esAdmin
        _viewModel = StateObject(wrappedValue: SolicitudesViewModel(negocioId: negocioId))
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !esAdmin {
                        TempoButton(titulo: "Nueva solicitud", estilo: .primarioGradiente, iconoSistema: "plus") { mostrarNueva = true }
                    }
                    if viewModel.estaCargando { ProgressView() }
                    if let errorDirectorio {
                        TempoInfoNote(texto: errorDirectorio, icono: "exclamationmark.triangle", color: TempoColors.ambarTardanza)
                        Button("Actualizar directorio") { Task { await cargarDirectorio() } }.disabled(cargandoDirectorio)
                    }
                    if let mensaje = viewModel.mensajeError { Text(mensaje).foregroundStyle(.red) }
                    Picker("Solicitudes", selection: $filtro) {
                        Text(esAdmin ? "Pendientes" : "Recibidas").tag(0)
                        Text(esAdmin ? "Historial" : "Enviadas").tag(1)
                    }.pickerStyle(.segmented)
                    if visibles.isEmpty { TempoInfoNote(texto: "No hay solicitudes en esta categoría.", icono: "tray") }
                    ForEach(visibles) { sol in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(sol.tipo.rawValue.capitalized).font(TempoTypography.subtitulo)
                                Spacer()
                                TempoBadge(texto: sol.estado.rawValue.replacingOccurrences(of: "_", with: " ").capitalized, tipo: sol.estado == .aprobada ? .exito : .info)
                            }
                            HStack {
                                TempoAvatar(nombre: nombre(sol.solicitanteId), tamaño: 32)
                                Image(systemName: "arrow.left.arrow.right").foregroundStyle(TempoColors.azulTempo)
                                TempoAvatar(nombre: nombre(sol.companeroId), tamaño: 32)
                                Text("\(nombre(sol.solicitanteId)) → \(nombre(sol.companeroId))").font(TempoTypography.cuerpoSecundario)
                            }
                            Text(sol.motivoTexto).frame(maxWidth: .infinity, alignment: .leading).padding(12).background(TempoColors.fondo, in: RoundedRectangle(cornerRadius: 10))
                            Text("Fecha límite: \(sol.fechaLimite.formatted(date: .abbreviated, time: .shortened))").font(TempoTypography.nota).foregroundStyle(TempoColors.textoSecundario)
                            Button("Ver detalle") { detalle = sol }.font(.caption.weight(.semibold))
                            if let id = sol.id, sol.estado.esPendiente, sol.fechaLimite > Date() {
                                if esAdmin && sol.estado == .pendienteAdministrador {
                                    HStack {
                                        Button("Rechazar", role: .destructive) { motivoRechazo = ""; rechazando = sol }
                                        Spacer()
                                        Button("Aprobar") { Task { await viewModel.aprobar(solicitudId: id, adminId: usuarioId) } }.buttonStyle(.borderedProminent)
                                    }
                                } else if !esAdmin {
                                    if sol.companeroId == usuarioId && sol.estado == .pendienteCompanero {
                                        HStack {
                                            Button("Rechazar", role: .destructive) { Task { await viewModel.responderCompanero(solicitudId: id, aceptar: false) } }
                                            Spacer()
                                            Button("Aceptar") { Task { await viewModel.responderCompanero(solicitudId: id, aceptar: true) } }.buttonStyle(.borderedProminent)
                                        }
                                    }
                                    if sol.solicitanteId == usuarioId {
                                        Button("Cancelar solicitud", role: .destructive) { Task { await viewModel.cancelar(solicitudId: id) } }
                                    }
                                }
                            }
                        }.padding(14).tempoPanel().overlay(alignment: .leading) { Capsule().fill(sol.estado.esPendiente ? TempoColors.ambarTardanza : TempoColors.azulTempo).frame(width: 3).padding(.vertical, 12) }
                        .disabled(viewModel.estaCargando)
                    }
                }.padding(20)
            }
            .background(TempoColors.fondo)
            .navigationTitle(esAdmin ? "Solicitudes" : "Mis solicitudes")
            .task {
                viewModel.observarSolicitudes(usuarioId: usuarioId, esAdmin: esAdmin)
                await cargarDirectorio()
            }
            .sheet(item: $detalle) { sol in SolicitudDetalleView(negocioId: negocioId, solicitud: sol, solicitante: nombre(sol.solicitanteId), companero: nombre(sol.companeroId)) }
            .sheet(isPresented: $mostrarNueva) { NuevaSolicitudView(negocioId: negocioId, empleadoId: usuarioId, viewModel: viewModel) }
            .alert("Motivo del rechazo", isPresented: Binding(get: { rechazando != nil }, set: { if !$0 { rechazando = nil } })) {
                TextField("Justificación", text: $motivoRechazo)
                Button("Rechazar", role: .destructive) {
                    if let id = rechazando?.id { Task { await viewModel.rechazarAdmin(solicitudId: id, adminId: usuarioId, justificacion: motivoRechazo) } }
                    rechazando = nil
                }
                Button("Cancelar", role: .cancel) { rechazando = nil }
            }
        }
    }
    @MainActor private func cargarDirectorio() async {
        guard !cargandoDirectorio else { return }
        cargandoDirectorio = true
        errorDirectorio = nil
        defer { cargandoDirectorio = false }
        do {
            let resultado = try await EmpleadoRepository(negocioId: negocioId).listarDirectorioSolicitudes()
            try Task.checkCancellation()
            empleados = resultado.empleados
            if resultado.fichasIncompatibles > 0 {
                errorDirectorio = "Algunas fichas de empleados están incompletas. Revisa Equipo."
            }
        } catch is CancellationError {
            return
        } catch {
            errorDirectorio = "No se pudieron cargar los nombres. " + FirebaseMensaje.explicar(error, accion: "Consultar nombres de solicitudes")
        }
    }
    private func nombre(_ id: String) -> String { empleados.first { $0.id == id }?.nombre ?? "Colaborador" }
}
