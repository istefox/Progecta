import Interfaccia
import SwiftUI

// Previews of ticket 0.9: B3 toolbar (outside a pratica), B7 iPad landscape, B8 iPad portrait
// with the sidebar over the content and with the inspector panel. B7 and B8 are compared on
// structure only (decision R10): they compose the same views the window uses.

private let fuoriDaUnaPratica = StatoBarraStrumenti(dentroUnaPratica: false)

#Preview("B3 Barra strumenti, fuori da una pratica") {
    RigaBarraStrumenti(titolo: Destinazione.oggi.titolo, stato: fuoriDaUnaPratica, disposizione: .treColonne)
        .frame(width: 1280)
}

#Preview("B3 Barra strumenti, scuro") {
    RigaBarraStrumenti(titolo: Destinazione.oggi.titolo, stato: fuoriDaUnaPratica, disposizione: .treColonne)
        .frame(width: 1280)
        .preferredColorScheme(.dark)
}

/// B7: three columns side by side, sidebar 320, inspector 360.
private struct AnteprimaB7: View {
    @State private var selezione: Destinazione? = .oggi

    var body: some View {
        VStack(spacing: 0) {
            RigaBarraStrumenti(titolo: Destinazione.oggi.titolo, stato: fuoriDaUnaPratica, disposizione: .treColonne)
            HStack(spacing: 0) {
                BarraLaterale(selezione: $selezione, dati: DatiAnteprimaB2.dati(), apriImpostazioni: {})
                    .frame(width: Misura.barraLateraleIpad.valore)
                PaginaVuota(destinazione: .oggi, apriImpostazioni: {})
                Ispettore()
                    .frame(width: Misura.ispettoreIpad.valore)
            }
        }
        .frame(width: 1376, height: 1032)
    }
}

#Preview("B7 iPad orizzontale") { AnteprimaB7() }
#Preview("B7 iPad orizzontale, scuro") { AnteprimaB7().preferredColorScheme(.dark) }

/// B8: two columns, icon-only toolbar; either the sidebar over the content or the inspector
/// panel from the bottom.
private struct AnteprimaB8: View {
    enum Variante { case laterale, ispettore }
    let variante: Variante
    @State private var selezione: Destinazione? = .oggi

    var body: some View {
        VStack(spacing: 0) {
            RigaBarraStrumenti(titolo: Destinazione.oggi.titolo, stato: fuoriDaUnaPratica, disposizione: .dueColonne)
            PaginaVuota(destinazione: .oggi, apriImpostazioni: {})
        }
        .overlay(alignment: .leading) {
            if variante == .laterale {
                BarraLaterale(selezione: $selezione, dati: DatiAnteprimaB2.dati(), apriImpostazioni: {})
                    .frame(width: Misura.barraLateraleIpad.valore)
            }
        }
        .overlay(alignment: .bottom) {
            if variante == .ispettore {
                PannelloIspettore(altezza: 688) {}
            }
        }
        .frame(width: 1032, height: 1376)
    }
}

#Preview("B8 iPad verticale, barra laterale") { AnteprimaB8(variante: .laterale) }
#Preview("B8 iPad verticale, barra laterale, scuro") { AnteprimaB8(variante: .laterale).preferredColorScheme(.dark) }
#Preview("B8 iPad verticale, ispettore") { AnteprimaB8(variante: .ispettore) }
#Preview("B8 iPad verticale, ispettore, scuro") { AnteprimaB8(variante: .ispettore).preferredColorScheme(.dark) }
