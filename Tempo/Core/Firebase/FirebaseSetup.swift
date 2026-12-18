import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

enum FirebaseSetup {

    private static let secundariaAppName = "TempoSecondaryAuthApp"
    private static var configurada = false

    static func configurarSiHaceFalta() {
        guard !configurada else { return }

        // Esta es la única función que configura la instancia principal.
        // Consultar FirebaseApp.app() antes de configurarla emite I-COR000003.
        FirebaseApp.configure()

        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(
            sizeBytes: NSNumber(value: FirestoreCacheSizeUnlimited)
        )

        Firestore.firestore().settings = settings
        configurada = true
        #if DEBUG
        print("[Tempo] Firebase inicializado correctamente.")
        #endif
    }

    static func authSecundario() throws -> Auth {
        configurarSiHaceFalta()

        if let existing = FirebaseApp.app(name: secundariaAppName) {
            return Auth.auth(app: existing)
        }

        guard let defaultOptions = FirebaseApp.app()?.options else {
            throw TempoError.datosInvalidos("No hay opciones de Firebase configuradas.")
        }

        let secondaryOptions = FirebaseOptions(
            googleAppID: defaultOptions.googleAppID,
            gcmSenderID: defaultOptions.gcmSenderID
        )

        secondaryOptions.apiKey = defaultOptions.apiKey
        secondaryOptions.projectID = defaultOptions.projectID
        secondaryOptions.storageBucket = defaultOptions.storageBucket
        secondaryOptions.bundleID = defaultOptions.bundleID

        FirebaseApp.configure(
            name: secundariaAppName,
            options: secondaryOptions
        )

        guard let secondaryApp = FirebaseApp.app(name: secundariaAppName) else {
            throw TempoError.datosInvalidos("No se pudo inicializar la instancia secundaria de Firebase.")
        }

        return Auth.auth(app: secondaryApp)
    }
}
