import Foundation
import Network

final class NetworkMonitor {
    static let shared = NetworkMonitor()
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.tempo.networkmonitor")
    private let lock = NSLock()
    private var conectado = true
    private let onChange: ((Bool) -> Void)?
    var estaConectado: Bool {
        lock.lock(); defer { lock.unlock() }
        return conectado
    }

    init(onChange: ((Bool) -> Void)? = nil) {
        self.onChange = onChange
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            let valor = path.status == .satisfied
            self.lock.lock()
            self.conectado = valor
            self.lock.unlock()
            DispatchQueue.main.async { self.onChange?(valor) }
        }
        monitor.start(queue: queue)
    }
    deinit { monitor.cancel() }
}
