import Interfaccia
import SwiftUI

/// A page of Step 0 (decision D3 of 10/12/2026): 64 pt header with the item title and an
/// empty actions area on the right, then the centered empty state. No counter under the title,
/// no filters, no segments.
struct PaginaVuota: View {
    let destinazione: Destinazione
    let apriImpostazioni: @MainActor () -> Void

    var body: some View {
        VStack(spacing: 0) {
            IntestazionePagina(titolo: destinazione.titolo)
            if let stato = destinazione.statoVuoto {
                StatoVuoto(icona: stato.icona ?? destinazione.icona, testo: stato.testo, pulsante: pulsante(stato.pulsante))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.gettone(.sfondoContenuto))
    }

    private func pulsante(_ pulsante: StatoVuotoPagina.Pulsante?) -> StatoVuoto.Pulsante? {
        guard let pulsante else { return nil }
        let azione: @MainActor () -> Void = switch pulsante.azione {
        case .nessuna: {}
        case .apriImpostazioni: apriImpostazioni
        }
        return StatoVuoto.Pulsante(pulsante.titolo, primario: pulsante.primario, icona: pulsante.icona, azione: azione)
    }
}

/// Page header, `intestazione-pagina` high: title in `titolo-pagina` on the left, room for the
/// page actions on the right (empty in Step 0).
struct IntestazionePagina: View {
    let titolo: LocalizedStringResource

    var body: some View {
        HStack(spacing: Spaziatura.space12.valore) {
            Text(titolo)
                .stileTesto(.titoloPagina)
                .foregroundStyle(.gettone(.testoPrimario))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spaziatura.space16.valore)
        .frame(height: Misura.intestazionePagina.valore)
    }
}
