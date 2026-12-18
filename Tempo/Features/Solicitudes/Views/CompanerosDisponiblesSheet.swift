import SwiftUI

struct CompanerosDisponiblesSheet: View {
    let negocioId: String
    let empleadoId: String
    let tipo: TipoSolicitud
    let turnosElegibles: [Turno]
    let turnosCargados: Bool
    @Binding var seleccionado: ResumenEmpleadoSolicitud?
    @Environment(\.dismiss) private var dismiss
    @State private var buscar = ""
    @State private var directorio: DirectorioSolicitudes?
    @State private var cargando = true
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("Buscar compañero", text: $buscar).textFieldStyle(.roundedBorder)
                    TempoInfoNote(texto: "Elige un colaborador activo. La disponibilidad y los conflictos se validan al aprobar.")
                    contenido
                }.padding(20)
            }
            .background(TempoColors.fondo)
            .navigationTitle("Compañeros")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { Task { await cargar() } } label: {
                        Label("Actualizar", systemImage: "arrow.clockwise")
                    }.disabled(cargando)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task { await cargar() }
        }
    }

    @ViewBuilder private var contenido: some View {
        if cargando {
            ProgressView("Cargando compañeros…")
                .frame(maxWidth: .infinity).padding(16)
        } else if let error {
            TempoInfoNote(texto: error, icono: "exclamationmark.triangle", color: TempoColors.rojoError)
            Button("Reintentar") { Task { await cargar() } }
        } else if let directorio {
            let todos = directorio.activos(excluyendo: empleadoId)
            let visibles = directorio.activos(excluyendo: empleadoId, busqueda: buscar)
            if directorio.fichasIncompatibles > 0 {
                TempoInfoNote(texto: "Hay \(directorio.fichasIncompatibles) ficha(s) incompletas. Pide al administrador revisar los datos del equipo.", icono: "exclamationmark.triangle", color: TempoColors.ambarTardanza)
            }
            if todos.isEmpty {
                TempoInfoNote(texto: "No hay otros colaboradores activos con ficha válida en este negocio. Pide al administrador revisar Equipo.", icono: "person.2")
            } else if visibles.isEmpty {
                TempoInfoNote(texto: "No se encontraron compañeros con esa búsqueda.", icono: "magnifyingglass")
            } else {
                ForEach(visibles) { empleado in
                    fila(empleado)
                }
            }
        }
    }

    private func fila(_ empleado: ResumenEmpleadoSolicitud) -> some View {
        let cantidad = turnosElegibles.filter { $0.empleadoId == empleado.id }.count
        return Button {
            seleccionado = empleado
            dismiss()
        } label: {
            HStack {
                TempoAvatar(nombre: empleado.nombre, tamaño: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text(empleado.nombre).font(.headline)
                    if !empleado.cargo.isEmpty {
                        Text(empleado.cargo).font(.caption).foregroundStyle(TempoColors.textoSecundario)
                    }
                    if tipo == .intercambio && turnosCargados {
                        Text(cantidad == 0 ? "Sin turnos elegibles" : "\(cantidad) turno(s) elegible(s)")
                            .font(.caption)
                            .foregroundStyle(cantidad == 0 ? TempoColors.ambarTardanza : TempoColors.textoSecundario)
                    }
                }
                Spacer()
                Image(systemName: seleccionado?.id == empleado.id ? "checkmark.circle.fill" : "chevron.right")
                    .foregroundStyle(TempoColors.azulTempo)
            }.padding(14).tempoPanel()
        }.buttonStyle(.plain)
    }

    @MainActor private func cargar() async {
        cargando = true
        error = nil
        defer { cargando = false }
        do {
            let resultado = try await EmpleadoRepository(negocioId: negocioId).listarDirectorioSolicitudes()
            try Task.checkCancellation()
            directorio = resultado
            // Si se volvió inactivo o desapareció, deja de ser una selección válida.
            if let elegido = seleccionado,
               !resultado.activos(excluyendo: empleadoId).contains(where: { $0.id == elegido.id }) {
                seleccionado = nil
            }
        } catch is CancellationError {
            return
        } catch {
            directorio = nil
            self.error = "No se pudieron cargar los compañeros. " + FirebaseMensaje.explicar(error, accion: "Consultar directorio de compañeros")
        }
    }
}
