import SwiftUI

struct FeriadosView: View {
    let negocioId: String
    let adminId: String
    let zonaHoraria: TimeZone
    @Environment(\.dismiss) private var dismiss
    @State private var items: [Feriado] = []
    @State private var nombre = ""
    @State private var fecha = Date()
    @State private var doble = true
    @State private var error: String?
    @State private var confirmacion: String?
    @State private var cargando = false
    @State private var listaCargada = false
    @State private var candidatoEliminar: Feriado?
    @State private var confirmarEliminar = false
    @State private var feriadoEstimacion = ""
    @State private var horas = ""
    @State private var tarifa = ""

    var body: some View {
        NavigationStack {
            Form {
                lista
                formulario
                estimacion
                if let error { Text(error).foregroundStyle(.red) }
                if let confirmacion { Text(confirmacion).foregroundStyle(TempoColors.textoSecundario) }
                if cargando { ProgressView() }
            }
            .navigationTitle("Días feriados")
            .toolbar { Button("Cerrar") { dismiss() }.disabled(cargando) }
            .environment(\.timeZone, zonaHoraria)
            .interactiveDismissDisabled(cargando)
            .task { await recargar() }
            .alert("Eliminar feriado", isPresented: $confirmarEliminar, presenting: candidatoEliminar) { feriado in
                Button("Cancelar", role: .cancel) { candidatoEliminar = nil }
                Button("Eliminar", role: .destructive) { Task { await eliminar(feriado) } }
            } message: { feriado in
                Text("¿Eliminar \(feriado.nombre) del \(feriado.fecha)? No se borrarán los turnos ni las asistencias. Se conservará una entrada de auditoría.")
            }
        }
    }

    private var lista: some View {
        Section("Feriados configurados") {
            if items.isEmpty && listaCargada && !cargando { Text("Sin feriados registrados.") }
            ForEach(items) { f in
                VStack(alignment: .leading, spacing: 7) {
                    Text(f.nombre).font(.headline)
                    Text(f.fecha).font(.caption)
                    TempoBadge(texto: f.pagoDoble ? "Pago doble: Sí" : "Pago doble: No", tipo: f.pagoDoble ? .feriado : .neutral)
                    Button(role: .destructive) {
                        candidatoEliminar = f
                        confirmarEliminar = true
                    } label: {
                        Label("Eliminar feriado", systemImage: "trash")
                            .font(.subheadline)
                    }
                    .buttonStyle(.borderless)
                    .disabled(cargando || f.id == nil)
                }
            }
            if !listaCargada && !cargando {
                Button("Volver a cargar") { Task { await recargar() } }
            }
        }
    }

    private var formulario: some View {
        Section("Agregar feriado") {
            TextField("Nombre", text: $nombre)
            DatePicker("Fecha", selection: $fecha, displayedComponents: .date)
            Toggle("Pago doble", isOn: $doble)
            TempoButton(titulo: "Agregar feriado", iconoSistema: "plus") {
                Task { await agregar() }
            }
            .disabled(nombre.trimmed.isEmpty || cargando || !listaCargada ||
                      items.contains { $0.fecha == Dates.claveDia(fecha, en: zonaHoraria) })
        }
    }

    private var estimacion: some View {
        Section {
            if !items.isEmpty {
                Picker("Feriado", selection: $feriadoEstimacion) {
                    Text("Seleccionar").tag("")
                    ForEach(items) { f in
                        if let id = f.id { Text("\(f.nombre) · \(f.fecha)").tag(id) }
                    }
                }
                TextField("Horas trabajadas (p. ej. 6)", text: $horas).keyboardType(.decimalPad)
                TextField("Tarifa por hora (S/)", text: $tarifa).keyboardType(.decimalPad)
                if let feriado = items.first(where: { $0.id == feriadoEstimacion }),
                   let h = decimal(horas), let t = decimal(tarifa),
                   let total = feriado.estimarPago(horas: h, tarifaHora: t) {
                    LabeledContent("Multiplicador", value: feriado.pagoDoble ? "×2" : "×1")
                    LabeledContent {
                        Text(total.formatted(.currency(code: "PEN"))).font(.headline)
                    } label: { Text("Importe estimado") }
                } else if !horas.isEmpty || !tarifa.isEmpty {
                    Text("Selecciona el feriado e ingresa horas (0 a 24, mayor que 0) y tarifa positiva.")
                        .font(.footnote)
                        .foregroundStyle(TempoColors.textoSecundario)
                }
            } else {
                Text("Agrega un feriado para estimar un importe.")
            }
        } header: {
            Text("Estimación de pago")
        } footer: {
            Text("Horas netas y tarifa introducidas por ti. Aplica el multiplicador configurado, sin deducciones ni cálculo oficial de planilla. No modifica la remuneración de ningún empleado.")
        }
    }

    private func decimal(_ texto: String) -> Decimal? {
        let limpio = texto.trimmed.replacingOccurrences(of: ",", with: ".")
        guard limpio.range(of: #"^[0-9]{1,8}(\.[0-9]{1,4})?$"#, options: .regularExpression) != nil else { return nil }
        return Decimal(string: limpio, locale: Locale(identifier: "en_US_POSIX"))
    }

    @MainActor private func recargar() async {
        guard !cargando else { return }
        cargando = true; error = nil
        defer { cargando = false }
        await cargar()
    }

    @MainActor private func cargar() async {
        do {
            items = try await FeriadoRepository(negocioId: negocioId).listarFeriados()
            listaCargada = true
            if !items.contains(where: { $0.id == feriadoEstimacion }) { feriadoEstimacion = "" }
        } catch {
            listaCargada = false
            self.error = FirebaseMensaje.explicar(error)
        }
    }

    @MainActor private func agregar() async {
        guard !cargando, listaCargada, !nombre.trimmed.isEmpty else { return }
        let fechaClave = Dates.claveDia(fecha, en: zonaHoraria)
        guard !items.contains(where: { $0.fecha == fechaClave }) else { return }
        cargando = true; error = nil; confirmacion = nil
        defer { cargando = false }
        do {
            let id = try await FeriadoRepository(negocioId: negocioId).guardarFeriado(
                Feriado(id: nil, negocioId: negocioId, fecha: fechaClave, nombre: nombre.trimmed, pagoDoble: doble, colorHex: "#7E5AF8"))
            nombre = ""
            confirmacion = "Feriado agregado."
            await cargar()
            if items.contains(where: { $0.id == id }) { feriadoEstimacion = id }
        } catch { self.error = FirebaseMensaje.explicar(error) }
    }

    @MainActor private func eliminar(_ feriado: Feriado) async {
        guard !cargando, let id = feriado.id else { return }
        cargando = true; error = nil; confirmacion = nil
        defer { cargando = false; candidatoEliminar = nil }
        do {
            try await FeriadoRepository(negocioId: negocioId).eliminarFeriado(feriadoId: id, adminId: adminId)
            items.removeAll { $0.id == id }
            confirmacion = "Feriado eliminado."
            await cargar()
        } catch { self.error = FirebaseMensaje.explicar(error) }
    }
}
