import SwiftUI
import Dominio
import Archivio
import Sincronizzazione
import Importazione
import Posta
import Voce
import Assistente
import Esportazioni
import Interfaccia

/// App entry point: the main window with sidebar, pages and inspector (ticket 0.8), and on Mac
/// the Settings window. The toolbar arrives with ticket 0.9.
@main
struct ProgectaApp: App {
    var body: some Scene {
        WindowGroup {
            FinestraPrincipale()
        }
        #if os(macOS)
        // First-launch size of the main window: the 1440 × 900 frame of mockups B1 and C26.
        .defaultSize(width: 1440, height: 900)
        #endif
        .commands {
            ComandiNavigazione()
        }
        #if os(macOS)
        Settings {
            FinestraImpostazioni()
        }
        .windowResizability(.contentSize)
        #endif
    }
}
