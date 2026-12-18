import SwiftUI
import CoreLocation

struct NegocioConfigView: View {
    let negocioId: String
    let adminId: String
    var onPrimeraConfiguracion: () -> Void = {}
    @State private var pasoConfiguracion = 2
    @EnvironmentObject private var appContainer: AppContainer
    @State private var negocio: Negocio?
    @State private var configuracion = ConfiguracionNegocio(descansoHabilitado: true, descansoMinimoHoras: 11, horasAnticipacionSolicitud: 24, nombreDescanso: "Descanso", toleranciaMinutos: 5)
    @State private var latitud = ""
    @State private var longitud = ""
    @State private var radio = "200"
    @State private var tipos: [TipoTurno] = []
    @State private var zona = "America/Lima"
    @State private var guardando = false
    @State private var mensaje: String?
    @State private var mostrarReportes = false
    @State private var mostrarGeo = false
    @State private var mostrarTipos = false
    @State private var mostrarFeriados = false
    @State private var mostrarAuditoria = false
    @State private var mostrarTardanzas = false

    var body: some View {
        NavigationStack {
            Form {
                if let negocio {
                    if !negocio.configuracionCompleta {
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("PASO \(pasoConfiguracion) DE 5").font(.caption.weight(.bold)).foregroundStyle(TempoColors.azulTempo)
                                ProgressView(value: Double(pasoConfiguracion), total: 5).tint(TempoColors.azulTempo)
                                Text(pasoConfiguracion == 2 ? "Zona de marcación" : "Reglas de asistencia").font(TempoTypography.tituloSeccion)
                                Text(pasoConfiguracion == 2 ? "Define dónde pueden marcar asistencia tus empleados." : "Configura los horarios y las políticas de tu negocio.")
                                    .font(.subheadline).foregroundStyle(TempoColors.textoSecundario)
                            }
                        }
                    }
                    Section("Negocio") {
                        Text(negocio.nombre).font(.headline)
                        Text(negocio.direccion)
                    }
                    if negocio.configuracionCompleta || pasoConfiguracion == 2 {
                    Section("Geozona") {
                        TextField("Latitud", text: $latitud).keyboardType(.numbersAndPunctuation)
                        TextField("Longitud", text: $longitud).keyboardType(.numbersAndPunctuation)
                        TextField("Radio en metros", text: $radio).keyboardType(.decimalPad)
                        Button { mostrarGeo = true } label: { Label("Configurar zona en el mapa", systemImage: "map") }
                    }
                    }
                    if !negocio.configuracionCompleta && pasoConfiguracion == 2 {
                        TempoButton(titulo: "Continuar a reglas", iconoSistema: "arrow.right") {
                            guard geozonaValida else { mensaje = "Selecciona primero la sede y el radio de marcación."; return }
                            mensaje = nil; pasoConfiguracion = 3
                        }
                    }
                    if negocio.configuracionCompleta || pasoConfiguracion == 3 {
                    Section("Políticas operativas") {
                        Toggle("Permitir descanso", isOn: $configuracion.descansoHabilitado)
                        Stepper("Descanso mínimo: \(configuracion.descansoMinimoHoras, specifier: "%.0f") h", value: $configuracion.descansoMinimoHoras, in: 0...24)
                        Stepper("Tolerancia: \(configuracion.toleranciaMinutos) min", value: $configuracion.toleranciaMinutos, in: 0...60)
                        Stepper("Anticipación de solicitudes: \(configuracion.horasAnticipacionSolicitud) h", value: $configuracion.horasAnticipacionSolicitud, in: 0...168)
                        if configuracion.descansoHabilitado {
                            TextField("Nombre del descanso", text: $configuracion.nombreDescanso)
                        }
                        TextField("Zona horaria", text: $zona)
                    }
                    Section("Tipos de turno") {
                        ForEach(tipos) { tipo in
                            HStack {
                                Circle().fill(Color(hex: tipo.colorHex)).frame(width: 9, height: 9)
                                Text(tipo.nombre)
                                Spacer()
                                Text(tipo.horaInicio).foregroundStyle(TempoColors.textoSecundario)
                            }
                        }
                        Button { mostrarTipos = true } label: { Label("Gestionar tipos de turno", systemImage: "calendar.badge.plus") }
                    }
                    TempoButton(titulo: guardando ? "Guardando…" : negocio.configuracionCompleta ? "Guardar configuración" : "Guardar y continuar", iconoSistema: "checkmark.circle") { guardar() }.disabled(guardando)
                    if !negocio.configuracionCompleta {
                        Button("Volver a geozona") { pasoConfiguracion = 2 }
                    }
                    }
                    if negocio.configuracionCompleta {
                    Section("Reportes y control") {
                        Button { mostrarReportes = true } label: { Label("Exportar reportes CSV", systemImage: "square.and.arrow.up") }
                        Button { mostrarAuditoria = true } label: { Label("Auditoría de cambios", systemImage: "clock.arrow.circlepath") }
                        Button { mostrarTardanzas = true } label: { Label("Reporte de tardanzas", systemImage: "clock.badge.exclamationmark") }
                        Button { mostrarFeriados = true } label: { Label("Días feriados", systemImage: "calendar") }
                    }
                    }
                } else if mensaje == nil { ProgressView("Cargando negocio…") }
                if let mensaje { Text(mensaje).font(.footnote) }
                Button("Cerrar sesión", role: .destructive) { appContainer.cerrarSesion() }
            }
            .navigationTitle(negocio?.configuracionCompleta == false ? "Configurar negocio" : "Más")
            .task {
                do {
                    guard let n = try await NegocioRepository().obtenerNegocio(negocioId: negocioId) else { throw TempoError.datosInvalidos("No existe el negocio.") }
                    negocio = n; configuracion = n.configuracion; tipos = n.tiposTurno; zona = n.zonaHoraria
                    if tipos.isEmpty && !n.configuracionCompleta {
                        tipos = [
                            TipoTurno(id: UUID().uuidString, nombre: "Mañana", horaInicio: "08:00", duracionHoras: 6, colorHex: "#F5B82E", activo: true),
                            TipoTurno(id: UUID().uuidString, nombre: "Tarde", horaInicio: "14:00", duracionHoras: 6, colorHex: "#F2685F", activo: true),
                            TipoTurno(id: UUID().uuidString, nombre: "Noche", horaInicio: "20:00", duracionHoras: 6, colorHex: "#4C95F0", activo: true)
                        ]
                    }
                    if let geo = n.geozona { latitud = String(geo.latitud); longitud = String(geo.longitud); radio = String(geo.radioMetros) }
                } catch { mensaje = FirebaseMensaje.explicar(error) }
            }
             .sheet(isPresented: $mostrarReportes) { ReportesView(negocioId: negocioId) }
            .sheet(isPresented: $mostrarGeo) { GeozonaPickerView(nombre: negocio?.nombre ?? "Sede", latitud: $latitud, longitud: $longitud, radio: $radio) }
            .sheet(isPresented: $mostrarTipos) { TiposTurnoView(tipos: $tipos) }
            .sheet(isPresented: $mostrarFeriados) { FeriadosView(negocioId: negocioId, adminId: adminId, zonaHoraria: TimeZone(identifier: negocio?.zonaHoraria ?? zona) ?? .current) }
            .sheet(isPresented: $mostrarAuditoria) { AuditoriaView(negocioId: negocioId) }
            .sheet(isPresented: $mostrarTardanzas) { TardanzasView(negocioId: negocioId) }
        }
    }
    private var geozonaValida: Bool {
        guard let lat = Double(latitud), let lon = Double(longitud), let metros = Double(radio) else { return false }
        return (-90...90).contains(lat) && (-180...180).contains(lon) && metros.isFinite && (50...500).contains(metros)
    }

    private func guardar() {
        guard let lat = Double(latitud), (-90...90).contains(lat),
              let lon = Double(longitud), (-180...180).contains(lon),
              let metros = Double(radio), metros.isFinite, (50...500).contains(metros),
              TimeZone(identifier: zona) != nil, !tipos.filter(\.activo).isEmpty else {
            mensaje = "Verifica las coordenadas, radio, zona horaria y al menos un tipo activo."; return
        }
        guard tipos.allSatisfy({ !$0.nombre.trimmed.isEmpty && $0.horaInicio.range(of: #"^([01][0-9]|2[0-3]):[0-5][0-9]$"#, options: .regularExpression) != nil }) else {
            mensaje = "Completa el nombre y la hora de cada tipo (HH:mm)."; return
        }
        let esPrimeraConfiguracion = negocio?.configuracionCompleta == false
        guardando = true
        Task {
            defer { guardando = false }
            do {
                try await NegocioRepository().actualizarConfiguracionYGeozona(negocioId: negocioId, configuracion: configuracion, geozona: Geozona(latitud: lat, longitud: lon, nombre: negocio?.nombre ?? "Sede", radioMetros: metros), tiposTurno: tipos, zonaHoraria: zona, configuracionCompleta: true, adminId: adminId)
                mensaje = "Configuración guardada."
                negocio = try await NegocioRepository().obtenerNegocio(negocioId: negocioId)
                if esPrimeraConfiguracion { onPrimeraConfiguracion() }
            } catch { mensaje = FirebaseMensaje.explicar(error) }
        }
    }
}
