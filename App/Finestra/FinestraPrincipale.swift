import Interfaccia
import SwiftUI

/// The main window (proposal §3.1): sidebar 240, content, inspector 340. The inspector is the
/// third column, shown and hidden with Cmd+I; its state survives relaunches.
struct FinestraPrincipale: View {
    @State private var navigazione = ModelloNavigazione()
    @State private var impostazioniIpadAperte = false
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif

    let dati: DatiBarraLaterale

    init(dati: DatiBarraLaterale = .vuoti) {
        self.dati = dati
    }

    var body: some View {
        NavigationSplitView {
            BarraLaterale(selezione: $navigazione.selezione, dati: dati, apriImpostazioni: { apriImpostazioni() })
                .navigationSplitViewColumnWidth(
                    min: Misura.barraLaterale.valore,
                    ideal: Misura.barraLaterale.valore,
                    max: Misura.barraLaterale.valore
                )
        } detail: {
            PaginaVuota(destinazione: navigazione.paginaCorrente, apriImpostazioni: { apriImpostazioni() })
                .inspector(isPresented: $navigazione.ispettoreAperto) {
                    Ispettore()
                        .inspectorColumnWidth(
                            min: Misura.ispettore.valore,
                            ideal: Misura.ispettore.valore,
                            max: Misura.ispettore.valore
                        )
                }
        }
        .focusedSceneValue(\.navigazione, navigazione)
        #if os(iOS)
        .fullScreenCover(isPresented: $impostazioniIpadAperte) {
            ImpostazioniIpad()
        }
        #endif
    }

    private func apriImpostazioni() {
        #if os(macOS)
        openSettings()
        #else
        impostazioniIpadAperte = true
        #endif
    }
}

/// Third column, empty in this step: only its background.
private struct Ispettore: View {
    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.gettone(.sfondoIspettore))
    }
}
