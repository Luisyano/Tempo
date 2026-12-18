import SwiftUI
import CoreLocation
import MapKit

struct MarcarAsistenciaView: View {
    @Environment(\.dismiss) private var dismiss
    // Inyectamos el ViewModel (debes pasarlo desde la vista que llama)
    let turno: Turno
    let negocio: Negocio
    let empleadoId: String
    @ObservedObject var viewModel: AsistenciaViewModel
    @State private var accionElegida: TipoMarcacion?
    @State private var resultado: String?
    @State private var tipoConfirmado: TipoMarcacion?
    @State private var marcaConfirmada: Marcacion?
    @State private var mostrarConfirmacion = false
    
    // Estados de UI
    @State private var mostrandoRespaldoManual = false
    @State private var motivoManual = ""
    @State private var animarRadar = false
    
    private var siguienteTipo: TipoMarcacion? { if let accionElegida, viewModel.accionesPermitidas.contains(accionElegida) { return accionElegida }; return viewModel.accionesPermitidas.first }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                TempoColors.fondo.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // 1. Header de la tarjeta (Handle + Título + Reloj)
                        headerTarjeta
                        
                        // 2. Mapa / Radar
                        mapaRadar
                        
                        // 3. Verificación según la acción elegida
                        moduloVerificacion
                        
                        // 4. Info del Turno
                        infoTurno
                        
                        // 5. Botón Principal
                        if viewModel.accionesPermitidas.count > 1 {
                            Picker("Acción", selection: $accionElegida) {
                                Text("Elegir acción").tag(nil as TipoMarcacion?)
                                ForEach(viewModel.accionesPermitidas, id: \.self) { tipo in Text(tipo.tituloTempo).tag(Optional(tipo)) }
                            }
                        }
                        if let error = viewModel.mensajeError { Text(error).foregroundStyle(.red) }
                        if let resultado { Text(resultado).foregroundStyle(TempoColors.verdePuntual) }
                        if viewModel.estaMarcando { ProgressView() }
                        botonConfirmarEntrada
                        
                        // 6. Botón de Respaldo Manual
                        botonRespaldoManual
                        
