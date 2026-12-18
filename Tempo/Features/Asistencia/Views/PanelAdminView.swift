import SwiftUI

struct PanelAdminView: View {
    let negocioId: String
    let adminId: String
    var onAbrirSolicitudes: () -> Void = {}
    var onAbrirConfiguracion: () -> Void = {}
    @State private var turnoCorreccion: Turno?
    @StateObject private var viewModel: PanelAdminViewModel
    @State private var empleados: [Empleado] = []
    @State private var negocio: Negocio?
    @State private var fecha = Date()
    @State private var cargando = true
    @State private var error: String?

    init(negocioId: String, adminId: String, onAbrirSolicitudes: @escaping () -> Void = {}, onAbrirConfiguracion: @escaping () -> Void = {}) {
        self.negocioId = negocioId
        self.adminId = adminId
        self.onAbrirSolicitudes = onAbrirSolicitudes
        self.onAbrirConfiguracion = onAbrirConfiguracion
        _viewModel = StateObject(wrappedValue: PanelAdminViewModel(negocioId: negocioId))
    }

    private var calendario: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: negocio?.zonaHoraria ?? "America/Lima") ?? .current
        return c
    }
    private var enJornada: Int? {
        viewModel.datosCargados ? viewModel.asistencias.filter { $0.estado == .enCurso || $0.estado == .enDescanso }.count : nil
    }
    private var tardanzas: Int? {
        viewModel.datosCargados ? viewModel.asistencias.filter { ($0.minutosTardanzaCorregido ?? $0.minutosTardanza ?? 0) > 0 }.count : nil
    }
    private var pendientes: [Solicitud] {
        viewModel.solicitudesPendientes.filter { $0.fechaLimite > Date() }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    encabezado
                    if let mensaje = error ?? viewModel.mensajeError {
                        VStack(alignment: .leading, spacing: 8) {
                            TempoErrorBanner(mensaje: mensaje)
                            Button("Volver a intentar") { Task { await cargarDia() } }
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    if viewModel.datosCargados && !viewModel.confirmadosPorServidor {
                        TempoInfoNote(texto: "Estás viendo datos guardados en el dispositivo; todavía no se han confirmado con el servidor.", icono: "wifi.slash", color: TempoColors.ambarTardanza)
                    }
                    if let negocio, !negocio.configuracionCompleta {
                        TempoActionTile(titulo: "Completar configuración", subtitulo: "Geozona y reglas de asistencia", icono: "gearshape", accion: onAbrirConfiguracion)
                    }
                    indicadores
                    alertaEntrada
                    asistenciaDia
                    resumenSolicitudes
                }
                .padding(20)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationBarHidden(true)
            .task(id: fecha) { await cargarDia() }
            .refreshable { await cargarDia() }
            .sheet(item: $turnoCorreccion) { turno in
                CorreccionSheet(turno: turno, asistencia: viewModel.asistencias.first { $0.id == turno.id }, negocioId: negocioId, adminId: adminId, tolerancia: negocio?.configuracion.toleranciaMinutos ?? 5)
            }
            .task {
                while !Task.isCancelled {
                    viewModel.recalcular()
                    try? await Task.sleep(for: .seconds(30))
                }
            }
        }
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Panel").font(TempoTypography.tituloGrande)
                Spacer()
                Button(action: onAbrirConfiguracion) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 29)).foregroundStyle(TempoColors.azulTempo)
                }.accessibilityLabel("Configuración del negocio")
            }
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(negocio?.nombre ?? "Tu negocio").font(TempoTypography.tituloSeccion)
                    Text("Administrador · Asistencia y turnos").font(TempoTypography.nota)
                        .foregroundStyle(TempoColors.textoSecundario)
                }
                Spacer()
                if viewModel.confirmadosPorServidor && !cargando && error == nil && viewModel.mensajeError == nil {
                    TempoBadge(texto: "En vivo", tipo: .exito, iconoSistema: "circle.fill")
                } else {
                    TempoBadge(texto: cargando ? "Cargando" : "Sin confirmar", tipo: .neutral)
                }
            }
            DatePicker("Fecha", selection: $fecha, displayedComponents: .date)
                .font(.subheadline.weight(.semibold))
                .environment(\.timeZone, calendario.timeZone)
                .padding(12).tempoPanel()
        }
    }

    private var indicadores: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            indicador("En turno ahora", enJornada, "person.2", TempoColors.verdePuntual)
            indicador("Tardanzas", tardanzas, "clock.badge.exclamationmark", TempoColors.ambarTardanza)
            indicador("Solicitudes pendientes", viewModel.solicitudesCargadas ? pendientes.count : nil, "arrow.left.arrow.right", TempoColors.violetaTempo)
            indicador("Empleados activos", negocio != nil && !cargando && error == nil ? empleados.filter { $0.estado == .activo }.count : nil, "person.2.fill", TempoColors.azulTempo)
        }
    }

    @ViewBuilder private var alertaEntrada: some View {
        if viewModel.datosCargados,
           let turno = viewModel.turnos.first(where: { viewModel.estadosDerivadosPorTurno[$0.id ?? ""] == .entradaPendiente }) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    TempoIconTile(icono: "exclamationmark.triangle.fill", color: TempoColors.ambarTardanza)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(nombre(turno.empleadoId)) no marcó entrada").font(.subheadline.bold())
                        Text("Turno: \(turno.tipoNombre) · \(turno.fechaInicio.formatted(date: .omitted, time: .shortened))")
                            .font(.caption).foregroundStyle(TempoColors.textoSecundario)
                    }
                    Spacer(minLength: 0)
                }
                Button { turnoCorreccion = turno } label: {
                    Label("Ver excepción", systemImage: "list.bullet.rectangle").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(10)
                        .background(TempoColors.tintAmbarSuave, in: RoundedRectangle(cornerRadius: 10))
                }
            }.padding(14).tempoPanel()
        }
    }

    private var asistenciaDia: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Asistencia del día").font(TempoTypography.tituloSeccion)
                Spacer()
                if viewModel.datosCargados {
                    TempoBadge(texto: "\(viewModel.turnos.count) turnos", tipo: .neutral)
                }
            }
            if cargando || (!viewModel.datosCargados && error == nil && viewModel.mensajeError == nil) {
                ProgressView("Cargando asistencia…").frame(maxWidth: .infinity).padding()
            } else if viewModel.datosCargados && viewModel.turnos.isEmpty {
                TempoInfoNote(texto: "No hay turnos publicados para esta fecha.", icono: "calendar")
            } else if viewModel.datosCargados {
                ForEach(viewModel.turnos) { turno in
                    filaAsistencia(turno)
                }
            }
        }
    }

    private func filaAsistencia(_ turno: Turno) -> some View {
        let asistencia = viewModel.asistencias.first { $0.id == turno.id }
        let derivado = viewModel.estadosDerivadosPorTurno[turno.id ?? ""]
        let minutos = asistencia?.minutosTardanzaCorregido ?? asistencia?.minutosTardanza ?? 0
        let (estadoTexto, tipo) = estadoFila(derivado, minutos: minutos, asistencia: asistencia)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                TempoAvatar(nombre: nombre(turno.empleadoId), tamaño: 40, negocioId: negocioId, empleadoId: turno.empleadoId)
                VStack(alignment: .leading, spacing: 3) {
                    Text(nombre(turno.empleadoId)).font(.subheadline.bold())
                    Text(turno.tipoNombre + " · " + turno.fechaInicio.formatted(date: .omitted, time: .shortened))
                        .font(.caption).foregroundStyle(TempoColors.textoSecundario)
                }
                Spacer(minLength: 0)
                TempoBadge(texto: estadoTexto, tipo: tipo)
            }
            if let entrada = asistencia?.marcaciones.entrada {
                Text("Entrada: \(entrada.horaEfectiva.formatted(date: .omitted, time: .shortened))").font(.caption)
                if entrada.metodo == .manual { TempoBadge(texto: "Marcación manual", tipo: .advertencia) }
                if !entrada.registradoOffline, let recepcion = entrada.fechaRecepcionServidor,
                   abs(recepcion.timeIntervalSince(entrada.fechaHoraDispositivo)) > 120 {
                    TempoBadge(texto: "Revisar hora del dispositivo", tipo: .advertencia)
                }
            }
            if turno.fechaInicio <= Date() {
                Button("Corregir asistencia") { turnoCorreccion = turno }.font(.caption.weight(.semibold))
            }
        }.padding(14).tempoPanel()
    }

    private func estadoFila(_ derivado: EstadoDerivadoAsistencia?, minutos: Int, asistencia: Asistencia?) -> (String, TipoBadge) {
        if derivado == .entradaPendiente { return ("Sin entrada", .advertencia) }
        if derivado == .salidaPendiente { return ("Sin salida", .advertencia) }
        if minutos > 0 { return ("Tardanza \(minutos) min", .advertencia) }
        switch asistencia?.estado {
        case .completa: return ("Completa", .exito)
        case .enDescanso: return ("Descanso", .exito)
        case .enCurso: return ("En turno", .exito)
        default: return ("Sin marcar", .neutral)
        }
    }

    private var resumenSolicitudes: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Solicitudes pendientes").font(TempoTypography.subtitulo)
                Spacer()
                Button("Ver todas", action: onAbrirSolicitudes).font(.caption.weight(.semibold))
            }
            if let error = viewModel.errorSolicitudes {
                TempoErrorBanner(mensaje: error)
            } else if !viewModel.solicitudesCargadas {
                ProgressView()
            } else if pendientes.isEmpty {
                TempoInfoNote(texto: "No hay solicitudes pendientes de aprobación.", icono: "checkmark.circle")
            } else {
                ForEach(Array(pendientes.prefix(3))) { solicitud in
                    VStack(alignment: .leading, spacing: 10) {
                        TempoBadge(texto: solicitud.tipo == .cobertura ? "Cobertura" : "Intercambio", tipo: .info)
                        Text(nombre(solicitud.solicitanteId) + " → " + nombre(solicitud.companeroId))
                            .font(.subheadline.weight(.semibold))
                        Text(solicitud.motivoTexto).font(.caption).foregroundStyle(TempoColors.textoSecundario).lineLimit(2)
                        TempoButton(titulo: "Revisar solicitud", estilo: .secundario, iconoSistema: "arrow.right", accion: onAbrirSolicitudes)
                    }.padding(14).tempoPanel()
                }
            }
        }
    }

    private func indicador(_ titulo: String, _ valor: Int?, _ icono: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            TempoIconTile(icono: icono, color: color)
            Text(valor.map { String($0) } ?? "—").font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit()
            Text(titulo).font(TempoTypography.nota).foregroundStyle(TempoColors.textoSecundario)
        }.padding(14).frame(maxWidth: .infinity, minHeight: 115, alignment: .leading).tempoPanel()
    }

    private func nombre(_ id: String) -> String {
        empleados.first(where: { $0.id == id })?.nombre ?? "Colaborador"
    }

    private func cargarDia() async {
        cargando = true; error = nil
        defer { cargando = false }
        do {
            let n = try await NegocioRepository().obtenerNegocio(negocioId: negocioId)
            let lista = try await EmpleadoRepository(negocioId: negocioId).listarEmpleados()
            try Task.checkCancellation()
            negocio = n; empleados = lista
            let desde = calendario.startOfDay(for: fecha)
            guard let hasta = calendario.date(byAdding: .day, value: 1, to: desde) else { return }
            viewModel.observarDia(desde: desde, hasta: hasta, toleranciaMinutos: n?.configuracion.toleranciaMinutos ?? 5)
            viewModel.observarSolicitudes(adminId: adminId)
        } catch is CancellationError {
            return
        } catch { self.error = FirebaseMensaje.explicar(error, accion: "Cargar panel") }
    }
}
