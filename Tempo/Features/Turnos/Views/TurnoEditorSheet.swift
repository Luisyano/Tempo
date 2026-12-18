import SwiftUI

struct TurnoEditorSheet: View {
    let negocio: Negocio
    let negocioId: String
    let adminId: String
    let empleados: [Empleado]
    let turno: Turno?
    @Environment(\.dismiss) private var dismiss
    @State private var empleadoId = ""
    @State private var tipoId = ""
    @State private var inicio = Date().addingTimeInterval(3600)
    @State private var duracion = 6.0
    @State private var guardando = false
    @State private var error: String?
    private var zona: TimeZone { TimeZone(identifier: negocio.zonaHoraria) ?? .current }
    private var empleadoElegido: Empleado? { empleados.first(where: { $0.id == empleadoId && $0.estado == .activo }) }
    private var tipoElegido: TipoTurno? { negocio.tiposTurno.first(where: { $0.id == tipoId }) }
    private var tiposActivos: [TipoTurno] { negocio.tiposTurno.filter(\.activo) }
    private var valido: Bool { empleadoElegido != nil && tipoElegido != nil && inicio > Date() && duracion > 0 && duracion <= 24 }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(turno == nil ? "Crear turno" : "Editar turno").font(TempoTypography.tituloGrande)
                        Text("Asigna un horario y revisa las condiciones antes de publicar.")
                            .font(.subheadline).foregroundStyle(TempoColors.textoSecundario)
                    }
                    empleadoCard
                    tiposCard
                    horarioCard
                    TempoInfoNote(texto: "Se comprobarán solapamientos, disponibilidad, ausencias y descanso mínimo al guardar.", icono: "checkmark.shield")
                    if inicio <= Date() { TempoInfoNote(texto: "El turno debe comenzar en el futuro.", icono: "clock", color: TempoColors.ambarTardanza) }
                    if let error { TempoErrorBanner(mensaje: error) }
                    TempoButton(titulo: guardando ? "Validando y guardando…" : turno == nil ? "Guardar borrador" : "Guardar cambios", iconoSistema: "checkmark.circle") { guardar() }
                        .disabled(!valido || guardando).opacity(valido && !guardando ? 1 : 0.6)
                }.padding(20)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationTitle("Turno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Cerrar") { dismiss() }.disabled(guardando) }
            .interactiveDismissDisabled(guardando)
            .onAppear {
                if let turno {
                    empleadoId = turno.empleadoId; tipoId = turno.tipoTurnoId; inicio = turno.fechaInicio; duracion = turno.duracionHoras
                } else if empleados.filter({ $0.estado == .activo }).count == 1 {
                    empleadoId = empleados.first(where: { $0.estado == .activo })?.id ?? ""
                }
            }
        }
        .environment(\.timeZone, zona)
    }

    private var empleadoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Colaborador").font(TempoTypography.subtitulo)
            if let empleadoElegido {
                HStack {
                    TempoAvatar(nombre: empleadoElegido.nombre, tamaño: 44)
                    VStack(alignment: .leading) {
                        Text(empleadoElegido.nombre).font(.subheadline.bold())
                        Text(empleadoElegido.cargo).font(.caption).foregroundStyle(TempoColors.textoSecundario)
                    }
                    Spacer()
                    TempoBadge(texto: "Activo", tipo: .exito)
                }
            }
            Picker("Empleado", selection: $empleadoId) {
                Text("Seleccionar colaborador").tag("")
                ForEach(empleados.filter { $0.estado == .activo }) { emp in Text(emp.nombre).tag(emp.id ?? "") }
            }.pickerStyle(.menu)
        }.padding(16).tempoPanel()
    }

    private var tiposCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Horario de turno").font(TempoTypography.subtitulo)
            if tiposActivos.isEmpty { TempoInfoNote(texto: "Configura primero los tipos de turno en Más.", color: TempoColors.ambarTardanza) }
            ForEach(tiposActivos) { tipo in
                Button {
                    tipoId = tipo.id
                    duracion = tipo.duracionHoras
                    aplicarHora(tipo.horaInicio)
                } label: {
                    HStack(spacing: 10) {
                        TempoIconTile(icono: "clock", color: Color(hex: tipo.colorHex))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tipo.nombre).font(.subheadline.weight(.semibold)).foregroundStyle(TempoColors.textoPrincipal)
                            Text("\(tipo.horaInicio) · \(tipo.duracionHoras, specifier: "%.1f") h")
                                .font(.caption).foregroundStyle(TempoColors.textoSecundario)
                        }
                        Spacer()
                        Image(systemName: tipoId == tipo.id ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(tipoId == tipo.id ? TempoColors.azulTempo : TempoColors.textoApagado)
                    }.padding(10)
                    .background(tipoId == tipo.id ? TempoColors.tintAzulSuave : TempoColors.fondo, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain)
            }
        }.padding(16).tempoPanel()
    }

    private var horarioCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Fecha y duración").font(TempoTypography.subtitulo)
            DatePicker("Inicio", selection: $inicio)
            Divider()
            Stepper("Duración: \(duracion, specifier: "%.1f") h", value: $duracion, in: 0.5...24, step: 0.5)
            LabeledContent("Fin del turno") {
                Text(inicio.addingTimeInterval(duracion * 3600), format: .dateTime.day().month().hour().minute())
                    .font(.subheadline.weight(.semibold))
            }
        }.padding(16).tempoPanel()
    }

    private func aplicarHora(_ hora: String) {
        let partes = hora.split(separator: ":")
        guard partes.count == 2, let h = Int(partes[0]), let m = Int(partes[1]), (0...23).contains(h), (0...59).contains(m) else { return }
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = zona
        if let fecha = calendario.date(bySettingHour: h, minute: m, second: 0, of: inicio) {
            inicio = turno == nil && fecha <= Date() ? calendario.date(byAdding: .day, value: 1, to: fecha) ?? fecha : fecha
        }
    }

    private func guardar() {
        guard valido, !guardando, let emp = empleadoElegido, let tipo = tipoElegido else { return }
        guardando = true
        error = nil
        Task {
            defer { guardando = false }
            do {
                let t = Turno(id: turno?.id, negocioId: negocioId, empleadoId: empleadoId, tipoTurnoId: tipoId, tipoNombre: tipo.nombre, fechaInicio: inicio, duracionHoras: duracion, fechaFin: inicio.addingTimeInterval(duracion * 3600), estado: turno?.estado ?? .borrador, version: turno?.version ?? 1, creadoPor: turno?.creadoPor ?? adminId, fechaPublicacion: turno?.fechaPublicacion, updatedAt: Date())
                let repo = TurnoRepository(negocioId: negocioId)
                if turno == nil { _ = try await repo.crearTurno(t, empleado: emp, negocio: negocio, usuarioId: adminId) }
                else { try await repo.editarTurno(t, empleado: emp, negocio: negocio, usuarioId: adminId) }
                dismiss()
            } catch { self.error = FirebaseMensaje.explicar(error, accion: "Guardar turno") }
        }
    }
}