                        // 7. Aviso Legal
                        avisoLegal
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
                .background(TempoColors.tarjeta)
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .shadow(color: .black.opacity(0.1), radius: 20, y: -5)
                .padding(.top, 60)
            }
            .navigationTitle("Marcar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(TempoColors.azulTempo)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    TempoAvatar(nombre: "Empleado", tamaño: 32)
                }
            }
            .sheet(isPresented: $mostrarConfirmacion) {
                if let tipoConfirmado, let marcaConfirmada, let asistencia = viewModel.asistencia {
                    EntradaRegistradaView(tipo: tipoConfirmado, marca: marcaConfirmada, asistencia: asistencia)
                }
            }
            .sheet(isPresented: $mostrandoRespaldoManual) {
                MarcacionManualSheet(motivo: $motivoManual, onEnviar: enviarRespaldoManual)
            }
            .onAppear {
                if let id = turno.id { viewModel.observarTurno(turnoId: id, descansoHabilitado: negocio.configuracion.descansoHabilitado) }
                withAnimation(.easeOut(duration: 2.0).repeatForever(autoreverses: false)) {
                    animarRadar = true
                }
            }
        }
    }

    // MARK: - Header de la Tarjeta
    private var headerTarjeta: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(TempoColors.bordeSuave)
                .frame(width: 40, height: 5)
                .padding(.top, 10)
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("FICHAJE OPERATIVO")
                        .font(TempoTypography.etiquetaPequena.weight(.bold))
                        .foregroundStyle(TempoColors.textoApagado)
                    Text("Marcar Asistencia")
                        .font(TempoTypography.tituloSeccion)
                        .foregroundStyle(TempoColors.textoPrincipal)
                }
                Spacer()
                // Reloj en vivo
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    HStack(spacing: 6) {
                        Circle().fill(TempoColors.azulTempo).frame(width: 8, height: 8)
                        Text(context.date.formatted(date: .omitted, time: .standard))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(TempoColors.azulTempo)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(TempoColors.tintAzulSuave)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Mapa / Radar Animado
    private var mapaRadar: some View {
        ZStack {
            if let geo = negocio.geozona {
                Map(initialPosition: .region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: geo.latitud, longitude: geo.longitud), latitudinalMeters: max(geo.radioMetros * 4, 300), longitudinalMeters: max(geo.radioMetros * 4, 300))), interactionModes: []) {
                    MapCircle(center: CLLocationCoordinate2D(latitude: geo.latitud, longitude: geo.longitud), radius: geo.radioMetros)
                        .foregroundStyle(TempoColors.azulTempo.opacity(0.15))
                }.frame(height: 180)
            } else {
                Rectangle().fill(TempoColors.fondo).frame(height: 180)
            }
            // Capas del Radar
            Circle()
                .stroke(TempoColors.azulTempo.opacity(0.3), lineWidth: 2)
                .frame(width: 120, height: 120)
                .scaleEffect(animarRadar ? 1.5 : 0.8)
                .opacity(animarRadar ? 0 : 1)
            
            Circle()
                .fill(TempoColors.azulTempo.opacity(0.1))
                .frame(width: 80, height: 80)
            
            // Pin central (Restaurante)
            Image(systemName: "storefront.fill")
                .font(.system(size: 24))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(TempoColors.azulTempo)
                .clipShape(Circle())
                .shadow(color: TempoColors.azulTempo.opacity(0.5), radius: 10, y: 5)
            
            // Etiqueta flotante de Geozona
            VStack {
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "location.circle")
                        .foregroundStyle(TempoColors.azulTempo)
                    Text(negocio.geozona == nil ? "Geozona sin configurar" : "GPS se verifica al marcar")
                        .font(TempoTypography.etiquetaPequena.weight(.bold))
                        .foregroundStyle(TempoColors.textoPrincipal)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .padding(.bottom, 12)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 20)
    }

    // MARK: - Verificación de marcación
    @ViewBuilder private var moduloVerificacion: some View {
        if siguienteTipo != nil {
            VStack(spacing: 8) {
                Image(systemName: "location.circle.fill").font(.system(size: 40))
                    .foregroundStyle(TempoColors.azulTempo).frame(width: 72, height: 72)
                    .background(TempoColors.tintAzulSuave).clipShape(RoundedRectangle(cornerRadius: 18))
                Text("Verificación por ubicación")
                    .font(TempoTypography.cuerpoSecundario.weight(.bold))
                Text("Registra tu asistencia con tu sesión activa y GPS dentro de la geozona.")
                    .font(TempoTypography.nota)
                    .foregroundStyle(TempoColors.textoSecundario).multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Info del Turno
    private var infoTurno: some View {
        HStack(spacing: 12) {
            Image(systemName: "sun.max.fill")
                .font(.system(size: 20))
                .foregroundStyle(TempoColors.turnoManana)
                .frame(width: 36, height: 36)
                .background(TempoColors.turnoManana.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Turno \(turno.tipoNombre)")
                    .font(TempoTypography.cuerpoSecundario.weight(.bold))
                    .foregroundStyle(TempoColors.textoPrincipal)
                Text("\(turno.fechaInicio.formatted(date: .omitted, time: .shortened)) – \(turno.fechaFinCalculada.formatted(date: .omitted, time: .shortened))")
                    .font(TempoTypography.etiquetaPequena)
                    .foregroundStyle(TempoColors.textoSecundario)
            }
            Spacer()
            TempoBadge(texto: negocio.nombre, tipo: .info)
        }
        .padding(12)
        .background(TempoColors.fondo)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 20)
    }

    // MARK: - Botones
    private var botonConfirmarEntrada: some View {
        TempoButton(
            titulo: siguienteTipo?.tituloTempo ?? "Jornada completa",
            estilo: .primarioGradiente,
            iconoSistema: "arrow.right.circle.fill"
        ) {
            registrar(metodo: .ubicacion)
        }
        .disabled(viewModel.estaMarcando || siguienteTipo == nil)
        .padding(.horizontal, 20)
    }
    
    private var botonRespaldoManual: some View {
        VStack(spacing: 6) {
            Text("¿Problemas con el GPS o señal débil?")
                .font(TempoTypography.etiquetaPequena)
                .foregroundStyle(TempoColors.textoSecundario)
            
            Button {
                mostrandoRespaldoManual = true
            } label: {
                HStack {
                    Image(systemName: "square.and.pencil")
                    Text("Registrar marcación manual de respaldo")
                }
                .font(TempoTypography.cuerpoSecundario.weight(.semibold))
                .foregroundStyle(TempoColors.azulTempo)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(TempoColors.fondo)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(viewModel.estaMarcando || siguienteTipo == nil)
        }
        .padding(.horizontal, 20)
    }
    
    private var avisoLegal: some View {
        HStack(spacing: 6) {
            Image(systemName: "shield.fill")
                .font(.system(size: 10))
            Text("Se registra la hora del dispositivo y la recepción del servidor. La ubicación se registra en el modo GPS.")
                .font(TempoTypography.etiquetaPequena)
        }
        .foregroundStyle(TempoColors.textoApagado)
    }
    
    // MARK: - Funciones
    private func enviarRespaldoManual() {
        registrar(metodo: .manual)
        mostrandoRespaldoManual = false
    }

    private func registrar(metodo: MetodoMarcacion) {
        guard let tipo = siguienteTipo, viewModel.accionesPermitidas.contains(tipo), !viewModel.estaMarcando else { return }
        resultado = nil
        Task {
            await viewModel.marcar(turno: turno, negocio: negocio, empleadoId: empleadoId, tipo: tipo, metodo: metodo, motivoManual: metodo == .manual ? motivoManual : nil)
            if viewModel.mensajeError == nil {
                resultado = viewModel.pendientesSyncCount > 0 ? "Marcación guardada; hay operaciones pendientes de sincronizar." : "Marcación registrada."
                accionElegida = nil
                motivoManual = ""
                if let m = viewModel.asistencia?.marcaciones {
                    switch tipo {
                    case .entrada: marcaConfirmada = m.entrada
                    case .inicioDescanso: marcaConfirmada = m.inicioDescanso
                    case .finDescanso: marcaConfirmada = m.finDescanso
                    case .salida: marcaConfirmada = m.salida
                    }
                    tipoConfirmado = tipo
                    mostrarConfirmacion = marcaConfirmada != nil
                }
            }
        }
    }
}