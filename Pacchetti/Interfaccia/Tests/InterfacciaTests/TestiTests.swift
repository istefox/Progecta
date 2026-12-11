import Foundation
import Testing
import Dominio
@testable import Interfaccia

/// Value used when a key is missing from the compiled catalog: never a real text.
private let mancante = "§CHIAVE MANCANTE§"

/// Text of `chiave` in the compiled catalog of the package bundle, or `mancante`. Does not go
/// through the default values written in `Testi`, so it proves the catalog itself is loaded.
private func dalCatalogo(_ chiave: String) -> String {
    Testi.bundle.localizedString(forKey: chiave, value: mancante, table: nil)
}

/// Every entry of point 3 of ticket 0.7, with the exact words of the proposal.
private let vociAttese: [(String, String)] = [
    ("barraLaterale.oggi", "Oggi"),
    ("barraLaterale.pratiche", "Pratiche"),
    ("barraLaterale.inArrivo", "In arrivo"),
    ("barraLaterale.avanzamento", "Avanzamento"),
    ("barraLaterale.registroInvii", "Registro invii"),
    ("barraLaterale.daRiconfermare", "Da riconfermare"),
    ("barraLaterale.cartaNonAllineata", "Carta non allineata"),
    ("barraLaterale.catalogo", "Catalogo"),
    ("barraLaterale.anagrafiche", "Anagrafiche"),
    ("barraLaterale.cestino", "Cestino"),
    ("barraLaterale.impostazioni", "Impostazioni"),
    ("barraLaterale.gruppo.controlli", "Controlli"),
    ("barraLaterale.gruppo.archivio", "Archivio"),
    ("barraLaterale.gruppo.recenti", "Recenti"),
    ("barraStrumenti.cerca", "Cerca"),
    ("barraStrumenti.cattura", "+ Cattura"),
    ("barraStrumenti.registraInvio", "Registra invio"),
    ("formattatori.giorniDiAttesa", "da %lld g"),
    ("formattatori.giro", "giro %lld"),
]

@Suite("Italian string catalog")
struct CatalogoTests {
    @Test("The compiled catalog holds every entry of point 3 with the exact words", arguments: vociAttese)
    func vociDelCatalogo(chiave: String, testo: String) {
        #expect(dalCatalogo(chiave) == testo)
    }

    @Test("The catalog source file holds every entry of point 3, in Italian only")
    func fileSorgente() throws {
        let url = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Sources/Interfaccia/Risorse/Localizable.xcstrings")
        let dati = try Data(contentsOf: url)
        let radice = try #require(try JSONSerialization.jsonObject(with: dati) as? [String: Any])
        #expect(radice["sourceLanguage"] as? String == "it")
        let voci = try #require(radice["strings"] as? [String: [String: Any]])
        for (chiave, testo) in vociAttese {
            let localizzazioni = voci[chiave]?["localizations"] as? [String: [String: Any]]
            #expect(localizzazioni.map { Set($0.keys) } == ["it"], "\(chiave)")
            let unita = localizzazioni?["it"]?["stringUnit"] as? [String: Any]
            #expect(unita?["value"] as? String == testo, "\(chiave)")
        }
    }

    @Test("Sidebar and toolbar accessors resolve to the catalog text")
    func accessori() {
        #expect(Testi.risolvi(Testi.BarraLaterale.oggi) == "Oggi")
        #expect(Testi.risolvi(Testi.BarraLaterale.cartaNonAllineata) == "Carta non allineata")
        #expect(Testi.risolvi(Testi.BarraLaterale.gruppoRecenti) == "Recenti")
        #expect(Testi.risolvi(Testi.BarraStrumenti.cattura) == "+ Cattura")
        #expect(Testi.risolvi(Testi.BarraStrumenti.registraInvio) == "Registra invio")
    }

    @Test("Every Fase name passes through the catalog and equals the Dominio name", arguments: Fase.allCases)
    func fasi(fase: Fase) {
        #expect(dalCatalogo(Testi.nome(fase).key) == fase.nome)
        #expect(Testi.risolvi(Testi.nome(fase)) == fase.nome)
    }

    @Test("Every Esito name passes through the catalog", arguments: TipoEsito.allCases)
    func esiti(esito: TipoEsito) {
        #expect(dalCatalogo(Testi.nome(esito).key) == esito.nome)
        #expect(Testi.risolvi(Testi.nome(esito)) == esito.nome)
    }

    @Test("Every Palla name passes through the catalog", arguments: TipoPalla.allCases)
    func palle(palla: TipoPalla) {
        #expect(dalCatalogo(Testi.nome(palla).key) == palla.nome)
        #expect(Testi.risolvi(Testi.nome(palla)) == palla.nome)
    }

    @Test("Every Natura name passes through the catalog", arguments: Natura.allCases)
    func nature(natura: Natura) {
        #expect(dalCatalogo(Testi.nome(natura).key) == natura.nome)
        #expect(Testi.risolvi(Testi.nome(natura)) == natura.nome)
    }

    @Test("Ten Fase entries, five Esito, five Palla, six Natura")
    func conteggi() {
        #expect(Set(Fase.allCases.map { Testi.nome($0).key }).count == 10)
        #expect(Set(TipoEsito.allCases.map { Testi.nome($0).key }).count == 5)
        #expect(Set(TipoPalla.allCases.map { Testi.nome($0).key }).count == 5)
        #expect(Set(Natura.allCases.map { Testi.nome($0).key }).count == 6)
    }
}

@Suite("Process language and region")
struct LinguaDelProcessoTests {
    /// Prints what the process runs with, so a run with `-testLanguage en -testRegion US` (or
    /// `LANG=en_US.UTF-8`) shows in its log that the setting took effect.
    @Test("Formatters do not depend on the process locale")
    func localeDelProcesso() {
        print("Locale.current = \(Locale.current.identifier), preferredLanguages = \(Locale.preferredLanguages)")
        #expect(FormatoItaliano.numero(1250.5, decimali: 2) == "1.250,50")
        #expect(FormatoItaliano.giorniDiAttesa(3) == "da 3 g")
        #expect(Testi.risolvi(Testi.BarraLaterale.impostazioni) == "Impostazioni")
    }
}
