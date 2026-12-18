import SwiftUI

struct AdminCalendarioView: View {
    let negocioId: String
    let adminId: String
    var esPrimerTurno: Bool
    var onFinalizarInicial: () -> Void
    @StateObject private var viewModel: TurnosViewModel
    @State private var fecha = Date()
    @State private var empleados: [Empleado] = []
    @State private var negocio: Negocio?
    @State private var mostrarEditor = false
    @State private var editando: Turno?
    @State private var confirmarPublicacion = false
    @State private var error: String?
    @State private var turnoACancelar: Turno?
    @State private var detalle: Turno?
    @State private var mostrarCopia = false
    @State private var resultadoCopia: String?
    private var dias: [Date] { (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: semana.start) } }
    private var turnosDia: [Turno] {
        viewModel.turnos.filter { Calendar.current.isDate($0.fechaInicio, inSameDayAs: fecha) }.sorted { $0.fechaInicio < $1.fechaInicio }
    }
    init(negocioId: String, adminId: String, esPrimerTurno: Bool = false, onFinalizarInicial: @escaping () -> Void = {}) {
        self.negocioId = negocioId; self.adminId = adminId
        self.esPrimerTurno = esPrimerTurno; self.onFinalizarInicial = onFinalizarInicial
        _viewModel = StateObject(wrappedValue: TurnosViewModel(negocioId: negocioId))
    }
    private var semana: DateInterval {
        var c = Calendar.current; c.firstWeekday = 2
        return c.dateInterval(of: .weekOfYear, for: fecha) ?? DateInterval(start: fecha, duration: 7 * 86400)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if esPrimerTurno {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("PASO 5 DE 5 · OPCIONAL").font(.caption.weight(.bold)).foregroundStyle(TempoColors.azulTempo)
                            ProgressView(value: 5, total: 5).tint(TempoColors.azulTempo)
                            Text("Asigna tu primer turno").font(TempoTypography.tituloSeccion)
                            Text("Crea un turno en borrador y publícalo cuando hayas revisado sus horarios.").font(.subheadline).foregroundStyle(TempoColors.textoSecundario)
                            TempoButton(titulo: "Asignar turno", iconoSistema: "calendar.badge.plus") { editando = nil; mostrarEditor = true }.disabled(negocio == nil || !empleados.contains(where: { $0.estado == .activo }))
                            Button("Finalizar e ir al panel", action: onFinalizarInicial).font(.subheadline)
                        }.padding(16).tempoPanel()
                    }
                    HStack {
                        Button { mover(-7) } label: { Image(systemName: "chevron.left") }
                        Spacer()
                        Text("\(semana.start.formatted(date: .abbreviated, time: .omitted)) – \(semana.end.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted))").font(TempoTypography.subtitulo)
                        Spacer()
                        Button { mover(7) } label: { Image(systemName: "chevron.right") }
                    }
                    WeekStripView(fechaSeleccionada: $fecha, diasConTurnos: viewModel.turnos.map(\.fechaInicio))
                    if let mensaje = error ?? viewModel.mensajeError { Text(mensaje).foregroundStyle(.red) }
                    HStack {
                        TempoBadge(texto: "\(viewModel.turnos.filter { $0.estado == .borrador }.count) borradores", tipo: .advertencia)
                        Spacer()
                        Button { editando = nil; mostrarEditor = true } label: { Label("Nuevo", systemImage: "plus") }.disabled(negocio == nil || empleados.isEmpty)
                    }
                    cuadricula
                    Text("Turnos del día").font(.headline)
                    ForEach(turnosDia) { turno in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(empleados.first { $0.id == turno.empleadoId }?.nombre ?? "Colaborador").font(TempoTypography.subtitulo)
                            TurnoCard(turno: turno, mostrarChevron: false)
                            HStack {
                                TempoBadge(texto: turno.estado.rawValue.replacingOccurrences(of: "_", with: " ").capitalized, tipo: turno.estado == .borrador ? .advertencia : .info)
                                Spacer()
                                Button("Detalle") { detalle = turno }
                                Button("Editar") { editando = turno; mostrarEditor = true }.disabled(turno.estado == .cancelado || turno.fechaInicio < Date())
                                Button("Cancelar", role: .destructive) { turnoACancelar = turno }
                                    .disabled(turno.estado == .cancelado || turno.fechaInicio < Date())
                            }.font(TempoTypography.nota)
                        }.padding(14).background(TempoColors.tarjeta).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    if turnosDia.isEmpty { Text("No hay turnos en este día.").foregroundStyle(TempoColors.textoSecundario) }
                    if let resultadoCopia { TempoInfoNote(texto: resultadoCopia) }
                    TempoButton(titulo: "Copiar semana anterior", estilo: .secundario, iconoSistema: "doc.on.doc") { mostrarCopia = true }
                        .disabled(negocio == nil || viewModel.estaCargando)
                    TempoButton(titulo: "Publicar semana", estilo: .primarioGradiente, iconoSistema: "checkmark.circle") { confirmarPublicacion = true }
                        .disabled(viewModel.estaCargando || !viewModel.turnos.contains { $0.estado == .borrador })
                }.padding(20)
            }
            .background(TempoColors.fondo)
            .navigationTitle("Turnos")
            .task {
                do {
                    negocio = try await NegocioRepository().obtenerNegocio(negocioId: negocioId)
                    empleados = try await EmpleadoRepository(negocioId: negocioId).listarEmpleados()
                } catch { self.error = FirebaseMensaje.explicar(error) }
                observar()
            }
            .onAppear { observar() }
            .onChange(of: semana.start) { _, _ in observar() }
            .onDisappear { viewModel.detenerEscucha() }
            .sheet(isPresented: $mostrarEditor) {
                if let negocio { TurnoEditorSheet(negocio: negocio, negocioId: negocioId, adminId: adminId, empleados: empleados, turno: editando) }
            }
            .sheet(isPresented: $confirmarPublicacion) {
                PublicarSheet(semana: semana, cantidad: viewModel.turnos.filter { $0.estado == .borrador }.count) {
                    await viewModel.publicarSemana(desde: semana.start, hasta: semana.end, adminId: adminId)
                    return viewModel.mensajeError
                }
            }
            .sheet(isPresented: $mostrarCopia) {
                if let negocio {
                    CopiarSemanaSheet(destino: semana.start) { origen in
                        let mapa = Dictionary(uniqueKeysWithValues: empleados.compactMap { emp in emp.id.map { ($0, emp) } })
                        let r = try await CopiarSemanaService(negocioId: negocioId).copiarSemana(inicioSemanaOrigen: origen, inicioSemanaDestino: semana.start, empleadosPorId: mapa, negocio: negocio, adminId: adminId)
                        resultadoCopia = "Creados: \(r.creados) · Omitidos: \(r.omitidos.count)" + (r.omitidos.isEmpty ? "" : "\n" + r.omitidos.joined(separator: "\n"))
                    }
                }
            }
            .sheet(item: $detalle) { turno in
                TurnoDetalleView(turno: turno, empleado: empleados.first { $0.id == turno.empleadoId }?.nombre ?? "Colaborador")
            }
            .confirmationDialog("¿Cancelar este turno?", isPresented: Binding(get: { turnoACancelar != nil }, set: { if !$0 { turnoACancelar = nil } })) {
                Button("Confirmar cancelación", role: .destructive) {
                    if let turno = turnoACancelar {
                        Task { do { try await TurnoRepository(negocioId: negocioId).cancelarOeliminarTurno(turno: turno, usuarioId: adminId) } catch { self.error = FirebaseMensaje.explicar(error) } }
                    }
                    turnoACancelar = nil
                }
                Button("Volver", role: .cancel) { turnoACancelar = nil }
            }
        }
    }
    private var cuadricula: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cuadrícula semanal").font(.headline)
            ScrollView(.horizontal, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 5) {
                        Text("Colaborador").font(.caption.bold()).frame(width: 100, alignment: .leading)
                        ForEach(dias, id: \.self) { d in
                            Text(d.formatted(.dateTime.weekday(.abbreviated).day())).font(.caption2.bold()).frame(width: 42)
                        }
                    }
                    ForEach(empleados.filter { $0.estado == .activo }) { emp in
                        HStack(spacing: 5) {
                            HStack(spacing: 4) {
                                TempoAvatar(nombre: emp.nombre, tamaño: 24)
                                Text(emp.nombre).font(.caption2).lineLimit(2)
                            }.frame(width: 100, alignment: .leading)
                            ForEach(dias, id: \.self) { d in
                                let items = viewModel.turnos.filter { $0.empleadoId == emp.id && Calendar.current.isDate($0.fechaInicio, inSameDayAs: d) && $0.estado != .cancelado }
                                Button {
                                    fecha = d
                                } label: {
                                    VStack(spacing: 2) {
                                        if items.isEmpty {
                                            Text("—").foregroundStyle(TempoColors.textoApagado)
                                        } else {
                                            ForEach(items) { t in
                                                Text(String(t.tipoNombre.prefix(1)).uppercased())
                                                    .foregroundStyle(t.estado == .borrador ? TempoColors.textoPrincipal : .white)
                                                    .frame(maxWidth: .infinity).padding(.vertical, 4)
                                                    .background(t.estado == .borrador ? TempoColors.tintGrisSuave : colorDeTurno(t.tipoNombre), in: RoundedRectangle(cornerRadius: 5))
                                            }
                                        }
                                    }.font(.caption2.bold()).frame(width: 42).frame(minHeight: 34)
                                        .background(TempoColors.fondo, in: RoundedRectangle(cornerRadius: 7))
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            HStack {
                Label("Mañana", systemImage: "square.fill").foregroundStyle(TempoColors.turnoManana)
                Label("Tarde", systemImage: "square.fill").foregroundStyle(TempoColors.turnoTarde)
                Label("Noche", systemImage: "square.fill").foregroundStyle(TempoColors.turnoNoche)
            }.font(.caption2)
            Label("Borrador", systemImage: "square.fill").font(.caption2).foregroundStyle(TempoColors.textoSecundario)
        }.padding(14).tempoPanel()
    }

    private func colorDeTurno(_ tipo: String) -> Color {
        switch tipo.lowercased() {
        case "mañana": return TempoColors.turnoManana
        case "tarde": return TempoColors.turnoTarde
        case "noche": return TempoColors.turnoNoche
        default: return TempoColors.azulTempo
        }
    }
    private func mover(_ dias: Int) { fecha = Calendar.current.date(byAdding: .day, value: dias, to: fecha) ?? fecha }
    private func observar() { viewModel.observarRango(desde: semana.start, hasta: semana.end, soloPublicados: false) }
}
