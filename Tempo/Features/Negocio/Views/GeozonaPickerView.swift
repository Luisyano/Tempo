import SwiftUI
import MapKit
import CoreLocation

struct GeozonaPickerView: View {
    let nombre: String
    @Binding var latitud: String
    @Binding var longitud: String
    @Binding var radio: String
    @Environment(\.dismiss) private var dismiss
    @State private var centro: CLLocationCoordinate2D?
    @State private var posicion: MapCameraPosition = .automatic
    @State private var metros = 200.0
    @State private var error: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 15) {
                    if let centro {
                        Map(position: $posicion) {
                            MapCircle(center: centro, radius: metros).foregroundStyle(TempoColors.azulTempo.opacity(0.18))
                            Marker(nombre, coordinate: centro)
                        }.frame(height: 320).clipShape(RoundedRectangle(cornerRadius: 18))
                            .onMapCameraChange(frequency: .onEnd) { contexto in
                                self.centro = contexto.region.center
                            }
                        Text("Desplaza el mapa para centrar la sede.").font(.caption).foregroundStyle(TempoColors.textoSecundario)
                    } else {
                        TempoInfoNote(texto: "Indica la ubicación real antes de configurar la zona.", icono: "location")
                    }
                    Button {
                        Task {
                            do {
                                let l = try await LocationService().obtenerUbicacionActual()
                                ubicar(l.coordinate)
                            } catch { self.error = FirebaseMensaje.explicar(error) }
                        }
                    } label: { Label("Usar mi ubicación actual", systemImage: "location.fill") }
                    VStack(alignment: .leading) {
                        LabeledContent("Radio de marcación", value: "\(Int(metros)) m")
                        Slider(value: $metros, in: 50...500, step: 10)
                        HStack { Text("50 m"); Spacer(); Text("500 m") }.font(.caption)
                        if let centro { Text(String(format: "Lat %.5f · Lon %.5f", centro.latitude, centro.longitude)).font(.caption) }
                    }.padding(16).tempoPanel()
                    if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                    TempoButton(titulo: "Confirmar geozona", iconoSistema: "checkmark") {
                        guard let centro else { return }
                        latitud = String(centro.latitude); longitud = String(centro.longitude); radio = String(metros)
                        dismiss()
                    }.disabled(centro == nil)
                }.padding(20)
            }.background(TempoColors.fondo).navigationTitle("Geozona del negocio").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Cancelar") { dismiss() } }
                .onAppear {
                    metros = min(500, max(50, Double(radio) ?? 200))
                    if let lat = Double(latitud), let lon = Double(longitud), (-90...90).contains(lat), (-180...180).contains(lon) {
                        ubicar(CLLocationCoordinate2D(latitude: lat, longitude: lon))
                    }
                }
        }
    }
    private func ubicar(_ coordenada: CLLocationCoordinate2D) {
        centro = coordenada
        posicion = .region(MKCoordinateRegion(center: coordenada, latitudinalMeters: 1400, longitudinalMeters: 1400))
    }
}
