import CoreGraphics
import Foundation
import Interfaccia
import Testing
@testable import Progecta

/// The toolbar table of ticket 0.9 (proposal §3.3): order, kind, icon, accessible name.
private let tabella: [(ElementoBarraStrumenti, AspettoElementoBarra, String?, String?)] = [
    (.barraLaterale, .pulsanteIcona, nil, nil),
    (.titolo, .titolo, nil, nil),
    (.spazioFlessibile, .spazioFlessibile, nil, nil),
    (.cerca, .campo, "magnifyingglass", "Cerca"),
    (.cattura, .primario, "plus", "Cattura"),
    (.registraInvio, .contorno, "paperplane", "Registra invio"),
    (.telefonata, .pulsanteIcona, "mic", "Telefonata"),
    (.separatoreIndicatori, .separatore, nil, nil),
    (.posta, .indicatore, "envelope", "Posta"),
    (.icloud, .indicatore, "icloud.slash", "iCloud"),
    (.separatoreIspettore, .separatore, nil, nil),
    (.ispettore, .pulsanteIcona, "sidebar.right", "Ispettore"),
]

@Suite("Toolbar model")
struct BarraStrumentiModelloTests {
    @Test("Twelve elements in the order of the table")
    func ordine() {
        #expect(ElementoBarraStrumenti.allCases == tabella.map(\.0))
    }

    @Test("Each element has the table's kind, icon and accessible name")
    func aspettoIconaNome() {
        for (elemento, aspetto, simbolo, nome) in tabella {
            #expect(elemento.aspetto == aspetto, "\(elemento)")
            #expect(elemento.icona?.simbolo == simbolo, "\(elemento)")
            #expect(elemento.nome.map { Testi.risolvi($0) } == nome, "\(elemento)")
        }
    }

    @Test("The two indicators carry their not-connected state for VoiceOver")
    func statoIndicatori() {
        #expect(ElementoBarraStrumenti.posta.statoAccessibile.map { Testi.risolvi($0) } == "Posta non collegata")
        #expect(ElementoBarraStrumenti.icloud.statoAccessibile.map { Testi.risolvi($0) } == "iCloud non attivo")
        let altri = ElementoBarraStrumenti.allCases.filter { $0 != .posta && $0 != .icloud }
        #expect(altri.allSatisfy { $0.statoAccessibile == nil })
    }

    @Test("Tooltips carry the shortcuts")
    func aiuti() {
        #expect(ElementoBarraStrumenti.cerca.aiuto.map { Testi.risolvi($0) } == "Cerca (Cmd+F)")
        #expect(ElementoBarraStrumenti.cattura.aiuto.map { Testi.risolvi($0) } == "Cattura (Cmd+N)")
        #expect(ElementoBarraStrumenti.ispettore.aiuto.map { Testi.risolvi($0) } == "Ispettore (Cmd+I)")
    }

    @Test("Registra invio is disabled outside a pratica")
    func registraInvioFuori() {
        let stato = StatoBarraStrumenti(dentroUnaPratica: false)
        #expect(!stato.attivo(.registraInvio))
        #expect(ElementoBarraStrumenti.allCases.filter { $0 != .registraInvio }.allSatisfy { stato.attivo($0) })
    }

    @Test("Registra invio is enabled inside a pratica")
    func registraInvioDentro() {
        #expect(StatoBarraStrumenti(dentroUnaPratica: true).attivo(.registraInvio))
    }

    @Test("Two columns: text buttons and the search field become icons, the title stays")
    func soloIcone() {
        #expect(ElementoBarraStrumenti.cattura.mostraTesto(.treColonne))
        #expect(!ElementoBarraStrumenti.cattura.mostraTesto(.dueColonne))
        #expect(!ElementoBarraStrumenti.registraInvio.mostraTesto(.dueColonne))
        #expect(!ElementoBarraStrumenti.cerca.mostraTesto(.dueColonne))
        #expect(ElementoBarraStrumenti.titolo.mostraTesto(.dueColonne))
    }
}

@Suite("Toolbar state in the navigation model")
@MainActor
struct BarraStrumentiNavigazioneTests {
    @Test("Outside a pratica by default, so Registra invio starts disabled")
    func predefinito() throws {
        let nome = "ProgectaTests.\(UUID().uuidString)"
        let preferenze = try #require(UserDefaults(suiteName: nome))
        defer { preferenze.removePersistentDomain(forName: nome) }
        let modello = ModelloNavigazione(preferenze: preferenze)
        #expect(!modello.dentroUnaPratica)
        #expect(!modello.statoBarraStrumenti.attivo(.registraInvio))
        modello.dentroUnaPratica = true
        #expect(modello.statoBarraStrumenti.attivo(.registraInvio))
    }
}

@Suite("Window layout rule")
struct DisposizioneFinestraTests {
    @Test("Mac: always three columns")
    func mac() {
        #expect(DisposizioneFinestra.per(piattaforma: .mac, classe: nil, dimensione: CGSize(width: 900, height: 1200)) == .treColonne)
    }

    @Test("iPad regular width in landscape: three columns")
    func ipadOrizzontale() {
        #expect(DisposizioneFinestra.per(piattaforma: .ipad, classe: .regolare, dimensione: CGSize(width: 1376, height: 1032)) == .treColonne)
    }

    @Test("iPad in portrait: two columns")
    func ipadVerticale() {
        #expect(DisposizioneFinestra.per(piattaforma: .ipad, classe: .regolare, dimensione: CGSize(width: 1032, height: 1376)) == .dueColonne)
    }

    @Test("iPad compact width, side by side: two columns")
    func ipadCompatto() {
        #expect(DisposizioneFinestra.per(piattaforma: .ipad, classe: .compatta, dimensione: CGSize(width: 500, height: 1032)) == .dueColonne)
    }

    @Test("iPad side by side, regular but taller than wide: two columns")
    func ipadAffiancato() {
        #expect(DisposizioneFinestra.per(piattaforma: .ipad, classe: .regolare, dimensione: CGSize(width: 910, height: 1032)) == .dueColonne)
    }

    @Test("Mac: changes written by the inspector column reach the model, as before 0.9c")
    func colonnaIspettoreMac() {
        #expect(DisposizioneFinestra.colonnaIspettoreDecide(piattaforma: .mac, disposizione: .treColonne))
    }

    @Test("iPad: the column closing itself while turning never closes the inspector (0.9c)")
    func colonnaIspettoreIpad() {
        // Landscape to portrait: the column writes false while the layout still reads three columns.
        #expect(!DisposizioneFinestra.colonnaIspettoreDecide(piattaforma: .ipad, disposizione: .treColonne))
        #expect(!DisposizioneFinestra.colonnaIspettoreDecide(piattaforma: .ipad, disposizione: .dueColonne))
    }
}
