import Interfaccia
import SwiftUI

/// The window toolbar (proposal §3.3, design prompt §6 row 2, mockup B3), built from
/// `ElementoBarraStrumenti.allCases`. The sidebar button (element 1) is the system one of
/// `NavigationSplitView`; the title goes in the leading slot; elements 4 to 12 follow on the
/// trailing side, in table order, after the flexible space (element 3).
struct ContenutoBarraStrumenti: ToolbarContent {
    let titolo: LocalizedStringResource
    let stato: StatoBarraStrumenti
    let disposizione: DisposizioneFinestra
    let mostraONascondiIspettore: @MainActor () -> Void

    /// Elements after the flexible space, in bar order.
    static var elementiAzioni: [ElementoBarraStrumenti] {
        let tutti = ElementoBarraStrumenti.allCases
        guard let spazio = tutti.firstIndex(of: .spazioFlessibile) else { return [] }
        return Array(tutti[tutti.index(after: spazio)...])
    }

    var body: some ToolbarContent {
        ToolbarItem(placement: Self.postoTitolo) {
            TitoloBarra(titolo: titolo)
        }
        .sharedBackgroundVisibility(.hidden)

        // Element 3: the flexible space pushes elements 4 to 12 to the trailing edge. On iPad
        // the bar already keeps the leading and trailing groups apart: an explicit spacer
        // there let the title drift next to the search field after a rotation.
        #if os(macOS)
        ToolbarSpacer(.flexible)
        #endif

        ToolbarItemGroup(placement: Self.postoAzioni) {
            HStack(spacing: Spaziatura.space8.valore) {
                ForEach(Self.elementiAzioni, id: \.self) { elemento in
                    vista(elemento)
                }
            }
        }
        .sharedBackgroundVisibility(.hidden)
    }

    /// Title slot: leading edge, right after the system sidebar button.
    private static var postoTitolo: ToolbarItemPlacement {
        #if os(macOS)
        .navigation
        #else
        .topBarLeading
        #endif
    }

    /// Slot of elements 4 to 12: trailing edge.
    private static var postoAzioni: ToolbarItemPlacement {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    private func vista(_ elemento: ElementoBarraStrumenti) -> some View {
        VistaElementoBarra(
            elemento: elemento,
            stato: stato,
            disposizione: disposizione,
            titolo: titolo,
            mostraONascondiIspettore: mostraONascondiIspettore
        )
    }
}

/// The whole bar drawn as a plain row, for the B3, B7 and B8 previews: a window toolbar does
/// not render in a view preview. `barra-strumenti` (52) on Mac, `barra-strumenti-ipad` (56) on
/// iPad, `sfondo-finestra` background.
struct RigaBarraStrumenti: View {
    let titolo: LocalizedStringResource
    let stato: StatoBarraStrumenti
    let disposizione: DisposizioneFinestra
    var mostraONascondiIspettore: @MainActor () -> Void = {}

    var body: some View {
        HStack(spacing: Spaziatura.space8.valore) {
            ForEach(ElementoBarraStrumenti.allCases, id: \.self) { elemento in
                if elemento == .barraLaterale {
                    PulsanteBarraLateraleAnteprima()
                } else {
                    VistaElementoBarra(
                        elemento: elemento,
                        stato: stato,
                        disposizione: disposizione,
                        titolo: titolo,
                        mostraONascondiIspettore: mostraONascondiIspettore
                    )
                }
            }
        }
        .padding(.horizontal, Spaziatura.space12.valore)
        .frame(height: Piattaforma.corrente == .mac ? Misura.barraStrumenti.valore : Misura.barraStrumentiIpad.valore)
        .background(.gettone(.sfondoFinestra))
        .overlay(alignment: .bottom) {
            Rectangle().fill(.gettone(.separatore)).frame(height: 1)
        }
    }
}

/// Stand-in for the system sidebar button in the preview row: same symbol, no action.
private struct PulsanteBarraLateraleAnteprima: View {
    var body: some View {
        Image(systemName: "sidebar.left")
            .iconaProgecta()
            .foregroundStyle(.gettone(.testoSecondario))
            .frame(
                width: Piattaforma.corrente == .mac ? Misura.controllo.valore : Misura.controlloIpad.valore,
                height: Piattaforma.corrente == .mac ? Misura.controllo.valore : Misura.controlloIpad.valore
            )
            .accessibilityHidden(true)
    }
}
