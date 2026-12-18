import SwiftUI

struct EmpleadosListView: View {
    @EnvironmentObject var appContainer: AppContainer
    @StateObject private var viewModel: EmpleadosViewModel
    let negocioId: String
    let adminId: String
    var esAltaInicial: Bool
    var onContinuarInicial: () -> Void
    @State private var altaInicialConfirmada = false
    @State private var mostrarAlta = false
    @State private var empleadoACambiar: Empleado?
    @State private var nombreNegocio = ""
    @State private var seleccionado: Empleado?
    init(negocioId: String, adminId: String, esAltaInicial: Bool = false, onContinuarInicial: @escaping () -> Void = {}) {
        self.negocioId = negocioId
        self.adminId = adminId
        self.esAltaInicial = esAltaInicial
        self.onContinuarInicial = onContinuarInicial
        _viewModel = StateObject(wrappedValue: EmpleadosViewModel(negocioId: negocioId))
    }
    private var empleadosFiltrados: [Empleado] {
        viewModel.empleados.filter { emp in
            (busqueda.trimmed.isEmpty || emp.nombre.localizedCaseInsensitiveContains(busqueda) || emp.cargo.localizedCaseInsensitiveContains(busqueda)) &&
            (filtroSeleccionado == "Todos" || (filtroSeleccionado == "Activos" && emp.estado == .activo) || (filtroSeleccionado == "Inactivos" && emp.estado == .inactivo))
        }
    }
    @State private var busqueda = ""
    @State private var filtroSeleccionado = "Todos"
    
