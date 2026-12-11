import Foundation
import Interfaccia
import Testing
@testable import Progecta

/// The sidebar table of ticket 0.8 (proposal §3.2): order, text, icon, group, counter.
private let tabella: [(Destinazione, String, String, GruppoBarraLaterale, Bool)] = [
    (.oggi, "Oggi", "sun.max", .principale, true),
    (.pratiche, "Pratiche", "folder", .principale, true),
    (.inArrivo, "In arrivo", "tray.and.arrow.down", .principale, true),
    (.avanzamento, "Avanzamento", "chart.bar.xaxis", .principale, false),
    (.registroInvii, "Registro invii", "paperplane", .principale, false),
    (.daRiconfermare, "Da riconfermare", "arrow.triangle.2.circlepath", .controlli, true),
    (.cartaNonAllineata, "Carta non allineata", "exclamationmark.triangle", .controlli, true),
    (.catalogo, "Catalogo", "shippingbox", .archivio, false),
    (.anagrafiche, "Anagrafiche", "person.2", .archivio, false),
    (.cestino, "Cestino", "trash", .archivio, false),
    (.impostazioni, "Impostazioni", "gearshape", .fondo, false),
]

@Suite("Sidebar model")
struct BarraLateraleModelloTests {
    @Test("The items follow the table: same order and same text")
    func ordineETesto() {
        #expect(Destinazione.allCases == tabella.map(\.0))
        #expect(Destinazione.allCases.map { Testi.risolvi($0.titolo) } == tabella.map(\.1))
    }

    @Test("Each item has the table's icon, group and counter")
    func iconeGruppiContatori() {
        for (destinazione, _, simbolo, gruppo, contatore) in tabella {
            #expect(destinazione.icona.simbolo == simbolo, "\(destinazione)")
            #expect(destinazione.gruppo == gruppo, "\(destinazione)")
            #expect(destinazione.haContatore == contatore, "\(destinazione)")
        }
    }

    @Test("Groups: untitled first group, then Controlli and Archivio, Impostazioni alone at the bottom")
    func gruppi() {
        #expect(GruppoBarraLaterale.principale.titolo == nil)
        #expect(GruppoBarraLaterale.controlli.titolo.map(Testi.risolvi) == "Controlli")
        #expect(GruppoBarraLaterale.archivio.titolo.map(Testi.risolvi) == "Archivio")
        #expect(GruppoBarraLaterale.fondo.destinazioni == [.impostazioni])
    }

    @Test("Counters start at zero, only on the five items that have one")
    func contatoriAZero() {
        let dati = DatiBarraLaterale.vuoti
        for destinazione in Destinazione.allCases {
            #expect(dati.contatore(destinazione) == (destinazione.haContatore ? 0 : nil), "\(destinazione)")
        }
        #expect(dati.filtriSalvati.isEmpty)
        #expect(dati.recenti.isEmpty)
        #expect(!dati.postaNonCollegata)
    }
}

@Suite("Pages")
struct PagineTests {
    @Test("Every destination but Impostazioni has a page with an empty state")
    func ognunaHaUnaPagina() {
        #expect(Destinazione.pagine.count == 10)
        for destinazione in Destinazione.pagine {
            #expect(destinazione.statoVuoto != nil, "\(destinazione)")
        }
        #expect(Destinazione.impostazioni.statoVuoto == nil)
    }

    @Test("Step 0 empty-state texts and buttons (decisions of 10/12/2026 and D3)")
    func testiDecisi() {
        let attesi: [Destinazione: (String, String?)] = [
            .oggi: ("Niente in sospeso.", nil),
            .pratiche: ("Nessuna pratica. Creane una, oppure trascina qui una mail o un file.", "Nuova pratica"),
            .inArrivo: ("La posta non è collegata.", "Apri Impostazioni"),
            .avanzamento: ("Nessuna pratica da mostrare.", nil),
            .registroInvii: ("Nessun invio registrato. Gli invii compaiono qui quando li confermi in una pratica.", nil),
            .daRiconfermare: ("Niente da riconfermare.", nil),
            .cartaNonAllineata: ("Tutti i disegni in reparto corrispondono alla revisione approvata.", nil),
            .catalogo: ("Il catalogo è vuoto. Importa i prodotti da Vibiso o da un CSV, oppure creane uno.", "Importa da Vibiso"),
            .anagrafiche: ("Nessun cliente.", "Nuovo"),
            .cestino: ("Il cestino è vuoto. Gli elementi eliminati restano qui 30 giorni.", nil),
        ]
        for destinazione in Destinazione.pagine {
            let stato = destinazione.statoVuoto
            #expect(stato.map { Testi.risolvi($0.testo) } == attesi[destinazione]?.0, "\(destinazione)")
            #expect(stato?.pulsante.map { Testi.risolvi($0.titolo) } == attesi[destinazione]?.1, "\(destinazione)")
        }
        #expect(Destinazione.inArrivo.statoVuoto?.pulsante?.azione == .apriImpostazioni)
        #expect(Destinazione.inArrivo.statoVuoto?.icona?.simbolo == "envelope")
        let senzaGlifoProprio = Destinazione.pagine.filter { $0 != .inArrivo && $0.statoVuoto?.icona != nil }
        #expect(senzaGlifoProprio.isEmpty)
    }
}

@Suite("Navigation model")
@MainActor
struct ModelloNavigazioneTests {
    /// Runs `corpo` with a fresh preferences domain and removes it afterwards, so no test leaves
    /// a `ProgectaTests.*` domain behind.
    private func conPreferenzeVuote(_ corpo: (UserDefaults) throws -> Void) rethrows {
        let nome = "ProgectaTests.\(UUID().uuidString)"
        guard let preferenze = UserDefaults(suiteName: nome) else {
            Issue.record("Cannot create the preferences domain \(nome)")
            return
        }
        defer { preferenze.removePersistentDomain(forName: nome) }
        try corpo(preferenze)
    }

    @Test("The initial selection is Oggi")
    func selezioneIniziale() {
        conPreferenzeVuote { preferenze in
            let modello = ModelloNavigazione(preferenze: preferenze)
            #expect(modello.selezione == .oggi)
            #expect(modello.paginaCorrente == .oggi)
        }
    }

    @Test("Cmd+0 goes back to Oggi")
    func vaiAOggi() {
        conPreferenzeVuote { preferenze in
            let modello = ModelloNavigazione(preferenze: preferenze)
            modello.selezione = .cestino
            modello.vaiAOggi()
            #expect(modello.selezione == .oggi)
        }
    }

    @Test("Cmd+I toggles the inspector and the state survives a relaunch")
    func ispettorePersistente() {
        conPreferenzeVuote { preferenze in
            let primo = ModelloNavigazione(preferenze: preferenze)
            #expect(primo.ispettoreAperto)
            primo.mostraONascondiIspettore()
            #expect(!primo.ispettoreAperto)
            #expect(!ModelloNavigazione(preferenze: preferenze).ispettoreAperto)
            primo.mostraONascondiIspettore()
            #expect(ModelloNavigazione(preferenze: preferenze).ispettoreAperto)
        }
    }
}
