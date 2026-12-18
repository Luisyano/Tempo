import SwiftUI

struct InicioEmpleadoView: View {
    let negocioId: String
    let empleadoId: String
    var onAbrirPerfil: () -> Void = {}
    var onIrMisTurnos: () -> Void = {}
    var onIrPedirCambio: () -> Void = {}
    @StateObject private var viewModel: AsistenciaViewModel
    @State private var negocio: Negocio?
    @State private var proximos: [Turno] = []
    @State private var empleado: Empleado?
    @State private var mostrarMarcacion = false
    @State private var mostrarNotificaciones = false
    @State private var mostrarDisponibilidad = false
    @State private var mostrarHistorial = false
    @State private var cargando = false
    @State private var error: String?

    init(negocioId: String, empleadoId: String, onAbrirPerfil: @escaping () -> Void = {}, onIrMisTurnos: @escaping () -> Void = {}, onIrPedirCambio: @escaping () -> Void = {}) {
        self.negocioId = negocioId
        self.empleadoId = empleadoId
        self.onAbrirPerfil = onAbrirPerfil
        self.onIrMisTurnos = onIrMisTurnos
        self.onIrPedirCambio = onIrPedirCambio
        _viewModel = StateObject(wrappedValue: AsistenciaViewModel(negocioId: negocioId))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Inicio").font(TempoTypography.tituloGrande)
                    Spacer()
                    Button { mostrarNotificaciones = true } label: { Image(systemName: "bell").font(.title3).foregroundStyle(TempoColors.azulTempo) }
                    Button(action: onAbrirPerfil) { TempoAvatar(nombre: empleado?.nombre ?? "Empleado", tamaño: 40) }
                }
                if cargando { ProgressView() }
                if let error = error ?? viewModel.mensajeError { Text(error).foregroundStyle(.red) }
                if let turno = viewModel.turnoActual {
                    VStack(alignment: .leading, spacing: 13) {
                        HStack {
                            Label("Turno \(turno.tipoNombre)", systemImage: "clock.fill")
                            Spacer()
                            Text("\(turno.duracionHoras, specifier: "%.1f") h")
                        }.font(.caption.weight(.semibold))
                            .padding(8).background(.white.opacity(0.18), in: Capsule())
                        TimelineView(.periodic(from: .now, by: 30)) { context in
                            let minutos = max(0, Int(ceil(turno.fechaInicio.timeIntervalSince(context.date) / 60)))
                            Text(minutos > 0 ? "Tu turno empieza en \(minutos) min" : "Tu jornada de hoy")
                                .font(.title2.bold())
                        }
                        Text("\(turno.fechaInicio.formatted(date: .omitted, time: .shortened)) – \(turno.fechaFinCalculada.formatted(date: .omitted, time: .shortened)) · \(negocio?.nombre ?? "Sede")")
                            .font(.subheadline).foregroundStyle(.white.opacity(0.9))
                        Button { mostrarMarcacion = true } label: {
                            Label(viewModel.accionesPermitidas.first?.tituloTempo ?? "Jornada registrada", systemImage: "location.circle")
                                .font(TempoTypography.subtitulo).frame(maxWidth: .infinity).padding(14)
                                .foregroundStyle(TempoColors.azulTempo).background(.white).clipShape(RoundedRectangle(cornerRadius: 14))
                        }.disabled(negocio == nil || viewModel.accionesPermitidas.isEmpty)
                        Label("La ubicación se valida al marcar asistencia", systemImage: "location")
                            .font(.caption).foregroundStyle(.white.opacity(0.9))
                    }
                    .foregroundStyle(.white).padding(18).frame(maxWidth: .infinity, alignment: .leading)
                    .background(TempoColors.degradadoPrincipal).clipShape(RoundedRectangle(cornerRadius: 22))
                    .shadow(color: TempoMetrics.sombraHeroColor, radius: 15, y: 7)
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("Cómo vas hoy", systemImage: "clock").font(.headline)
                            Spacer()
                            TempoBadge(texto: viewModel.asistencia?.estado.rawValue.replacingOccurrences(of: "_", with: " ").capitalized ?? "Sin iniciar", tipo: .info)
                        }
                        let m = viewModel.asistencia?.marcaciones ?? MarcacionesJornada()
                        HStack(alignment: .top, spacing: 5) {
                            paso("Entrada", "door.left.hand.open", m.entrada)
                            Rectangle().fill(TempoColors.bordeSuave).frame(height: 2).padding(.top, 20)
                            paso("Descanso", "cup.and.saucer", m.finDescanso ?? m.inicioDescanso)
                            Rectangle().fill(TempoColors.bordeSuave).frame(height: 2).padding(.top, 20)
                            paso("Salida", "door.right.hand.open", m.salida)
                        }
                    }.padding(16).tempoPanel()
                } else if !cargando {
                    TempoInfoNote(texto: "No tienes un turno disponible para marcar.", icono: "calendar")
                }
                if viewModel.pendientesSyncCount > 0 {
                    Text("\(viewModel.pendientesSyncCount) marcaciones pendientes de sincronizar").font(TempoTypography.nota).foregroundStyle(TempoColors.ambarTardanza)
                }
                Text("Acciones rápidas").font(TempoTypography.tituloSeccion)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    TempoActionTile(titulo: "Mis turnos", subtitulo: "Agenda semanal", icono: "calendar", accion: onIrMisTurnos)
                    TempoActionTile(titulo: "Pedir cambio", subtitulo: "Con compañeros", icono: "arrow.left.arrow.right", color: TempoColors.violetaTempo, accion: onIrPedirCambio)
                    TempoActionTile(titulo: "Disponibilidad", subtitulo: "Mis horarios", icono: "clock", color: TempoColors.verdePuntual) { mostrarDisponibilidad = true }
                    TempoActionTile(titulo: "Historial", subtitulo: "Mis marcaciones", icono: "doc.text") { mostrarHistorial = true }
                }
                HStack {
                    Text("Próximos turnos").font(TempoTypography.tituloSeccion)
                    Spacer()
                    Button("Ver todos", action: onIrMisTurnos)
                }
                ForEach(proximos) { TurnoCard(turno: $0, mostrarChevron: false) }
                if proximos.isEmpty { Text("Sin próximos turnos publicados").foregroundStyle(TempoColors.textoSecundario) }
            }.padding(20)
        }
        .background(TempoColors.fondo.ignoresSafeArea())
        .task { await cargar() }
        .task {
            while !Task.isCancelled {
                await viewModel.refrescarPendientesSync()
                try? await Task.sleep(for: .seconds(10))
            }
        }
        .refreshable { await cargar() }
        .sheet(isPresented: $mostrarMarcacion) {
            if let turno = viewModel.turnoActual, let negocio {
                MarcarAsistenciaView(turno: turno, negocio: negocio, empleadoId: empleadoId, viewModel: viewModel)
            }
        }
        .sheet(isPresented: $mostrarNotificaciones) { NotificacionesView() }
        .sheet(isPresented: $mostrarDisponibilidad) { DisponibilidadView(negocioId: negocioId, empleadoId: empleadoId) }
        .sheet(isPresented: $mostrarHistorial) { HistorialAsistenciaView(negocioId: negocioId, empleadoId: empleadoId) }
    }

    private func paso(_ titulo: String, _ icono: String, _ marcacion: Marcacion?) -> some View {
        VStack(spacing: 5) {
            Image(systemName: marcacion == nil ? icono : "checkmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(marcacion == nil ? TempoColors.textoApagado : .white)
                .frame(width: 40, height: 40)
                .background(marcacion == nil ? TempoColors.tintGrisSuave : TempoColors.azulTempo, in: Circle())
            Text(titulo).font(.caption.weight(.semibold))
            Text(marcacion?.horaEfectiva.formatted(date: .omitted, time: .shortened) ?? "—").font(.caption2).foregroundStyle(TempoColors.textoSecundario)
        }.frame(maxWidth: .infinity)
    }

    private func cargar() async {
        cargando = true; error = nil
        defer { cargando = false }
        do {
            negocio = try await NegocioRepository().obtenerNegocio(negocioId: negocioId)
            empleado = try await EmpleadoRepository(negocioId: negocioId).obtenerEmpleado(empleadoId: empleadoId)
            if let turno = await viewModel.obtenerTurnoActual(empleadoId: empleadoId), let id = turno.id, let negocio {
                viewModel.observarTurno(turnoId: id, descansoHabilitado: negocio.configuracion.descansoHabilitado)
            }
            let fin = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
            proximos = try await TurnoRepository(negocioId: negocioId).listarTurnos(desde: Date(), hasta: fin, soloPublicados: true)
                .filter { $0.empleadoId == empleadoId }.sorted { $0.fechaInicio < $1.fechaInicio }
            try? await NotificationScheduler().reprogramarProximos7Dias(turnos: proximos)
        } catch { self.error = FirebaseMensaje.explicar(error) }
    }
}

extension TipoMarcacion {
    var tituloTempo: String {
        switch self {
        case .entrada: return "Marcar entrada"
        case .inicioDescanso: return "Iniciar descanso"
        case .finDescanso: return "Finalizar descanso"
        case .salida: return "Marcar salida"
        }
    }
}
