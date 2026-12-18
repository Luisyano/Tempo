import SwiftUI

struct EmpleadoOnboardingView: View {
    @State private var pasoActual: Int = 0
    @State private var diaSeleccionado: Int = 18
    @State private var pulsoRadar: Bool = false
    @State private var reproduciendoAudioDemo: Bool = false

    var onFinalizar: () -> Void

    private let diasMock: [(letra: String, dia: Int, puntoColor: Color)] = [
        ("L", 16, TempoColors.azulTempo),
        ("M", 17, TempoColors.ambarTardanza),
        ("X", 18, TempoColors.azulTempo),
        ("J", 19, TempoColors.rojoError),
        ("V", 20, TempoColors.azulTempo)
    ]

    private let alturasOndaDemo: [CGFloat] = [8, 14, 20, 12, 18, 22, 14, 18, 10, 14, 20, 12, 16, 8]

    var body: some View {
        VStack(spacing: TempoMetrics.espacioMD) {
            encabezadoPaso
            Text("Guía de inicio · datos ilustrativos").font(.caption2).foregroundStyle(TempoColors.textoSecundario)

            ScrollView(showsIndicators: false) {
                VStack(spacing: TempoMetrics.espacioLG) {
                    switch pasoActual {
                    case 0:
                        pasoProgramacionSemanal
                    case 1:
                        pasoGeozona
                    default:
                        pasoSolicitudesYFlex
                    }
                }
                .padding(.bottom, TempoMetrics.espacioSM)
            }

            pieNavegacion
        }
        .padding(.horizontal, TempoMetrics.margenPantalla)
        .padding(.top, TempoMetrics.espacioSM)
        .padding(.bottom, TempoMetrics.espacioMD)
        .background(TempoColors.fondo.ignoresSafeArea())
        .onAppear {
            pulsoRadar = true
        }
    }

