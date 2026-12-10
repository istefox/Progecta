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

/// App entry point. Step 0 only opens an empty window: pages, sidebar and toolbar arrive
/// with later tickets (0.8, 0.9).
@main
struct ProgectaApp: App {
    var body: some Scene {
        WindowGroup {
            FinestraVuota()
        }
    }
}

/// Empty main window.
struct FinestraVuota: View {
    var body: some View {
        Color.clear
            .frame(minWidth: 400, minHeight: 300)
    }
}
