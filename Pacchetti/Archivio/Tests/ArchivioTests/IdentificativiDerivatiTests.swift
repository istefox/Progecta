import Foundation
import SQLiteData
import Testing
@testable import Archivio

@Suite("Deterministic identifiers (UUID version 5)")
struct IdentificativiDerivatiTests {
    @Test("Public check value: DNS namespace and python.org")
    func valorePubblico() throws {
        let dns = try #require(UUID(uuidString: "6ba7b810-9dad-11d1-80b4-00c04fd430c8"))
        let uuid = IdentificativiDerivati.uuidVersione5(spazio: dns, nome: "python.org")
        #expect(uuid.uuidString.lowercased() == "886313e1-3b8a-5372-9b90-0c9aee199e5d")
    }

    @Test("Progecta namespace is fixed")
    func spazioDeiNomi() {
        #expect(IdentificativiDerivati.spazioDeiNomi.uuidString.lowercased() == "4f30c20d-2f9a-41ed-aff4-34533cf4ec38")
    }

    @Test("Test values of decision #17")
    func valoriDiProva() {
        #expect(IdentificativiDerivati.messaggio(idInternet: "abc123@mail.example").uuidString.lowercased()
            == "66f59474-f03b-531e-8a23-026f06b5e9b0")
        #expect(IdentificativiDerivati.allegato(
            sha256: "6258a5e0eb772911d4f92be5b5db0e14511edbe01d1d0ddd1d5a2cb9db9a56ba").uuidString.lowercased()
            == "d917d90a-b470-5546-ab13-f8e6d9929191")
        #expect(IdentificativiDerivati.impostazione(chiave: "posta.frequenza_minuti").uuidString.lowercased()
            == "34f8a840-8ae2-5431-aae7-ab8508706297")
        #expect(IdentificativiDerivati.prodotto(codice: "MLS1409060").uuidString.lowercased()
            == "282b30d7-a3c4-5044-8ce6-59888d9b164b")
    }

    @Test("Normalisation of decision #17")
    func normalizzazione() {
        let base = IdentificativiDerivati.messaggio(idInternet: "abc123@mail.example")
        #expect(IdentificativiDerivati.messaggio(idInternet: "  <abc123@mail.example> ") == base)
        #expect(IdentificativiDerivati.messaggio(idInternet: "ABC123@mail.example") != base)
        #expect(IdentificativiDerivati.allegato(
            sha256: "6258A5E0EB772911D4F92BE5B5DB0E14511EDBE01D1D0DDD1D5A2CB9DB9A56BA")
            == IdentificativiDerivati.allegato(
                sha256: "6258a5e0eb772911d4f92be5b5db0e14511edbe01d1d0ddd1d5a2cb9db9a56ba"))
        #expect(IdentificativiDerivati.etichetta(nome: " Riservata ") == IdentificativiDerivati.etichetta(nome: "riservata"))
        // "é" precomposed (U+00E9) and decomposed (e + U+0301) give the same label.
        #expect(IdentificativiDerivati.etichetta(nome: "Qualit\u{E9}") == IdentificativiDerivati.etichetta(nome: "Qualite\u{301}"))
        #expect(IdentificativiDerivati.prodotto(codice: " mls1409060 ") == IdentificativiDerivati.prodotto(codice: "MLS1409060"))
    }

    @Test("Version and variant bits")
    func versioneEVariante() {
        let uuid = IdentificativiDerivati.messaggio(idInternet: "abc123@mail.example").uuid
        #expect(uuid.6 >> 4 == 5)
        #expect(uuid.8 >> 6 == 0b10)
    }

    @Test("Two distinct archives store the same id for the same message and the same file")
    func stessoIdInDueArchivi() throws {
        func importa() throws -> (messaggio: String?, allegato: String?) {
            let archivio = try Schema.archivioInMemoria()
            try archivio.write { db in
                try RigaAllegato.insert { Esempi.allegato() }.execute(db)
                try RigaMessaggio.insert { Esempi.messaggio() }.execute(db)
            }
            return try archivio.read { db in
                (try String.fetchOne(db, sql: "SELECT id FROM messaggio"),
                 try String.fetchOne(db, sql: "SELECT id FROM allegato"))
            }
        }
        let primo = try importa()
        let secondo = try importa()
        #expect(primo.messaggio != nil && primo.messaggio == secondo.messaggio)
        #expect(primo.allegato != nil && primo.allegato == secondo.allegato)
        #expect(primo.messaggio == "66f59474-f03b-531e-8a23-026f06b5e9b0")
        #expect(primo.allegato == "d917d90a-b470-5546-ab13-f8e6d9929191")
    }
}
