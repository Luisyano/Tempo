import SwiftUI

struct WeekStripView: View {
    @Binding var fechaSeleccionada: Date
    var diasConTurnos: [Date] = []

    private var calendar: Calendar { var c = Calendar.current; c.firstWeekday = 2; return c }
    private let diasSemana = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { indice in
                let fecha = fechaParaIndice(indice)
                let esSeleccionado = calendar.isDate(fecha, inSameDayAs: fechaSeleccionada)
                let tieneTurno = diasConTurnos.contains { calendar.isDate($0, inSameDayAs: fecha) }

                Button {
                    fechaSeleccionada = fecha
                } label: {
                    VStack(spacing: 5) {
                        Text(diasSemana[indice])
                            .font(.system(size: 10, weight: .semibold))

                        Text("\(calendar.component(.day, from: fecha))")
                            .font(.system(size: 17, weight: .bold))

                        Circle()
                            .fill(tieneTurno ? (esSeleccionado ? Color.white : TempoColors.azulTempo) : Color.clear)
                            .frame(width: 6, height: 6)
                    }
                    .foregroundStyle(esSeleccionado ? Color.white : TempoColors.textoSecundario)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if esSeleccionado {
                            TempoColors.degradadoPrincipal
                        } else {
                            Color.clear
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(TempoColors.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
    }

    private func fechaParaIndice(_ indice: Int) -> Date {
        let inicioSemana = calendar.dateInterval(of: .weekOfYear, for: fechaSeleccionada)?.start ?? Date()
        return calendar.date(byAdding: .day, value: indice, to: inicioSemana) ?? Date()
    }
}
