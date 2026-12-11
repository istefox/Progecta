import Dominio
import Foundation
import SQLiteData
import Testing
@testable import Archivio

/// Sample rows. Only the invented names of prompt-claude-design-mockup §8.
enum Esempi {
    /// 10/12/2026 13:15:00.250 UTC, whole milliseconds (the archive keeps milliseconds).
    static let data = Date(timeIntervalSince1970: 1_796_908_500.25)
    static let testoData = "2026-12-10 13:15:00.250"
    static let dataDopo = data.addingTimeInterval(3_600)

    static let azienda = UUID()
    static let contatto = UUID()
    static let pratica = UUID()
    static let evento = UUID()
    static let conversazione = IdentificativiDerivati.conversazione(idGraph: "conv-graph-001")
    static let sha256 = "6258a5e0eb772911d4f92be5b5db0e14511edbe01d1d0ddd1d5a2cb9db9a56ba"

    static func allegato() -> RigaAllegato {
        RigaAllegato(
            id: IdentificativiDerivati.allegato(sha256: sha256), sha256: sha256,
            nomeOriginale: "Proposta S2.pdf", tipoRilevato: "PDF", dimensione: 204_800, pagine: 3,
            testoEstratto: "S2 · 8 × MLS1409060 · a coppie", origine: "posta", creatoIl: data,
            statoAnteprima: "pronta")
    }

    static func messaggio() -> RigaMessaggio {
        RigaMessaggio(
            id: IdentificativiDerivati.messaggio(idInternet: "abc123@mail.example"),
            idInternet: "abc123@mail.example", idGraph: "graph-001", conversazioneId: nil,
            casella: "vendite", oggetto: "Supporti per compressore",
            mittente: "marco.bianchi@officine-esempio.example",
            destinatari: ["vendite@vibrofer.example"], copie: ["elena.verdi@officine-esempio.example"],
            inviatoIl: data, ricevutoIl: dataDopo, direzione: "ricevuto", testoNuovo: "Elaboro e rispondo quanto prima",
            puntoTaglio: 120, emlAllegatoId: nil, htmlAllegatoId: nil, eventoId: nil,
            collegamentoWeb: "https://outlook.example/abc", assenteDal: nil)
    }
}

