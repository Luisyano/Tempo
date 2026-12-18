import Foundation
import CoreLocation

@MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?
    private var authContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func solicitarPermisoSiHaceFalta() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    func obtenerUbicacionActual() async throws -> CLLocation {
        var status = manager.authorizationStatus
        if status == .notDetermined {
            status = await solicitarAutorizacionYEsperar()
        }

        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            break
        case .denied, .restricted, .notDetermined:
            throw TempoError.sinPermiso
        @unknown default:
            throw TempoError.sinPermiso
        }

        return try await withCheckedThrowingContinuation { continuation in
            self.locationContinuation?.resume(throwing: TempoError.datosInvalidos("Solicitud de ubicación reemplazada."))
            self.locationContinuation = continuation
            manager.requestLocation()
        }
    }

    private func solicitarAutorizacionYEsperar() async -> CLAuthorizationStatus {
        await withCheckedContinuation { continuation in
            self.authContinuation = continuation
            manager.requestWhenInUseAuthorization()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard status != .notDetermined else { return }
            self.authContinuation?.resume(returning: status)
            self.authContinuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            if location.horizontalAccuracy < 0 || location.horizontalAccuracy > 50 || abs(location.timestamp.timeIntervalSinceNow) > 60 {
                self.locationContinuation?.resume(throwing: TempoError.datosInvalidos("GPS impreciso. Intenta de nuevo o registra el respaldo manual."))
            } else {
                self.locationContinuation?.resume(returning: location)
            }
            self.locationContinuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.locationContinuation?.resume(throwing: error)
            self.locationContinuation = nil
        }
    }
}