    // MARK: - Encabezado superior
    private var encabezadoPaso: some View {
        HStack {
            HStack(spacing: 6) {
                Text("PASO \(pasoActual + 1) DE 3")
                    .font(TempoTypography.etiquetaPequena)
                    .foregroundStyle(pasoActual == 2 ? TempoColors.textoPrincipal : TempoColors.azulTempo)

                if let subtitulo = subtituloPasoActual {
                    Circle()
                        .fill(TempoColors.textoApagado.opacity(0.5))
                        .frame(width: 4, height: 4)
                    Text(subtitulo)
                        .font(TempoTypography.etiquetaPequena)
                        .foregroundStyle(TempoColors.textoSecundario)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(pasoActual == 2 ? TempoColors.textoPrincipal.opacity(0.06) : TempoColors.tintAzulSuave)
            .clipShape(Capsule())

            Spacer()

            Text(etiquetaMarcaPasoActual)
                .font(TempoTypography.etiquetaPequena)
                .foregroundStyle(colorMarcaPasoActual)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(fondoMarcaPasoActual)
                .clipShape(Capsule())
        }
    }

    private var subtituloPasoActual: String? {
        switch pasoActual {
        case 0: return "Programación semanal"
        case 1: return "Geolocalización"
        default: return nil
        }
    }

    private var etiquetaMarcaPasoActual: String {
        switch pasoActual {
        case 0: return "Tempo Shifts"
        case 1: return "Tempo Guard"
        default: return "Tempo Flex"
        }
    }

    private var colorMarcaPasoActual: Color {
        switch pasoActual {
        case 0: return TempoColors.verdePuntual
        case 1: return TempoColors.azulTempo
        default: return TempoColors.textoSecundario
        }
    }

    private var fondoMarcaPasoActual: Color {
        switch pasoActual {
        case 0: return TempoColors.tintVerdeSuave
        case 1: return TempoColors.tintAzulSuave
        default: return TempoColors.tarjeta
        }
    }

    // MARK: - Paso 1: Programación semanal
    private var pasoProgramacionSemanal: some View {
        VStack(spacing: TempoMetrics.espacioLG) {
            TempoCard(padding: TempoMetrics.espacioMD) {
                VStack(spacing: 12) {
                    HStack {
                        HStack(spacing: 8) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(TempoColors.degradadoPrincipal)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                            Text("Semana 42")
                                .font(TempoTypography.subtitulo)
                                .foregroundStyle(TempoColors.textoPrincipal)
                        }

                        Spacer()

                        Text("Octubre")
                            .font(TempoTypography.etiqueta)
                            .foregroundStyle(TempoColors.indigoTempo)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(TempoColors.tintAzulSuave)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }

                    HStack(spacing: 6) {
                        ForEach(diasMock, id: \.dia) { item in
                            let seleccionado = diaSeleccionado == item.dia
                            Button {
                                diaSeleccionado = item.dia
                            } label: {
                                VStack(spacing: 4) {
                                    Text(item.letra)
                                        .font(TempoTypography.etiquetaPequena)
                                        .foregroundStyle(seleccionado ? TempoColors.azulTempo : TempoColors.textoApagado)
                                    Text("\(item.dia)")
                                        .font(TempoTypography.horaTabular.weight(seleccionado ? .bold : .semibold))
                                        .foregroundStyle(seleccionado ? TempoColors.azulTempo : TempoColors.textoPrincipal)
                                    Circle()
                                        .fill(item.puntoColor)
                                        .frame(width: 6, height: 6)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(seleccionado ? TempoColors.tintAzulSuave : TempoColors.fondo)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(seleccionado ? TempoColors.azulTempo : TempoColors.bordeSuave, lineWidth: seleccionado ? 1.5 : 1)
                                )
                            }
                            .frame(minHeight: TempoMetrics.touchTargetMinimo)
                        }
                    }

                    HStack {
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(TempoColors.azulTempo)
                                .frame(width: 4, height: 38)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Turno Mañana")
                                    .font(TempoTypography.cuerpoSecundario.weight(.bold))
                                    .foregroundStyle(TempoColors.textoPrincipal)
                                Text("08:00 - 14:00 · Sala Central")
                                    .font(TempoTypography.nota)
                                    .foregroundStyle(TempoColors.textoSecundario)
                            }
                        }

                        Spacer()

                        Text("Confirmado")
                            .font(TempoTypography.etiquetaPequena.weight(.bold))
                            .foregroundStyle(TempoColors.verdePuntual)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(TempoColors.tintVerdeSuave)
                            .clipShape(Capsule())
                    }
                    .padding(10)
                    .background(TempoColors.tintAzulSuave.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            VStack(spacing: 8) {
                Text("Adiós al caos de Excel")
                    .font(TempoTypography.tituloSeccion)
                    .foregroundStyle(TempoColors.textoPrincipal)
                    .multilineTextAlignment(.center)

                Text("Revisa tus turnos semanales publicados, registra tu disponibilidad flexible y recibe avisos en tiempo real cuando tu horario cambie.")
                    .font(TempoTypography.cuerpoSecundario)
                    .foregroundStyle(TempoColors.textoSecundario)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            HStack(spacing: 8) {
                chipCaracteristica(icono: "iphone", texto: "100% en tu iPhone", tint: TempoColors.azulTempo)
                chipCaracteristica(icono: "checkmark", texto: "Sin hojas de papel", tint: TempoColors.verdePuntual)
                chipCaracteristica(icono: "bell.fill", texto: "Al instante", tint: TempoColors.ambarTardanza)
            }
        }
    }

    // MARK: - Paso 2: Geozona
    private var pasoGeozona: some View {
        VStack(spacing: TempoMetrics.espacioMD) {
            TempoCard(padding: 10) {
                VStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(TempoColors.fondo)
                            .frame(height: 140)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(TempoColors.bordeSuave, lineWidth: 1)
                            )

                        Circle()
                            .fill(TempoColors.cianTempo.opacity(0.18))
                            .frame(width: 112, height: 112)
                            .scaleEffect(pulsoRadar ? 1.12 : 0.95)
                            .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: pulsoRadar)

                        Circle()
                            .stroke(TempoColors.cianTempo.opacity(0.45), lineWidth: 1.5)
                            .frame(width: 76, height: 76)

                        VStack(spacing: 4) {
                            Text("El Buen Sabor")
                                .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(TempoColors.textoPrincipal.opacity(0.9))
                                .clipShape(RoundedRectangle(cornerRadius: 6))

                            Image(systemName: "storefront.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(TempoColors.azulTempo)
                                .clipShape(Circle())
                        }

                        VStack {
                            HStack {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(TempoColors.verdePuntual)
                                        .frame(width: 6, height: 6)
                                    Text("Dentro de la zona (200m) · a 38m")
                                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                        .foregroundStyle(TempoColors.verdePuntual)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(TempoColors.tintVerdeSuave)
                                .clipShape(Capsule())

                                Spacer()
                            }
                            Spacer()
                        }
                        .padding(8)
                    }

                    HStack {
                        HStack(spacing: 8) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(TempoColors.degradadoPrincipal)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            Text("GPS · Todas las marcaciones")
                                .font(TempoTypography.nota.weight(.semibold))
                                .foregroundStyle(TempoColors.textoPrincipal)
                        }

                        Spacer()

                        Text("Activo")
                            .font(TempoTypography.etiquetaPequena.weight(.semibold))
                            .foregroundStyle(TempoColors.verdePuntual)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(TempoColors.tintVerdeSuave)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(TempoColors.fondo)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            VStack(spacing: 6) {
                Text("Asistencia real, sin hardware extra")
                    .font(TempoTypography.tituloSeccion)
                    .foregroundStyle(TempoColors.textoPrincipal)
                    .multilineTextAlignment(.center)

                Text("Marca la entrada, el descanso y la salida desde tu iPhone validando el GPS. Solo se comprueba la ubicación al marcar.")
                    .font(TempoTypography.cuerpoSecundario)
                    .foregroundStyle(TempoColors.textoSecundario)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 8) {
                filaCaracteristica(icono: "mappin.and.ellipse", titulo: "Geozona inteligente de 200 m", etiqueta: "Precisión GPS", color: TempoColors.azulTempo)
                filaCaracteristica(icono: "hand.raised.shield.fill", titulo: "Privacidad: sin rastreo continuo", etiqueta: "Solo al marcar", color: TempoColors.cianTempo)
                filaCaracteristica(icono: "clock.badge.checkmark.fill", titulo: "Hora oficial de Firestore", etiqueta: "Sin alteraciones", color: TempoColors.violetaTempo)
            }
        }
    }

    // MARK: - Paso 3: Cambios de turno en segundos (Tempo Flex)
    private var pasoSolicitudesYFlex: some View {
        VStack(spacing: TempoMetrics.espacioMD) {
            TempoCard(padding: 14) {
                VStack(spacing: 12) {
                    // Cabecera de tarjeta
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(TempoColors.violetaTempo)
                                .frame(width: 6, height: 6)
                            Text("Intercambio de Turno")
                                .font(TempoTypography.etiquetaPequena.weight(.bold))
                                .foregroundStyle(TempoColors.violetaTempo)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(TempoColors.tintVioletaSuave)
                        .clipShape(Capsule())

                        Spacer()

                        Text("Hoy, 10:15")
                            .font(TempoTypography.etiquetaPequena)
                            .foregroundStyle(TempoColors.textoApagado)
                    }

                    // Tarjeta compañera María Ruiz
                    HStack {
                        HStack(spacing: 10) {
                            ZStack(alignment: .bottomTrailing) {
                                Text("MR")
                                    .font(TempoTypography.etiqueta.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 36, height: 36)
                                    .background(TempoColors.degradadoPrincipal)
                                    .clipShape(Circle())

                                Circle()
                                    .fill(TempoColors.verdePuntual)
                                    .frame(width: 10, height: 10)
                                    .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text("María Ruiz")
                                        .font(TempoTypography.cuerpoSecundario.weight(.bold))
                                        .foregroundStyle(TempoColors.textoPrincipal)
                                    Text("Cocina")
                                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                        .foregroundStyle(TempoColors.verdePuntual)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(TempoColors.tintVerdeSuave)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }

                                HStack(spacing: 4) {
                                    Text("Mié 25 Nov ·")
                                        .font(TempoTypography.etiquetaPequena)
                                        .foregroundStyle(TempoColors.textoSecundario)
                                    Text("14:00 - 20:00")
                                        .font(TempoTypography.etiquetaPequena.weight(.semibold))
                                        .foregroundStyle(TempoColors.verdePuntual)
                                }
                            }
                        }

                        Spacer()

                        HStack(spacing: 6) {
                            Image(systemName: "phone.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(TempoColors.verdePuntual)
                                .frame(width: 30, height: 30)
                                .background(TempoColors.tarjeta)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(TempoColors.bordeSuave, lineWidth: 1))

                            Image(systemName: "message.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(TempoColors.verdePuntual)
                                .frame(width: 30, height: 30)
                                .background(TempoColors.tarjeta)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(TempoColors.bordeSuave, lineWidth: 1))
                        }
                    }
                    .padding(10)
                    .background(TempoColors.fondo)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Reproductor de nota de voz
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Button {
                                reproduciendoAudioDemo.toggle()
                            } label: {
                                Image(systemName: reproduciendoAudioDemo ? "pause.fill" : "play.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .background(TempoColors.degradadoPrincipal)
                                    .clipShape(Circle())
                            }

                            HStack(spacing: 3) {
                                ForEach(0..<alturasOndaDemo.count, id: \.self) { idx in
                                    Capsule()
                                        .fill(idx < 8 ? AnyShapeStyle(TempoColors.azulTempo) : AnyShapeStyle(TempoColors.bordeSuave))
                                        .frame(width: 2.5, height: alturasOndaDemo[idx])
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Text("0:24")
                                .font(TempoTypography.etiquetaPequena.monospacedDigit())
                                .foregroundStyle(TempoColors.textoSecundario)
                        }

                        Text("«Tengo una cita médica el jueves»")
                            .font(TempoTypography.etiquetaPequena.italic())
                            .foregroundStyle(TempoColors.textoSecundario)
                    }
                    .padding(10)
                    .background(TempoColors.tintAzulSuave.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Línea de estados: 1. Enviada -> 2. Aceptó -> 3. Aprobación
                    HStack(spacing: 6) {
                        pasoEstadoMini(titulo: "1. Enviada", completado: true)
                        Rectangle()
                            .fill(TempoColors.verdePuntual.opacity(0.4))
                            .frame(height: 2)
                        pasoEstadoMini(titulo: "2. Aceptó", completado: true)
                        Rectangle()
                            .fill(TempoColors.ambarTardanza.opacity(0.5))
                            .frame(height: 2)
                        pasoEstadoMini(titulo: "3. Aprobación", completado: false)
                    }
                    .padding(.top, 2)
                }
            }

            VStack(spacing: 6) {
                Text("Cambios de turno en segundos")
                    .font(TempoTypography.tituloSeccion)
                    .foregroundStyle(TempoColors.textoPrincipal)
                    .multilineTextAlignment(.center)

                Text("Pide coberturas o intercambia con compañeros disponibles. Graba notas de voz y recibe la aprobación del administrador sin enredos de WhatsApp.")
                    .font(TempoTypography.cuerpoSecundario)
                    .foregroundStyle(TempoColors.textoSecundario)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }

            HStack(spacing: 6) {
                chipCaracteristica(icono: "mic.fill", texto: "Notas de voz (1 min)", tint: TempoColors.violetaTempo)
                chipCaracteristica(icono: "checkmark.shield.fill", texto: "Doble aprobación", tint: TempoColors.verdePuntual)
                chipCaracteristica(icono: "bolt.fill", texto: "Sin enredos", tint: TempoColors.ambarTardanza)
            }
        }
    }

    private func pasoEstadoMini(titulo: String, completado: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: completado ? "checkmark.circle.fill" : "arrow.triangle.2.circlepath.circle.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(completado ? TempoColors.verdePuntual : TempoColors.ambarTardanza)
            Text(titulo)
                .font(TempoTypography.etiquetaPequena.weight(.semibold))
                .foregroundStyle(completado ? TempoColors.verdePuntual : TempoColors.ambarTardanza)
                .lineLimit(1)
        }
    }

    private func chipCaracteristica(icono: String, texto: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icono)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(tint)
            Text(texto)
                .font(TempoTypography.etiquetaPequena.weight(.semibold))
                .foregroundStyle(TempoColors.textoPrincipal)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(TempoColors.tarjeta)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(TempoColors.bordeSuave, lineWidth: 1))
    }

    private func filaCaracteristica(icono: String, titulo: String, etiqueta: String, color: Color) -> some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: icono)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
                Text(titulo)
                    .font(TempoTypography.nota.weight(.semibold))
                    .foregroundStyle(TempoColors.textoPrincipal)
            }
            Spacer()
            Text(etiqueta)
                .font(TempoTypography.etiquetaPequena)
                .foregroundStyle(TempoColors.textoSecundario)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(TempoColors.fondo)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(TempoColors.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(TempoColors.bordeSuave, lineWidth: 1))
    }

    // MARK: - Pie de navegación
    private var pieNavegacion: some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { indice in
                    Capsule()
                        .fill(indice == pasoActual ? AnyShapeStyle(TempoColors.degradadoPrincipal) : AnyShapeStyle(TempoColors.bordeSuave))
                        .frame(width: indice == pasoActual ? 24 : 7, height: 7)
                }
            }

            TempoButton(
                titulo: pasoActual < 2 ? "Continuar" : "Comenzar ahora",
                estilo: .primarioGradiente,
                iconoSistema: "arrow.right"
            ) {
                if pasoActual < 2 {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        pasoActual += 1
                    }
                } else {
                    onFinalizar()
                }
            }

            if pasoActual < 2 {
                Button {
                    onFinalizar()
                } label: {
                    Text(pasoActual == 0 ? "Saltar introducción" : "Saltar")
                        .font(TempoTypography.cuerpoSecundario.weight(.semibold))
                        .foregroundStyle(TempoColors.textoSecundario)
                        .frame(minHeight: TempoMetrics.touchTargetMinimo)
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11))
                    Text("Tu cuenta es creada por tu administrador")
                        .font(TempoTypography.etiquetaPequena.weight(.medium))
                }
                .foregroundStyle(TempoColors.textoApagado)
                .padding(.top, 2)
            }
        }
    }
}

#Preview("02 Onboarding Empleado (3 Pasos)") {
    EmpleadoOnboardingView(onFinalizar: {})
}
