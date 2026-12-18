import SwiftUI

struct DisponibilidadView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: DisponibilidadViewModel
    @State private var cargado = false
    init(negocioId: String, empleadoId: String) {
        _viewModel = StateObject(wrappedValue: DisponibilidadViewModel(negocioId: negocioId, empleadoId: empleadoId))
    }
    @State private var diasLocales: [DisponibilidadDia] = []

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Texto introductorio
                    Text("Indica las franjas horarias en las que puedes trabajar. Es una referencia para tu administrador y no modifica turnos ya asignados.")
                        .font(TempoTypography.cuerpoSecundario)
                        .foregroundStyle(TempoColors.textoSecundario)
                        .padding(.horizontal, 20)

                    // Banner Informativo
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(TempoColors.azulTempo)
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Gestión de planificación")
                                .font(TempoTypography.etiquetaPequena.weight(.bold))
                                .foregroundStyle(TempoColors.azulTempo)
                            Text("Tu disponibilidad ayuda a armar el horario semanal. Si ya tienes un turno fijado, solicita un cambio en Solicitudes.")
                                .font(TempoTypography.etiquetaPequena)
                                .foregroundStyle(TempoColors.textoPrincipal)
                        }
                    }
                    .padding(12)
                    .background(TempoColors.tintAzulSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 20)

                    // Botón de patrón de oficina
                    HStack {
                        Text("SEMANA RECURRENTE")
                            .font(TempoTypography.etiquetaPequena.weight(.bold))
                            .foregroundStyle(TempoColors.textoSecundario)
                        Spacer()
                        Button(action: {
                            for i in diasLocales.indices {
                                let dia = diasLocales[i].diaSemana
                                let esLaborable = (dia != .sabado && dia != .domingo)
                                diasLocales[i].disponible = esLaborable
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "wand.and.stars")
                                Text("Patrón de oficina")
                            }
                            .font(TempoTypography.etiquetaPequena.weight(.semibold))
                            .foregroundStyle(TempoColors.azulTempo)
                        }
                    }
                    .padding(.horizontal, 20)

                    // Lista de Días (7 tarjetas)
                    VStack(spacing: 12) {
                        ForEach($diasLocales) { $dia in
                            tarjetaDia(dia: $dia)
                        }
                    }
                    .padding(.horizontal, 20)

                    // Notas
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notas y observaciones para el administrador")
                            .font(TempoTypography.cuerpoSecundario.weight(.semibold))
                            .foregroundStyle(TempoColors.textoPrincipal)

                        TextEditor(text: $viewModel.notasDisponibilidad)
                            .frame(height: 80)
                            .padding(10)
                            .background(TempoColors.tarjeta)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(TempoColors.bordeSuave, lineWidth: 1)
                            )
                    }
                    .padding(.horizontal, 20)

                    if let error = viewModel.mensajeError { Text(error).foregroundStyle(.red) }
                    // Botón Guardar
                    TempoButton(titulo: "Guardar disponibilidad", estilo: .primarioGradiente, iconoSistema: "checkmark") {
                        let formato = #"^([01][0-9]|2[0-3]):[0-5][0-9]$"#
                        guard diasLocales.allSatisfy({ dia in
                            if !dia.disponible { return true }
                            if dia.horaInicio == nil && dia.horaFin == nil { return true }
                            return dia.horaInicio?.range(of: formato, options: .regularExpression) != nil &&
                                dia.horaFin?.range(of: formato, options: .regularExpression) != nil
                        }) else { viewModel.mensajeError = "Completa inicio y fin en formato HH:mm."; return }
                        viewModel.disponibilidad = diasLocales
                        Task {
                            await viewModel.guardarDisponibilidad()
                            if viewModel.mensajeError == nil { dismiss() }
                        }
                    }
                    .disabled(!cargado || viewModel.estaGuardando)
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
                .padding(.vertical, 10)
            }
            .background(TempoColors.fondo.ignoresSafeArea())
            .navigationTitle("Disponibilidad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(TempoColors.azulTempo)
                    }
                }
            }
            .task {
                await viewModel.cargar()
                if viewModel.mensajeError == nil {
                    diasLocales = DiaSemana.allCases.map { dia in
                        viewModel.disponibilidad.first(where: { $0.diaSemana == dia }) ?? DisponibilidadDia(diaSemana: dia, disponible: false)
                    }
                    cargado = true
                }
            }
        }
    }

    private func tarjetaDia(dia: Binding<DisponibilidadDia>) -> some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(dia.wrappedValue.disponible ? TempoColors.azulTempo : TempoColors.textoApagado)
                        .frame(width: 8, height: 8)
                    Text(dia.wrappedValue.diaSemana.rawValue.capitalized)
                        .font(TempoTypography.cuerpoSecundario.weight(.bold))
                        .foregroundStyle(TempoColors.textoPrincipal)
                }
                Spacer()
                Toggle("", isOn: dia.disponible)
                    .tint(TempoColors.azulTempo)
            }

            if dia.wrappedValue.disponible {
                HStack {
                    TextField("Desde HH:mm", text: Binding(get: { dia.wrappedValue.horaInicio ?? "" }, set: { dia.wrappedValue.horaInicio = $0.isEmpty ? nil : $0 }))
                    TextField("Hasta HH:mm", text: Binding(get: { dia.wrappedValue.horaFin ?? "" }, set: { dia.wrappedValue.horaFin = $0.isEmpty ? nil : $0 }))
                }
                .font(TempoTypography.nota)
                .textFieldStyle(.roundedBorder)
            }
        }
        .padding(14)
        .background(TempoColors.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.03), radius: 5, y: 2)
        .opacity(dia.wrappedValue.disponible ? 1.0 : 0.75)
    }

    private func construirDiasPorDefecto() -> [DisponibilidadDia] {
        DiaSemana.allCases.enumerated().map { index, dia in
            DisponibilidadDia(
                diaSemana: dia,
                disponible: dia != .domingo
            )
        }
    }
}
