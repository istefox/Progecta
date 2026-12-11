import Interfaccia
import SwiftUI

/// The main window (proposal §3.1, ticket 0.9): toolbar on top, sidebar, content, inspector.
///
/// Mac and iPad landscape (B7): three columns. iPad portrait or side by side (B8): two columns,
/// the sidebar slides over the content and closes after a choice, the inspector is a
/// half-height sheet. Selection and inspector state live in `ModelloNavigazione`, so turning the
/// iPad keeps both; the inspector state survives relaunches.
struct FinestraPrincipale: View {
    @State private var navigazione = ModelloNavigazione()
    @State private var impostazioniIpadAperte = false
    @State private var colonne: NavigationSplitViewVisibility = .all
    @State private var dimensione: CGSize = .zero
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #else
    @Environment(\.horizontalSizeClass) private var classeSistema
    #endif

    let dati: DatiBarraLaterale

    init(dati: DatiBarraLaterale = .vuoti) {
        self.dati = dati
    }

    private var disposizione: DisposizioneFinestra {
        DisposizioneFinestra.per(piattaforma: .corrente, classe: classe, dimensione: dimensione)
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $colonne) {
            BarraLaterale(selezione: selezioneBarraLaterale, dati: dati, apriImpostazioni: { apriImpostazioni() })
                .navigationSplitViewColumnWidth(larghezzaBarraLaterale)
        } detail: {
            PaginaVuota(destinazione: navigazione.paginaCorrente, apriImpostazioni: { apriImpostazioni() })
                .toolbar(removing: .title)
                .toolbar {
                    ContenutoBarraStrumenti(
                        titolo: navigazione.paginaCorrente.titolo,
                        stato: navigazione.statoBarraStrumenti,
                        disposizione: disposizione,
                        mostraONascondiIspettore: { navigazione.mostraONascondiIspettore() }
                    )
                }
                .toolbarBackground(.gettone(.sfondoFinestra), for: barraDiSistema)
                .toolbarBackgroundVisibility(.visible, for: barraDiSistema)
                .filoSottoBarra()
                .inspector(isPresented: ispettoreInColonna) {
                    Ispettore()
                        .filoSottoBarra()
                        .inspectorColumnWidth(larghezzaIspettore)
                }
        }
        .stileColonne(disposizione)
        // Focus ring and system controls in `accento` (2 pt ring, token `accento`), not the
        // system blue: the app has no AccentColor asset, so the token is applied here.
        .tint(.gettone(.accento))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { dimensione = $0 }
        .task(id: disposizione) {
            // After the first layout pass: set during it, iPadOS shows the sidebar anyway.
            await Task.yield()
            colonne = disposizione == .treColonne ? .all : .detailOnly
        }
        .onChange(of: navigazione.selezione) {
            // Two columns: a change from elsewhere (menu command) closes the sidebar too.
            if disposizione == .dueColonne { colonne = .detailOnly }
        }
        .focusedSceneValue(\.navigazione, navigazione)
        #if os(iOS)
        .ispettoreInBasso(aperto: ispettoreInBasso, altezza: dimensione.height / 2)
        .fullScreenCover(isPresented: $impostazioniIpadAperte) {
            ImpostazioniIpad()
        }
        #endif
    }

    /// Sidebar selection. Two columns: the sidebar slides over the content and closes after a
    /// choice, also when the row chosen is the one already selected (no change for `onChange`).
    private var selezioneBarraLaterale: Binding<Destinazione?> {
        Binding {
            navigazione.selezione
        } set: { nuova in
            navigazione.selezione = nuova
            if disposizione == .dueColonne { colonne = .detailOnly }
        }
    }

    /// Inspector as third column: three columns only. Writes back only on Mac
    /// (`colonnaIspettoreDecide`): on iPad the column closes itself while the device turns,
    /// before the new size is known, and the model must keep the inspector open (ticket 0.9c).
    private var ispettoreInColonna: Binding<Bool> {
        Binding {
            navigazione.ispettoreAperto && disposizione == .treColonne
        } set: { aperto in
            if DisposizioneFinestra.colonnaIspettoreDecide(piattaforma: .corrente, disposizione: disposizione) {
                navigazione.ispettoreAperto = aperto
            }
        }
    }

    /// Inspector from the bottom: two columns only. Writes back only in that layout, so the
    /// switch to three columns never closes it.
    private var ispettoreInBasso: Binding<Bool> {
        Binding {
            navigazione.ispettoreAperto && disposizione == .dueColonne
        } set: { aperto in
            if disposizione == .dueColonne { navigazione.ispettoreAperto = aperto }
        }
    }

    private var classe: ClasseLarghezza? {
        #if os(macOS)
        nil
        #else
        switch classeSistema {
        case .compact: .compatta
        case .regular: .regolare
        default: nil
        }
        #endif
    }

    /// `barra-laterale` (240) on Mac, `barra-laterale-ipad` (320) on iPad.
    private var larghezzaBarraLaterale: CGFloat {
        Piattaforma.corrente == .mac ? Misura.barraLaterale.valore : Misura.barraLateraleIpad.valore
    }

    /// `ispettore` (340) on Mac, `ispettore-ipad` (360) on iPad.
    private var larghezzaIspettore: CGFloat {
        Piattaforma.corrente == .mac ? Misura.ispettore.valore : Misura.ispettoreIpad.valore
    }

    private var barraDiSistema: ToolbarPlacement {
        #if os(macOS)
        .windowToolbar
        #else
        .navigationBar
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

extension View {
    /// 1 pt `separatore` line under the toolbar, as mockups B3, B7 and B8 draw it: the system
    /// bar of macOS 26 and iPadOS 26 has none.
    fileprivate func filoSottoBarra() -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            Rectangle()
                .fill(.gettone(.separatore))
                .frame(height: 1)
                .accessibilityHidden(true)
        }
    }

    /// Three columns side by side (`balanced`); two columns with the sidebar sliding over the
    /// content (`prominentDetail`, mockup B8).
    @ViewBuilder
    fileprivate func stileColonne(_ disposizione: DisposizioneFinestra) -> some View {
        switch disposizione {
        case .treColonne: navigationSplitViewStyle(.balanced)
        case .dueColonne: navigationSplitViewStyle(.prominentDetail)
        }
    }
}
