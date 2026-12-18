import SwiftUI
import AVFoundation

struct AudioPlayerView: View {
    let datos: Data
    @State private var player: AVAudioPlayer?
    @State private var reproduciendo = false
    @State private var progreso = 0.0
    @State private var error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Nota de voz adjunta", systemImage: "waveform").font(.caption.bold())
            HStack {
                Button(action: alternar) {
                    Image(systemName: reproduciendo ? "pause.fill" : "play.fill")
                        .foregroundStyle(.white).frame(width: 42, height: 42).background(TempoColors.degradadoPrincipal, in: Circle())
                }
                ProgressView(value: progreso)
                Text("\(datos.count / 1024) KB").font(.caption2)
            }
            if let error { Text(error).font(.caption).foregroundStyle(.red) }
        }.padding(12).tempoPanel()
            .task(id: reproduciendo) {
                while reproduciendo && !Task.isCancelled {
                    guard let player, player.isPlaying else { reproduciendo = false; progreso = 0; break }
                    progreso = player.duration > 0 ? player.currentTime / player.duration : 0
                    try? await Task.sleep(for: .milliseconds(150))
                }
            }
            .onDisappear { player?.stop() }
    }
    private func alternar() {
        do {
            if let player, player.isPlaying { player.pause(); reproduciendo = false; return }
            if player == nil { player = try AVAudioPlayer(data: datos) }
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            reproduciendo = player?.play() == true
        } catch { self.error = FirebaseMensaje.explicar(error) }
    }
}
