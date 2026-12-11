import Interfaccia
import SwiftUI

/// Settings container of Step 0 (proposal §3.6): the section list on the left, 220 pt wide and
/// empty, the section on the right, empty. The sections arrive with their own tickets.
struct ContenitoreImpostazioni: View {
    var body: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: Misura.impostazioniElenco.valore)
                .frame(maxHeight: .infinity)
                .background(.gettone(.sfondoLaterale))
            Rectangle()
                .fill(.gettone(.separatore))
                .frame(width: 1)
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.gettone(.sfondoContenuto))
        }
    }
}

#if os(macOS)
/// Mac: separate window, `impostazioni-larghezza` × `impostazioni-altezza`.
struct FinestraImpostazioni: View {
    var body: some View {
        ContenitoreImpostazioni()
            .frame(width: Misura.impostazioniLarghezza.valore, height: Misura.impostazioniAltezza.valore)
    }
}
#else
/// iPad: full page over the window, with a close button.
struct ImpostazioniIpad: View {
    @Environment(\.dismiss) private var chiudi

    var body: some View {
        NavigationStack {
            ContenitoreImpostazioni()
                .navigationTitle(Text(Testi.BarraLaterale.impostazioni))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { chiudi() } label: { Text(Testi.Comandi.chiudi) }
                    }
                }
        }
    }
}
#endif