@Suite("Write and read back one row per table")
struct ScritturaRiletturaTests {
    @Test("Every one of the 23 tables stores and returns its row unchanged, dates in UTC")
    func tutteLeTabelle() throws {
        let archivio = try Schema.archivioInMemoria()
        var verificate = Set<String>()

        try archivio.write { db in
            func controlla<T: Table & Equatable>(_ riga: T) throws where T.QueryOutput == T {
                try T.insert { riga }.execute(db)
                let riletta = try T.all.fetchAll(db)
                #expect(riletta.contains(riga), "round trip of \(T.tableName)")
                verificate.insert(T.tableName)
            }

            try controlla(RigaAzienda(
                id: Esempi.azienda, ragioneSociale: "Officine Esempio Srl", tipo: "cliente", citta: "Modena",
                domini: ["officine-esempio.example"], nota: "Cliente della pratica principale"))
            try controlla(RigaContatto(
                id: Esempi.contatto, aziendaId: Esempi.azienda, nome: "Marco Bianchi", ruolo: "Ufficio tecnico",
                tipo: "cliente", indirizzi: ["marco.bianchi@officine-esempio.example"], telefoni: ["+39 000 0000000"]))
            try controlla(RigaPratica(
                id: Esempi.pratica, clienteId: Esempi.azienda, oggetto: "Supporti per compressore",
                tipo: "consulenza", origine: "posta", responsabileId: Esempi.contatto, fase: .affinamento, giro: 2,
                esito: .persa, motivoEsito: "Prezzo", palla: .fornitore, pallaAId: Esempi.contatto,
                pallaDal: Esempi.data, scadenza: Esempi.dataDopo, creataIl: Esempi.data, archiviata: true))
            try controlla(RigaPraticaRiferimento(
                id: UUID(), praticaId: Esempi.pratica, tipo: "Commessa cliente", valore: "C-4521"))
            try controlla(RigaPraticaPersona(
                id: UUID(), praticaId: Esempi.pratica, contattoId: Esempi.contatto, ruolo: "Ufficio tecnico"))
            try controlla(RigaEvento(
                id: Esempi.evento, praticaId: Esempi.pratica, tipo: "posta", dataEvento: Esempi.data,
                creatoIl: Esempi.dataDopo, dispositivo: "Mac", titolo: "Invio della proposta",
                testo: "Proposta con 2 PDF", direzione: "inviato", canale: "posta", rettificaDiId: nil))
            try controlla(RigaEvento(
                id: UUID(), praticaId: Esempi.pratica, tipo: "nota", dataEvento: Esempi.data,
                creatoIl: Esempi.dataDopo, dispositivo: "iPad", titolo: "Rettifica", testo: nil, direzione: nil,
                canale: nil, rettificaDiId: Esempi.evento))
            try controlla(RigaFaseStoria(
                id: UUID(), praticaId: Esempi.pratica, fase: .propostaTecnica, giro: 1, dal: Esempi.data,
                al: Esempi.dataDopo, nota: "Primo giro", eventoId: Esempi.evento))
            try controlla(RigaPallaStoria(
                id: UUID(), praticaId: Esempi.pratica, palla: .cliente, aId: nil, dal: Esempi.data, al: nil,
                motivo: "Attesa dati", eventoId: Esempi.evento))
            try controlla(RigaPuntoAperto(
                id: UUID(), praticaId: Esempi.pratica, direzione: "Chiesto al cliente",
                testo: "Disegno dell'alloggiamento per i perni", assegnatoAId: Esempi.contatto,
                origineEventoId: Esempi.evento, scadenza: Esempi.dataDopo, stato: "chiuso", chiusoIl: Esempi.dataDopo,
                chiusoDaEventoId: Esempi.evento, motivoChiusura: "Ricevuto"))
            try controlla(RigaStoricoModifiche(
                id: UUID(), tabella: "pratica", rigaId: Esempi.pratica, campo: "oggetto",
                valorePrima: "Supporti", valoreDopo: "Supporti per compressore", quando: Esempi.data,
                dispositivo: "Mac"))
            try controlla(RigaEventoPersona(
                id: UUID(), eventoId: Esempi.evento, contattoId: Esempi.contatto, ruolo: "destinatario"))
            let allegato = Esempi.allegato()
            try controlla(allegato)
            try controlla(RigaEventoAllegato(
                id: UUID(), eventoId: Esempi.evento, allegatoId: allegato.id, ruolo: "proposta", inLinea: true))
            try controlla(RigaAnnotazione(
                id: UUID(), allegatoId: allegato.id, pagina: 2, datiPenna: [0x01, 0x02, 0xFF],
                creataIl: Esempi.data))
            try controlla(RigaConversazione(
                id: Esempi.conversazione, idGraph: "conv-graph-001", praticaId: Esempi.pratica,
                oggettoNormalizzato: "supporti per compressore", primoIl: Esempi.data, ultimoIl: Esempi.dataDopo))
            var messaggio = Esempi.messaggio()
            messaggio.conversazioneId = Esempi.conversazione
            messaggio.emlAllegatoId = allegato.id
            messaggio.htmlAllegatoId = allegato.id
            messaggio.eventoId = Esempi.evento
            messaggio.assenteDal = Esempi.dataDopo
            try controlla(messaggio)
            try controlla(RigaPostaCandidata(
                idGraph: "graph-002", intestazioni: "{\"oggetto\":\"Basamento pompa\"}", anteprima: "Buongiorno",
                suggerimento: "Impianti Modello Srl", scadeIl: Esempi.dataDopo))
            try controlla(RigaPostaStato(
                casella: "vendite", cartella: "Posta in arrivo", segnalibroDelta: "delta-001",
                ultimaSinc: Esempi.data, errore: nil))
            try controlla(RigaPostaRegola(
                id: UUID(), tipo: "esclusione", schemaRegola: "*@newsletter.example", azione: "ignora"))
            let etichetta = RigaEtichetta(
                id: IdentificativiDerivati.etichetta(nome: "Urgente"), nome: "Urgente", esclusaDaAssistente: false,
                archiviata: false, creataIl: Esempi.data)
            try controlla(etichetta)
            try controlla(RigaEtichettaUso(
                id: UUID(), etichettaId: etichetta.id, tabella: "pratica", rigaId: Esempi.pratica,
                creataIl: Esempi.data))
            try controlla(RigaImpostazione(
                id: IdentificativiDerivati.impostazione(chiave: "posta.frequenza_minuti"),
                chiave: "posta.frequenza_minuti", valore: "15", aggiornataIl: Esempi.data, dispositivo: "Mac"))
            try controlla(RigaImpostazioneLocale(
                chiave: "finestra.posizione", valore: "{\"x\":0,\"y\":0}", aggiornataIl: Esempi.data))
        }

        #expect(verificate.count == 23)
        #expect(verificate == Schema.nomiSincronizzabili.union(Schema.nomiLocali))

        // Dates are stored as UTC text, independent of the device time zone (prompt §7.1 rule 9).
        let testi = try archivio.read { db in
            try String.fetchAll(db, sql: """
                SELECT data_evento FROM evento -- two rows: the event and its correction
                UNION ALL SELECT creata_il FROM pratica
                UNION ALL SELECT inviato_il FROM messaggio
                """)
        }
        #expect(testi == Array(repeating: Esempi.testoData, count: 4))
    }

    @Test("fase, esito and palla are stored as the Dominio raw values")
    func valoriDelDominio() throws {
        let archivio = try Schema.archivioInMemoria()
        let valori = try archivio.write { db -> [String] in
            try RigaPratica.insert {
                RigaPratica(
                    id: Esempi.pratica, clienteId: nil, oggetto: "Basamento pompa", tipo: nil, origine: nil,
                    responsabileId: nil, fase: .collaudoERelazione, giro: nil, esito: .annullata,
                    motivoEsito: "Progetto fermo", palla: .nessuno, pallaAId: nil, pallaDal: Esempi.data,
                    scadenza: nil, creataIl: Esempi.data, archiviata: false)
            }.execute(db)
            return try String.fetchAll(db, sql: """
                SELECT typeof(fase) || ':' || fase FROM pratica
                UNION ALL SELECT typeof(esito) || ':' || esito FROM pratica
                UNION ALL SELECT typeof(palla) || ':' || palla FROM pratica
                """)
        }
        #expect(valori == [
            "integer:\(Fase.collaudoERelazione.rawValue)",
            "text:\(TipoEsito.annullata.rawValue)",
            "text:\(TipoPalla.nessuno.rawValue)",
        ])
    }
}
