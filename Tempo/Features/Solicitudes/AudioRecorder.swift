
import Foundation
import AVFoundation
import Combine

@MainActor
final class AudioRecorder: NSObject, ObservableObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    @Published var estaGrabando: Bool = false
    @Published var estaReproduciendo: Bool = false
    @Published var urlGrabacion: URL?
    @Published var duracionSegundos: TimeInterval = 0
    @Published var mensajeError: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?

    func solicitarPermisoMicrofono() async -> Bool {
        if #available(iOS 17.0, *) {
            return await AVAudioApplication.requestRecordPermission()
        } else {
            return await withCheckedContinuation { continuation in
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    func iniciarGrabacion() async {
        mensajeError = nil
        detenerReproduccion()

        let permitido = await solicitarPermisoMicrofono()
        guard permitido else {
            mensajeError = "Permiso de micrófono denegado."
            return
        }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)

            let nombreArchivo = "nota_solicitud_\(UUID().uuidString).m4a"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(nombreArchivo)

            let configuracion: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
            ]

            let nuevoRecorder = try AVAudioRecorder(url: url, settings: configuracion)
            nuevoRecorder.delegate = self
            nuevoRecorder.prepareToRecord()
            nuevoRecorder.record()

            self.recorder = nuevoRecorder
            self.urlGrabacion = url
            self.duracionSegundos = 0
            self.estaGrabando = true
        } catch {
            mensajeError = "No se pudo iniciar la grabación de audio."
        }
    }

    func detenerGrabacion() {
        guard let recorder, estaGrabando else { return }
        duracionSegundos = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        self.estaGrabando = false
    }

    func reproducir(url: URL? = nil) {
        let objetivo = url ?? urlGrabacion
        guard let objetivo else { return }

        detenerGrabacion()
        detenerReproduccion()

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)

            let nuevoPlayer = try AVAudioPlayer(contentsOf: objetivo)
            nuevoPlayer.delegate = self
            nuevoPlayer.prepareToPlay()
            nuevoPlayer.play()

            self.player = nuevoPlayer
            self.estaReproduciendo = true
        } catch {
            mensajeError = "No se pudo reproducir el audio."
        }
    }

    func detenerReproduccion() {
        player?.stop()
        player = nil
        estaReproduciendo = false
    }

    func limpiarGrabacion() {
        detenerGrabacion()
        detenerReproduccion()
        if let url = urlGrabacion {
            try? FileManager.default.removeItem(at: url)
        }
        urlGrabacion = nil
        duracionSegundos = 0
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.estaReproduciendo = false
            self.player = nil
        }
    }
}
