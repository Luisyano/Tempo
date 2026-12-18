import SwiftUI
import AVFoundation

struct NotaVoz {
    let datos: Data
    let segundos: Int
}

struct AudioRecorderView: View {
    @Environment(\.dismiss) private var dismiss
    var onConfirmar: (NotaVoz) -> Void
    @State private var recorder: AVAudioRecorder?
    @State private var archivo: URL?
    @State private var nota: NotaVoz?
    @State private var grabando = false
    @State private var segundos = 0.0
    @State private var error: String?
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Nota de voz (opcional)").font(.title2.bold())
                Text("Máximo 1 minuto · La grabación se adjunta al enviar.").font(.subheadline).foregroundStyle(TempoColors.textoSecundario)
                VStack(spacing: 14) {
                    TempoBadge(texto: grabando ? "Grabando..." : (nota != nil ? "Audio listo" : "Sin grabación"), tipo: grabando ? .error : .info)
                    Image(systemName: "waveform").font(.system(size: 60)).foregroundStyle(grabando ? TempoColors.rojoError : TempoColors.azulTempo)
                    ProgressView(value: segundos, total: 60)
                    Text(String(format: "%02d:%02d / 01:00", Int(segundos) / 60, Int(segundos) % 60)).font(.title3.monospacedDigit())
                    Button {
                        if grabando { finalizar() } else { Task { await iniciar() } }
                    } label: {
                        Image(systemName: grabando ? "stop.fill" : "mic.fill").font(.title).foregroundStyle(.white)
                            .frame(width: 65, height: 65).background(TempoColors.rojoError, in: Circle())
                    }
                }.padding(20).tempoPanel()
                if let nota {
                    AudioPlayerView(datos: nota.datos)
                    TempoButton(titulo: "Adjuntar nota de voz", iconoSistema: "checkmark.circle") { onConfirmar(nota); dismiss() }
                    Button("Descartar audio", role: .destructive) { limpiar() }
                }
                if let error { TempoInfoNote(texto: error, color: TempoColors.rojoError) }
                Spacer()
            }.padding(20).background(TempoColors.fondo).navigationTitle("Grabar nota de voz")
                .toolbar { Button("Cancelar") { dismiss() } }
                .task(id: grabando) {
                    while grabando && !Task.isCancelled {
                        if let recorder {
                            if !recorder.isRecording { finalizar(); break }
                            segundos = min(60, recorder.currentTime)
                            if segundos >= 59.9 { finalizar(); break }
                        }
                        try? await Task.sleep(for: .milliseconds(200))
                    }
                }
                .onDisappear { limpiar() }
        }
    }

    private func iniciar() async {
        limpiar(); error = nil
        let permitido = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
        }
        guard permitido else { error = "Permiso de micrófono no concedido."; return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: .defaultToSpeaker)
            try session.setActive(true)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("m4a")
            archivo = url
            let r = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 22050.0,
                AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 32_000
            ])
            guard r.record(forDuration: 60) else { throw TempoError.datosInvalidos("No se pudo iniciar el micrófono.") }
            recorder = r; grabando = true
        } catch { self.error = FirebaseMensaje.explicar(error); limpiar() }
    }
    private func finalizar() {
        guard let recorder, let archivo else { return }
        let duracion = min(60, max(1, Int(ceil(max(segundos, recorder.currentTime)))))
        recorder.stop(); grabando = false; self.recorder = nil
        do {
            let data = try Data(contentsOf: archivo)
            try MediaService().validarAudio(data: data, duracionSegundos: duracion)
            nota = NotaVoz(datos: data, segundos: duracion); segundos = Double(duracion)
        } catch { self.error = FirebaseMensaje.explicar(error) }
    }
    private func limpiar() {
        recorder?.stop(); recorder = nil; grabando = false; nota = nil; segundos = 0
        if let archivo { try? FileManager.default.removeItem(at: archivo) }
        archivo = nil
    }
}
