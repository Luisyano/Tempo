import SwiftUI
import FirebaseFirestore

struct ExcepcionesView: View {
    let negocioId: String
    let empleadoId: String

    @Environment(\.dismiss) private var dismiss
    @State private var incidencias: [Incidencia] = []
    @State private var asistencias: [Asistencia] = []
    @State private var error: String?
    @State private var filtro = "Todas"

    private let filtros = ["Todas", "Manuales", "Corregidas", "Rechazadas"]

    // Identificador estable por asistencia y tipo de marcación.
    private struct MarcacionVisible: Identifiable {
        let id: String
        let marcacion: Marcacion
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                contenido
            }
            .background(TempoColors.fondo)
            .navigationTitle("Excepciones")
            .toolbar {
                Button("Cerrar") {
                    dismiss()
                }
            }
            .task {
                await cargarDatos()
            }
        }
    }

    private var contenido: some View {
        VStack(alignment: .leading, spacing: 12) {
            encabezado
            selectorFiltro
            listaIncidencias
            listaMarcaciones
            mensajes
        }
        .padding(20)
    }

    private var encabezado: some View {
        Text("Marcaciones manuales e incidencias")
            .foregroundStyle(TempoColors.textoSecundario)
    }

    private var selectorFiltro: some View {
        Picker("Filtro", selection: $filtro) {
            ForEach(filtros, id: \.self) { opcion in
                Text(opcion).tag(opcion)
            }
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    private var listaIncidencias: some View {
        if filtro == "Todas" || filtro == "Rechazadas" {
            ForEach(incidencias) { incidencia in
                tarjetaIncidencia(incidencia)
            }
        }
    }

    private var listaMarcaciones: some View {
        ForEach(marcacionesVisibles) { item in
            tarjetaMarcacion(item.marcacion)
        }
    }

    @ViewBuilder
    private var mensajes: some View {
        if let error {
            TempoInfoNote(
                texto: error,
                color: TempoColors.rojoError
            )
        }

        TempoInfoNote(
            texto: "Los registros originales se conservan para el control de asistencia.",
            icono: "shield"
        )
    }

    // Las operaciones con datos quedan fuera del ViewBuilder.
    private var marcacionesVisibles: [MarcacionVisible] {
        var resultado: [MarcacionVisible] = []

        for (indice, asistencia) in asistencias.enumerated() {
            let jornada = asistencia.marcaciones
            let elementos: [(String, Marcacion?)] = [
                ("entrada", jornada.entrada),
                ("inicioDescanso", jornada.inicioDescanso),
                ("finDescanso", jornada.finDescanso),
                ("salida", jornada.salida)
            ]

            let idAsistencia = asistencia.id ?? "local-\(indice)"

            for (tipo, marcacion) in elementos {
                guard let marcacion, cumpleFiltro(marcacion) else {
                    continue
                }

                let item = MarcacionVisible(
                    id: "\(idAsistencia)-\(tipo)",
                    marcacion: marcacion
                )
                resultado.append(item)
            }
        }

        return resultado
    }

    private func cumpleFiltro(_ marcacion: Marcacion) -> Bool {
        let esManual = marcacion.metodo == .manual
        let esCorregida = marcacion.correccion != nil

        switch filtro {
        case "Todas":
            return esManual || esCorregida
        case "Manuales":
            return esManual
        case "Corregidas":
            return esCorregida
        default:
            return false
        }
    }

    private func tarjetaIncidencia(_ incidencia: Incidencia) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            TempoBadge(texto: "Incidencia", tipo: .error)
            Text(incidencia.fecha.formatted())
                .font(.headline)
            Text(incidencia.motivoRechazo)
                .font(.footnote)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempoPanel()
    }

    private func tarjetaMarcacion(_ marcacion: Marcacion) -> some View {
        let titulo = marcacion.correccion == nil ? "Manual" : "Corregida"
        let motivo = marcacion.correccion?.motivo
            ?? marcacion.motivoManual
            ?? "Sin motivo disponible"

        return VStack(alignment: .leading, spacing: 6) {
            TempoBadge(texto: titulo, tipo: .advertencia)
            Text(marcacion.horaEfectiva.formatted())
                .font(.headline)
            Text(motivo)
                .font(.footnote)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempoPanel()
    }

    @MainActor
    private func cargarDatos() async {
        error = nil

        do {
            let consultaAsistencias = FirestorePaths
                .asistencias(negocioId: negocioId)
                .whereField("empleadoId", isEqualTo: empleadoId)

            let snapshotAsistencias = try await consultaAsistencias.getDocuments()

            asistencias = try snapshotAsistencias.documents.map { documento in
                try documento.data(as: Asistencia.self)
            }

            let consultaIncidencias = FirestorePaths
                .incidencias(negocioId: negocioId)
                .whereField("empleadoId", isEqualTo: empleadoId)

            let snapshotIncidencias = try await consultaIncidencias.getDocuments()

            let registros: [Incidencia] = try snapshotIncidencias.documents.map { documento in
                try documento.data(as: Incidencia.self)
            }

            incidencias = registros.sorted { izquierda, derecha in
                izquierda.fecha > derecha.fecha
            }
        } catch {
            self.error = FirebaseMensaje.explicar(error)
        }
    }
}
