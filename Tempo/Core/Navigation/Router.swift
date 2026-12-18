import SwiftUI
import Combine

@MainActor
final class Router: ObservableObject {
    @Published var path = NavigationPath()

    func irA(_ ruta: AppRoute) {
        path.append(ruta)
    }

    func volver() {
        if !path.isEmpty {
            path.removeLast()
        }
    }

    func volverAlInicio() {
        path = NavigationPath()
    }
}
