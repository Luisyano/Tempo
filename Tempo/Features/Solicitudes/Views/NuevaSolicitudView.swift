import SwiftUI

struct NuevaSolicitudView: View {
    let negocioId: String
    let empleadoId: String
    @ObservedObject var viewModel: SolicitudesViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var tipo: TipoSolicitud = .cobertura
    @State private var turnoId = ""
    @State private var companero: ResumenEmpleadoSolicitud?
    private var companeroId: String { companero?.id ?? "" }
    @State private var turnoCompaneroId = ""
    @State private var motivo = ""
    @State private var turnos: [Turno] = []
    @State private var cargandoTurnos = false
    @State private var turnosCargados = false
    @State private var errorTurnos: String?
    @State private var negocio: Negocio?
    @State private var error: String?
    @State private var nota: NotaVoz?
    @State private var grabar = false
    @State private var elegirCompanero = false
    private var elegibles: [Turno] {
        let desde = Date().addingTimeInterval(Double(negocio?.configuracion.horasAnticipacionSolicitud ?? 24) * 3600)
        return turnos.filter { $0.fechaInicio > desde }
    }
    var body: some View {
        NavigationStack {
            Form {
                Picker("Tipo", selection: $tipo) { Text("Cobertura").tag(TipoSolicitud.cobertura); Text("Intercambio").tag(TipoSolicitud.intercambio) }.pickerStyle(.segmented)
                if cargandoTurnos { ProgressView("Cargando turnos…") }
                if let errorTurnos {
                    TempoInfoNote(texto: errorTurnos, icono: "exclamationmark.triangle", color: TempoColors.rojoError)
                    Button("Recargar turnos") { Task { await cargarTurnos() } }.disabled(cargandoTurnos)
                }
                Picker("Mi turno", selection: $turnoId) {
                    Text("Seleccionar").tag("")
                    ForEach(elegibles.filter { $0.empleadoId == empleadoId }) { Text(etiqueta($0)).tag($0.id ?? "") }
                }
                Button { elegirCompanero = true } label: {
                    LabeledContent("Compañero", value: companero?.nombre ?? "Elegir")
                }
                if tipo == .intercambio {
                    Picker("Turno del compañero", selection: $turnoCompaneroId) {
                        Text("Seleccionar").tag("")
                        ForEach(elegibles.filter { $0.empleadoId == companeroId }) { Text(etiqueta($0)).tag($0.id ?? "") }
                    }
                    .disabled(companeroId.isEmpty)
                    if turnosCargados && !companeroId.isEmpty && !elegibles.contains(where: { $0.empleadoId == companeroId }) {
                        TempoInfoNote(texto: "Este compañero no tiene turnos publicados que cumplan el plazo de anticipación. Elige otro compañero o pide al administrador revisar sus turnos.", icono: "calendar.badge.exclamationmark", color: TempoColors.ambarTardanza)
                    }
                }
                TextField("Motivo obligatorio", text: $motivo, axis: .vertical).lineLimit(3...5)
                Section("Explicación por audio · Opcional") {
                    if let nota {
                        AudioPlayerView(datos: nota.datos)
                        Button("Eliminar nota", role: .destructive) { self.nota = nil }
                    }
                    Button { grabar = true } label: { Label("Grabar nota de voz", systemImage: "mic") }
                }
                if let negocio { TempoInfoNote(texto: "Plazo mínimo de anticipación: \(negocio.configuracion.horasAnticipacionSolicitud) h.") }
                if let mensaje = error ?? viewModel.mensajeError { Text(mensaje).foregroundStyle(.red) }
                TempoButton(titulo: "Enviar solicitud", iconoSistema: "paperplane.fill") { enviar() }.disabled(!turnosCargados || cargandoTurnos || turnoId.isEmpty || companeroId.isEmpty || motivo.trimmed.isEmpty || viewModel.estaCargando || (tipo == .intercambio && turnoCompaneroId.isEmpty))
            }
            .navigationTitle("Nueva solicitud")
            .toolbar { Button("Cerrar") { dismiss() } }
            .task { await cargarTurnos() }
            .sheet(isPresented: $grabar) { AudioRecorderView { nota = $0 } }
            .sheet(isPresented: $elegirCompanero) { CompanerosDisponiblesSheet(negocioId: negocioId, empleadoId: empleadoId, tipo: tipo, turnosElegibles: elegibles, turnosCargados: turnosCargados, seleccionado: $companero) }
            .onChange(of: companeroId) { _, _ in turnoCompaneroId = "" }
        }
    }
    @MainActor private func cargarTurnos() async {
        guard !cargandoTurnos else { return }
        cargandoTurnos = true
        turnosCargados = false
        errorTurnos = nil
        defer { cargandoTurnos = false }
        do {
            let datosNegocio = try await NegocioRepository().obtenerNegocio(negocioId: negocioId)
            let ahora = Date()
            let datosTurnos = try await TurnoRepository(negocioId: negocioId).listarTurnos(desde: ahora, hasta: ahora.addingTimeInterval(60 * 86400), soloPublicados: true)
            try Task.checkCancellation()
            negocio = datosNegocio
            turnos = datosTurnos
            turnosCargados = true
            if !elegibles.contains(where: { $0.id == turnoId && $0.empleadoId == empleadoId }) { turnoId = "" }
            if !elegibles.contains(where: { $0.id == turnoCompaneroId && $0.empleadoId == companeroId }) { turnoCompaneroId = "" }
        } catch is CancellationError {
            return
        } catch {
            errorTurnos = "No se pudieron cargar los turnos. " + FirebaseMensaje.explicar(error, accion: "Cargar turnos para solicitud")
        }
    }
    private func etiqueta(_ turno: Turno) -> String { turno.tipoNombre + " · " + turno.fechaInicio.formatted(date: .abbreviated, time: .shortened) }
    private func enviar() {
        guard turnosCargados, !cargandoTurnos, let mio = elegibles.first(where: { $0.id == turnoId && $0.empleadoId == empleadoId }),
              let negocio, let companero, companero.estado == .activo,
              companero.id != empleadoId else {
            error = "Selecciona un turno válido y otro compañero activo."
            return
        }
        var reasignaciones = [Reasignacion(turnoId: turnoId, empleadoOriginalId: empleadoId, empleadoNuevoId: companeroId, versionTurno: mio.version)]
        var inicio = mio.fechaInicio
        if tipo == .intercambio {
            guard let otro = elegibles.first(where: { $0.id == turnoCompaneroId && $0.empleadoId == companeroId }) else {
                error = "Selecciona un turno elegible del compañero."
                return
            }
            reasignaciones.append(Reasignacion(turnoId: turnoCompaneroId, empleadoOriginalId: companeroId, empleadoNuevoId: empleadoId, versionTurno: otro.version))
            inicio = min(inicio, otro.fechaInicio)
        }
        let limite = inicio.addingTimeInterval(-Double(negocio.configuracion.horasAnticipacionSolicitud) * 3600)
        guard limite > Date() else { error = "Ya pasó el plazo de anticipación."; return }
        error = nil
        Task {
            await viewModel.crearSolicitud(tipo: tipo, solicitanteId: empleadoId, companeroId: companeroId, reasignaciones: reasignaciones, motivoTexto: motivo, fechaLimite: limite, audio: nota)
            if viewModel.mensajeError == nil { dismiss() }
        }
    }
}