    private let filtros = ["Todos", "Activos", "Inactivos"]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // 1. Header y Subtítulo
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Equipo")
                                .font(TempoTypography.tituloGrande)
                            TempoBadge(texto: "\(viewModel.empleados.count) colaboradores", tipo: .info)
                            Spacer()
                            Button(action: { Task { await viewModel.cargarEmpleados() } }) {
                                Image(systemName: "arrow.clockwise")
                                    .foregroundStyle(TempoColors.textoSecundario)
                            }
                        }
                        HStack(spacing: 4) {
                            Image(systemName: "storefront")
                                .foregroundStyle(TempoColors.azulTempo)
                            Text(nombreNegocio.isEmpty ? "Equipo del negocio" : nombreNegocio)
                                .font(TempoTypography.etiquetaPequena)
                                .foregroundStyle(TempoColors.textoSecundario)
                        }
                    }
                    .padding(.horizontal, 20)

                    if esAltaInicial {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("PASO 4 DE 5").font(.caption.weight(.bold)).foregroundStyle(TempoColors.azulTempo)
                            ProgressView(value: 4, total: 5).tint(TempoColors.azulTempo)
                            Text("Crea tu primer empleado").font(TempoTypography.tituloSeccion)
                            Text("Podrá consultar sus turnos y marcar asistencia desde su iPhone.").font(.subheadline).foregroundStyle(TempoColors.textoSecundario)
                            TempoButton(titulo: "Crear colaborador", iconoSistema: "person.badge.plus") { mostrarAlta = true }
                            Button("Omitir por ahora", action: onContinuarInicial).font(.subheadline)
                        }.padding(16).tempoPanel().padding(.horizontal, 20)
                    }
                    // 2. Buscador
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(TempoColors.textoApagado)
                        TextField("Buscar por nombre o cargo...", text: $busqueda)
                            .font(TempoTypography.cuerpoSecundario)
                        if !busqueda.isEmpty {
                            Button(action: { busqueda = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(TempoColors.textoApagado)
                            }
                        }
                    }
                    .padding(12)
                    .background(TempoColors.fondo)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 20)

                    // 3. Filtros
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filtros, id: \.self) { filtro in
                                Button(action: { filtroSeleccionado = filtro }) {
                                    HStack(spacing: 4) {
                                        if filtro == "En turno" {
                                            Circle().fill(TempoColors.verdePuntual).frame(width: 6, height: 6)
                                        } else if filtro == "Vacaciones" {
                                            Circle().fill(TempoColors.violetaTempo).frame(width: 6, height: 6)
                                        }
                                        Text(filtro)
                                    }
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

                    // 4. Lista de Empleados
                    VStack(spacing: 12) {
                        if viewModel.estaCargando { ProgressView() }
                        if let mensaje = viewModel.mensajeError { TempoErrorBanner(mensaje: mensaje) }
                        if let mensaje = viewModel.mensajeExito { TempoInfoNote(texto: mensaje, icono: "checkmark.circle.fill", color: TempoColors.verdePuntual) }
                        if empleadosFiltrados.isEmpty && !viewModel.estaCargando { Text("No hay colaboradores para este filtro.").foregroundStyle(TempoColors.textoSecundario) }
                        ForEach(empleadosFiltrados) { emp in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    TempoAvatar(nombre: emp.nombre, tamaño: 44, negocioId: negocioId, empleadoId: emp.id)
                                    VStack(alignment: .leading) {
                                        Text(emp.nombre).font(TempoTypography.subtitulo)
                                        Text(emp.cargo).font(TempoTypography.nota).foregroundStyle(TempoColors.textoSecundario)
                                    }
                                    Spacer()
                                    TempoBadge(texto: emp.estado == .activo ? "Activo" : "Inactivo", tipo: emp.estado == .activo ? .exito : .neutral)
                                }
                                Text(emp.telefono).font(TempoTypography.nota).foregroundStyle(TempoColors.textoSecundario)
                                Button("Ver ficha") { seleccionado = emp }.font(.caption.weight(.semibold))
                                if emp.id != nil {
                                    Button(emp.estado == .activo ? "Inactivar empleado" : "Reactivar empleado", role: emp.estado == .activo ? .destructive : nil) {
                                        empleadoACambiar = emp
                                    }
                                    .font(TempoTypography.nota)
                                    .disabled(viewModel.estaCargando)
                                }
                            }
                            .padding(14)
                            .background(TempoColors.tarjeta)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding(.horizontal, 20)

                    // 5. Botón Nuevo Empleado
                    if !esAltaInicial {
                        TempoButton(titulo: "Nuevo empleado", estilo: .primarioGradiente, iconoSistema: "person.badge.plus") { mostrarAlta = true }
                            .padding(.horizontal, 20)
                    }

                    // 6. Banner de Privacidad
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "lock.fill").foregroundStyle(TempoColors.azulTempo)
                        Text("Edad, correos y datos sensibles están resguardados en **EmpleadoPrivado**.")
                            .font(TempoTypography.etiquetaPequena)
                            .foregroundStyle(TempoColors.textoSecundario)
                    }
                    .padding(16)
                    .background(TempoColors.fondo)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
                .padding(.vertical, 16)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationBarHidden(true)
            .task {
                await viewModel.cargarEmpleados()
                nombreNegocio = (try? await NegocioRepository().obtenerNegocio(negocioId: negocioId))?.nombre ?? ""
            }
            .refreshable { await viewModel.cargarEmpleados() }
            .sheet(item: $seleccionado) { emp in EmpleadoDetalleView(negocioId: negocioId, adminId: adminId, empleado: emp) }
            .sheet(isPresented: $mostrarAlta, onDismiss: {
                Task { await viewModel.cargarEmpleados() }
                if altaInicialConfirmada {
                    altaInicialConfirmada = false
                    onContinuarInicial()
                }
            }) {
                EmpleadoFormView(viewModel: viewModel, adminId: adminId, onAltaConfirmada: {
                    if esAltaInicial { altaInicialConfirmada = true }
                })
            }
            .confirmationDialog(
                empleadoACambiar?.estado == .activo ? "¿Inactivar colaborador?" : "¿Reactivar colaborador?",
                isPresented: Binding(get: { empleadoACambiar != nil }, set: { if !$0 { empleadoACambiar = nil } }),
                presenting: empleadoACambiar
            ) { empleado in
                Button(empleado.estado == .activo ? "Inactivar" : "Reactivar", role: empleado.estado == .activo ? .destructive : nil) {
                    if let id = empleado.id {
                        let destino: EstadoCuenta = empleado.estado == .activo ? .inactivo : .activo
                        Task { await viewModel.cambiarEstado(empleadoId: id, adminId: adminId, estado: destino) }
                    }
                    empleadoACambiar = nil
                }
                Button("Cancelar", role: .cancel) { empleadoACambiar = nil }
            } message: { empleado in
                Text(empleado.estado == .activo ? "Se bloqueará su acceso y sus turnos futuros quedarán por reasignar. Se conserva el historial." : "Recuperará el acceso. Los turnos por reasignar no se restauran automáticamente.")
            }
        }
    }
}
