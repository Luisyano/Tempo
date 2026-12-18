import SwiftUI

struct MisTurnosView: View {
    let empleadoId: String
    @StateObject private var viewModel: TurnosViewModel
    init(negocioId: String, empleadoId: String) {
        self.empleadoId = empleadoId
        _viewModel = StateObject(wrappedValue: TurnosViewModel(negocioId: negocioId))
    }
    @State private var fechaSeleccionada = Date()
    @State private var filtroSeleccionado = "Todos"
    @State private var verCompaneros = false
    @State private var detalle: Turno?
    
    private let filtros = ["Todos", "Mañana", "Tarde", "Noche"]
    
    // Turnos publicados del negocio
    private var turnosVisibles: [Turno] {
        viewModel.turnos.filter {
            (verCompaneros || $0.empleadoId == empleadoId) &&
            (filtroSeleccionado == "Todos" || $0.tipoNombre.localizedCaseInsensitiveContains(filtroSeleccionado))
        }.sorted { $0.fechaInicio < $1.fechaInicio }
    }
    private func cargarSemana() {
        var calendario = Calendar.current
        calendario.firstWeekday = 2
        guard let semana = calendario.dateInterval(of: .weekOfYear, for: fechaSeleccionada) else { return }
        viewModel.observarRango(desde: semana.start, hasta: semana.end, soloPublicados: true)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Header
                    HStack {
                        Text("Mis Turnos")
                            .font(TempoTypography.tituloGrande)
                        Spacer()
                        Menu {
                            Button("Semana anterior") { fechaSeleccionada = Calendar.current.date(byAdding: .day, value: -7, to: fechaSeleccionada) ?? fechaSeleccionada }
                            Button("Semana siguiente") { fechaSeleccionada = Calendar.current.date(byAdding: .day, value: 7, to: fechaSeleccionada) ?? fechaSeleccionada }
                            Button("Hoy") { fechaSeleccionada = Date() }
                        } label: {
                            HStack(spacing: 4) {
                                Text(fechaSeleccionada.formatted(.dateTime.month(.wide).year()))
                                Image(systemName: "chevron.down")
                            }
                            .font(TempoTypography.etiquetaPequena.weight(.semibold))
                            .foregroundStyle(TempoColors.azulTempo)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(TempoColors.tintAzulSuave)
                            .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    // Week Strip
                    WeekStripView(fechaSeleccionada: $fechaSeleccionada, diasConTurnos: turnosVisibles.map(\.fechaInicio))
                        .padding(.horizontal, 20)
                    
                    // Toggle de Compañeros
                    Toggle(isOn: $verCompaneros) {
                        HStack {
                            Image(systemName: "person.2.fill")
                                .foregroundStyle(TempoColors.azulTempo)
                            Text("Ver turnos de compañeros")
                                .font(TempoTypography.cuerpoSecundario.weight(.semibold))
                        }
                    }
                    .tint(TempoColors.azulTempo)
                    .padding(12)
                    .background(TempoColors.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 20)
                    
                    // Filtros
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filtros, id: \.self) { filtro in
                                Button {
                                    filtroSeleccionado = filtro
                                } label: {
                                    Text(filtro)
                                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                        .foregroundStyle(filtroSeleccionado == filtro ? .white : TempoColors.textoSecundario)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(filtroSeleccionado == filtro ? TempoColors.azulTempo : TempoColors.tarjeta)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    
                    // Lista de Turnos
                    VStack(spacing: 12) {
                        if let error = viewModel.mensajeError { Text(error).foregroundStyle(.red) }
                        if turnosVisibles.isEmpty { Text("No hay turnos en esta semana.").foregroundStyle(TempoColors.textoSecundario) }
                        ForEach(turnosVisibles) { turno in
                            // TurnoCard que ya creamos en Core
                            VStack(alignment: .leading) {
                                Button { detalle = turno } label: { TurnoCard(turno: turno) }.buttonStyle(.plain)
                                Text(turno.empleadoId == empleadoId ? "Mi turno" : "Turno de compañero").font(TempoTypography.nota).foregroundStyle(TempoColors.textoSecundario)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 10)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationBarHidden(true)
            .onAppear { cargarSemana() }
            .onChange(of: fechaSeleccionada) { _, _ in cargarSemana() }
            .onDisappear { viewModel.detenerEscucha() }
            .sheet(item: $detalle) { turno in TurnoDetalleView(turno: turno, empleado: turno.empleadoId == empleadoId ? "Mi turno" : "Compañero") }
        }
    }
}