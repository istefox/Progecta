import Interfaccia
import SwiftUI

/// Menu commands of this step (proposal §3.4): "Ispettore" Cmd+I in the View menu, "Oggi" Cmd+0
/// in the sidebar group. They act on the window in front.
struct ComandiNavigazione: Commands {
    @FocusedValue(\.navigazione) private var navigazione

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Button {
                navigazione?.mostraONascondiIspettore()
            } label: {
                Text(Testi.Comandi.ispettore)
            }
            .keyboardShortcut("i", modifiers: .command)
            .disabled(navigazione == nil)

            Button {
                navigazione?.vaiAOggi()
            } label: {
                Text(Testi.BarraLaterale.oggi)
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(navigazione == nil)
        }
    }
}
