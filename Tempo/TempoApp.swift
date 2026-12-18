import SwiftUI

@main
struct TempoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appContainer = AppContainer()
    @StateObject private var router = Router()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appContainer)
                .environmentObject(appContainer.sessionStore)
                .environmentObject(router)
                .preferredColorScheme(.light)
                .task { appContainer.iniciarSesionListener() }
        }
    }
}
