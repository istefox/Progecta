import Dominio
import Foundation
import SQLiteData
import Testing
@testable import Archivio

/// An archive with one complete row in each immutable table of Step 1, class B columns empty.
struct ArchivioPopolato {
    let archivio: ArchivioLocale
    let evento: RigaEvento
    let eventoPersona: RigaEventoPersona
    let allegato: RigaAllegato
    let eventoAllegato: RigaEventoAllegato
    let annotazione: RigaAnnotazione
    let messaggio: RigaMessaggio
    let faseStoria: RigaFaseStoria
    let pallaStoria: RigaPallaStoria
    let storico: RigaStoricoModifiche
    let pratica: RigaPratica
    let altraPratica: RigaPratica
    let puntoAperto: RigaPuntoAperto
    let azienda: RigaAzienda
    let contatto: RigaContatto

    /// Id of the sample row of an immutable table.
    func id(_ tabella: String) -> UUID {
        switch tabella {
        case "evento": evento.id
        case "evento_persona": eventoPersona.id
        case "allegato": allegato.id
        case "evento_allegato": eventoAllegato.id
        case "annotazione": annotazione.id
        case "messaggio": messaggio.id
        case "fase_storia": faseStoria.id
        case "palla_storia": pallaStoria.id
        case "storico_modifiche": storico.id
        default: fatalError("no sample row for \(tabella)")
        }
    }

    init(percorso: String? = nil) throws {
        archivio = try ArchivioLocale(percorso: percorso, dispositivo: "Mac")
        azienda = RigaAzienda(
            id: Esempi.azienda, ragioneSociale: "Officine Esempio Srl", tipo: "cliente", citta: "Modena",
            domini: ["officine-esempio.example"], nota: nil)
        contatto = RigaContatto(
            id: Esempi.contatto, aziendaId: Esempi.azienda, nome: "Marco Bianchi", ruolo: "Ufficio tecnico",
            tipo: "cliente", indirizzi: ["marco.bianchi@officine-esempio.example"], telefoni: [])
        pratica = RigaPratica(
            id: Esempi.pratica, clienteId: Esempi.azienda, oggetto: "Griglione vibrante, isolamento",
            tipo: "consulenza", origine: "posta", responsabileId: Esempi.contatto, fase: .richiesta, giro: nil,
            esito: .aperta, motivoEsito: nil, palla: .io, pallaAId: nil, pallaDal: Esempi.data,
            scadenza: nil, creataIl: Esempi.data, archiviata: false)
        altraPratica = RigaPratica(
            id: UUID(), clienteId: nil, oggetto: "Supporti per compressore", tipo: nil, origine: nil,
            responsabileId: nil, fase: .richiesta, giro: nil, esito: .aperta, motivoEsito: nil, palla: .io,
            pallaAId: nil, pallaDal: Esempi.data, scadenza: nil, creataIl: Esempi.data, archiviata: false)
        evento = RigaEvento(
            id: Esempi.evento, praticaId: Esempi.pratica, tipo: "posta", dataEvento: Esempi.data,
            creatoIl: Esempi.dataDopo, dispositivo: "Mac", titolo: "Invio della proposta",
            testo: "Proposta con 2 PDF", direzione: "inviato", canale: "posta", rettificaDiId: UUID())
        eventoPersona = RigaEventoPersona(
            id: UUID(), eventoId: Esempi.evento, contattoId: Esempi.contatto, ruolo: "destinatario")
        allegato = Esempi.allegato()
        eventoAllegato = RigaEventoAllegato(
            id: UUID(), eventoId: Esempi.evento, allegatoId: allegato.id, ruolo: "proposta", inLinea: true)
        annotazione = RigaAnnotazione(
            id: UUID(), allegatoId: allegato.id, pagina: 2, datiPenna: [0x01, 0x02], creataIl: Esempi.data)
        let conversazione = RigaConversazione(
            id: Esempi.conversazione, idGraph: "conv-graph-001", praticaId: Esempi.pratica,
            oggettoNormalizzato: "griglione vibrante", primoIl: Esempi.data, ultimoIl: Esempi.dataDopo)
        var messaggio = Esempi.messaggio()
        messaggio.conversazioneId = Esempi.conversazione
        self.messaggio = messaggio
        faseStoria = RigaFaseStoria(
            id: UUID(), praticaId: Esempi.pratica, fase: .richiesta, giro: 1, dal: Esempi.data, al: nil,
            nota: "Primo giro", eventoId: Esempi.evento)
        pallaStoria = RigaPallaStoria(
            id: UUID(), praticaId: Esempi.pratica, palla: .cliente, aId: Esempi.contatto, dal: Esempi.data,
            al: nil, motivo: "Attesa dati", eventoId: Esempi.evento)
        storico = RigaStoricoModifiche(
            id: UUID(), tabella: "pratica", rigaId: Esempi.pratica, campo: "oggetto", valorePrima: "Griglione",
            valoreDopo: "Griglione vibrante, isolamento", quando: Esempi.data, dispositivo: "Mac")
        puntoAperto = RigaPuntoAperto(
            id: UUID(), praticaId: Esempi.pratica, direzione: "Chiesto al cliente",
            testo: "Disegno dell'alloggiamento per i perni", assegnatoAId: Esempi.contatto,
            origineEventoId: Esempi.evento, scadenza: nil, stato: "aperto", chiusoIl: nil,
            chiusoDaEventoId: nil, motivoChiusura: nil)

        try archivio.inserisci(azienda)
        try archivio.inserisci(contatto)
        try archivio.inserisci(pratica)
        try archivio.inserisci(altraPratica)
        try archivio.inserisci(evento)
        try archivio.inserisci(eventoPersona)
        try archivio.inserisci(allegato)
        try archivio.inserisci(eventoAllegato)
        try archivio.inserisci(annotazione)
        try archivio.inserisci(conversazione)
        try archivio.inserisci(messaggio)
        try archivio.inserisci(faseStoria)
        try archivio.inserisci(pallaStoria)
        try archivio.inserisci(storico)
        try archivio.inserisci(puntoAperto)
    }

    /// The stored row as text, to prove a refused change left it as it was.
    func grezza(_ tabella: String, _ id: UUID) throws -> [String?]? {
        try archivio.leggi { db in
            let colonne = try String.fetchAll(
                db, sql: "SELECT name FROM pragma_table_info(?) ORDER BY cid", arguments: [tabella])
            return try ArchivioLocale.valoriGrezzi(db, tabella: tabella, colonne: colonne, id: id)
        }
    }

    func righeStorico() throws -> [RigaStoricoModifiche] {
        try archivio.leggi { db in
            try RigaStoricoModifiche.where { $0.id.neq(storico.id) }.fetchAll(db)
        }
    }
}

/// Raw SQL on the archive's own connection, refusals turned into `ErroreArchivio`.
func sqlGrezzo(_ archivio: ArchivioLocale, _ sql: String, _ id: UUID) throws {
    try ErroreArchivio.traduci {
        try archivio.coda.write { db in try db.execute(sql: sql, arguments: [id.uuidString.lowercased()]) }
    }
}

/// A literal of the declared type that differs from every sample value.
private func valoreDiverso(tipo: String) -> String {
    switch tipo {
    case "INTEGER": "987654"
    case "BLOB": "X'00FF00'"
    default: "'valore-diverso'"
    }
}

@Suite("Immutable rows of Step 1 (migration 0004)")
struct ImmutabiliTests {
    @Test("Every column of every immutable table has a class, and each table has its three triggers")
    func ogniColonnaHaUnaClasse() throws {
        let popolato = try ArchivioPopolato()
        try popolato.archivio.leggi { db in
            for (tabella, classi) in RegoleImmutabili.classi {
                let colonne = try String.fetchAll(
                    db, sql: "SELECT name FROM pragma_table_info(?)", arguments: [tabella])
                #expect(Set(colonne) == Set(classi.keys), "classes of \(tabella)")
                let trigger = try String.fetchAll(
                    db, sql: "SELECT name FROM sqlite_master WHERE type = 'trigger' AND tbl_name = ? ORDER BY name",
                    arguments: [tabella])
                let attesi = [
                    "\(tabella)_immutabile_eliminazione", "\(tabella)_immutabile_inserimento",
                    "\(tabella)_immutabile_modifica",
                ] + (RegoleStorico.tabelle[tabella] == nil ? [] : ["\(tabella)_storico"])
                #expect(trigger == attesi.sorted())
            }
        }
        #expect(RegoleImmutabili.tabelle == [
            "evento", "evento_persona", "allegato", "evento_allegato", "messaggio", "fase_storia",
            "palla_storia", "storico_modifiche", "annotazione",
        ])
    }

    @Test(
        "Each content column refuses any change by raw SQL, and the row stays as it was",
        arguments: RegoleImmutabili.classi.keys.sorted())
    func contenutoRifiutato(tabella: String) throws {
        let popolato = try ArchivioPopolato()
        let id = popolato.id(tabella)
        let prima = try popolato.grezza(tabella, id)
        let tipi = try popolato.archivio.leggi { db in
            try String.fetchAll(db, sql: "SELECT name || '|' || type FROM pragma_table_info(?)", arguments: [tabella])
        }
        var provate = 0
        for voce in tipi {
            let parti = voce.split(separator: "|").map(String.init)
            let (colonna, tipo) = (parti[0], parti[1])
            // Free annotation columns are tried with no "adesso": outside a write of the archive the
            // 24 hours never open.
            guard let classe = RegoleImmutabili.classi[tabella]?[colonna],
                  classe == .contenuto || classe == .libera24Ore else { continue }
            #expect(throws: ErroreArchivio.immutabile(tabella: tabella, campo: colonna)) {
                try sqlGrezzo(
                    popolato.archivio,
                    "UPDATE \"\(tabella)\" SET \"\(colonna)\" = \(valoreDiverso(tipo: tipo)) WHERE id = ?", id)
            }
            #expect(throws: ErroreArchivio.immutabile(tabella: tabella, campo: colonna)) {
                try sqlGrezzo(popolato.archivio, "UPDATE \"\(tabella)\" SET \"\(colonna)\" = NULL WHERE id = ?", id)
            }
            provate += 1
        }
        #expect(provate > 0)
        #expect(throws: ErroreArchivio.eliminazioneVietata(tabella: tabella)) {
            try sqlGrezzo(popolato.archivio, "DELETE FROM \"\(tabella)\" WHERE id = ?", id)
        }
        #expect(try popolato.grezza(tabella, id) == prima)
    }

    @Test("Writing the same values again passes: only a real change is refused")
    func stessiValoriAmmessi() throws {
        let popolato = try ArchivioPopolato()
        let storico = try popolato.archivio.aggiorna(popolato.evento, adesso: Esempi.dataDopo)
        #expect(storico.isEmpty)
        try sqlGrezzo(popolato.archivio, "UPDATE evento SET titolo = titolo WHERE id = ?", popolato.evento.id)
    }

    @Test("Through the archive's write path a content change is refused with table and field")
    func contenutoRifiutatoDaAggiorna() throws {
        let popolato = try ArchivioPopolato()
        var evento = popolato.evento
        evento.titolo = "Titolo corretto"
        #expect(throws: ErroreArchivio.immutabile(tabella: "evento", campo: "titolo")) {
            try popolato.archivio.aggiorna(evento, adesso: Esempi.dataDopo)
        }
        var allegato = popolato.allegato
        allegato.nomeOriginale = "Altro nome.pdf"
        #expect(throws: ErroreArchivio.immutabile(tabella: "allegato", campo: "nome_originale")) {
            try popolato.archivio.aggiorna(allegato, adesso: Esempi.dataDopo)
        }
        var storico = popolato.storico
        storico.valoreDopo = "Altro"
        #expect(throws: ErroreArchivio.immutabile(tabella: "storico_modifiche", campo: "valore_dopo")) {
            try popolato.archivio.aggiorna(storico, adesso: Esempi.dataDopo)
        }
        #expect(try popolato.righeStorico().isEmpty)
    }

    @Test("INSERT OR REPLACE cannot rewrite an immutable row")
    func sostituzioneRifiutata() throws {
        let popolato = try ArchivioPopolato()
        let prima = try popolato.grezza("evento", popolato.evento.id)
        #expect(throws: ErroreArchivio.immutabile(tabella: "evento", campo: "id")) {
            try sqlGrezzo(popolato.archivio, """
                INSERT OR REPLACE INTO evento (id, tipo, data_evento, creato_il, dispositivo, titolo)
                VALUES (?, 'nota', '2026-12-10 13:15:00.250', '2026-12-10 13:15:00.250', 'Mac', 'Sostituito')
                """, popolato.evento.id)
        }
        #expect(try popolato.grezza("evento", popolato.evento.id) == prima)
        // A REPLACE through the unique key of `messaggio`, with a new id.
        #expect(throws: ErroreArchivio.immutabile(tabella: "messaggio", campo: "id_internet")) {
            try sqlGrezzo(popolato.archivio, """
                INSERT OR REPLACE INTO messaggio (id, id_internet, casella, oggetto, mittente)
                VALUES (?, 'abc123@mail.example', 'vendite', 'Sostituito', 'x@example.example')
                """, UUID())
        }
        #expect(try popolato.grezza("messaggio", popolato.messaggio.id) != nil)
    }

    @Test("A plain connection that skips ArchivioLocale is refused too")
    func connessioneGrezza() throws {
        let cartella = FileManager.default.temporaryDirectory
            .appendingPathComponent("immutabili-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cartella, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: cartella) }
        let percorso = cartella.appendingPathComponent("archivio.sqlite").path
        let popolato = try ArchivioPopolato(percorso: percorso)
        let id = popolato.evento.id.uuidString.lowercased()
        let annotazione = popolato.annotazione.id.uuidString.lowercased()
        let pratica = popolato.pratica.id.uuidString.lowercased()

        // Schema's connection registers the trigger functions without a write context: typed refusals.
        let schema = try Schema.apriArchivio(percorso: percorso)
        func scrivi(_ coda: DatabaseQueue, _ sql: String, _ valore: String) throws {
            try ErroreArchivio.traduci { try coda.write { db in try db.execute(sql: sql, arguments: [valore]) } }
        }
        #expect(throws: ErroreArchivio.immutabile(tabella: "evento", campo: "titolo")) {
            try scrivi(schema, "UPDATE evento SET titolo = 'x' WHERE id = ?", id)
        }
        #expect(throws: ErroreArchivio.eliminazioneVietata(tabella: "evento")) {
            try scrivi(schema, "DELETE FROM evento WHERE id = ?", id)
        }
        #expect(throws: ErroreArchivio.scritturaSenzaStorico(tabella: "pratica")) {
            try scrivi(schema, "UPDATE pratica SET oggetto = 'x' WHERE id = ?", pratica)
        }
        #expect(throws: ErroreArchivio.immutabile(tabella: "annotazione", campo: "pagina")) {
            try scrivi(schema, "UPDATE annotazione SET pagina = 3 WHERE id = ?", annotazione)
        }

        // A bare connection without the functions cannot run any statement that fires these triggers.
        let grezza = try DatabaseQueue(path: percorso)
        for sql in [
            "UPDATE evento SET titolo = 'x' WHERE id = ?", "DELETE FROM evento WHERE id = ?",
            "UPDATE annotazione SET pagina = 3 WHERE id = ?", "UPDATE pratica SET oggetto = 'x' WHERE id = ?",
        ] {
            #expect(throws: (any Error).self) {
                try grezza.write { db in try db.execute(sql: sql, arguments: [sql.contains("pratica") ? pratica : sql.contains("annotazione") ? annotazione : id]) }
            }
        }
        #expect(try popolato.archivio.leggi { db in try RigaEvento.find(popolato.evento.id).fetchOne(db) } == popolato.evento)
        #expect(try popolato.archivio.leggi { db in try RigaAnnotazione.find(popolato.annotazione.id).fetchOne(db) }
            == popolato.annotazione)
        #expect(try popolato.archivio.leggi { db in try RigaPratica.find(popolato.pratica.id).fetchOne(db) }
            == popolato.pratica)
        #expect(try popolato.righeStorico().isEmpty)
    }

    @Test("SQLite's internal rowid cannot be used to replace or move an immutable row")
    func rowidRifiutato() throws {
        let popolato = try ArchivioPopolato()
        for tabella in RegoleImmutabili.classi.keys.sorted() {
            let id = popolato.id(tabella)
            let prima = try popolato.grezza(tabella, id)
            let rowid = try #require(try popolato.archivio.leggi { db in
                try Int.fetchOne(db, sql: "SELECT rowid FROM \"\(tabella)\" WHERE id = ?", arguments: [id.uuidString.lowercased()])
            })
            // Same columns, new id, existing rowid: REPLACE would silently delete the stored row.
            let colonne = try popolato.archivio.leggi { db in
                try String.fetchAll(db, sql: "SELECT name FROM pragma_table_info(?) WHERE name != 'id'", arguments: [tabella])
            }.map { "\"\($0)\"" }.joined(separator: ", ")
            #expect(throws: ErroreArchivio.immutabile(tabella: tabella, campo: "rowid")) {
                try sqlGrezzo(popolato.archivio, """
                    INSERT OR REPLACE INTO "\(tabella)" (rowid, id, \(colonne))
                    SELECT \(rowid), ?, \(colonne) FROM "\(tabella)" WHERE rowid = \(rowid)
                    """, UUID())
            }
            #expect(throws: ErroreArchivio.immutabile(tabella: tabella, campo: "rowid")) {
                try sqlGrezzo(popolato.archivio, "UPDATE \"\(tabella)\" SET rowid = rowid + 1000 WHERE id = ?", id)
            }
            #expect(try popolato.grezza(tabella, id) == prima)
        }
    }

    @Test("Deleting a parent cannot delete immutable children through CASCADE")
    func cascataRifiutata() throws {
        let popolato = try ArchivioPopolato()
        #expect(throws: ErroreArchivio.self) {
            try sqlGrezzo(popolato.archivio, "DELETE FROM pratica WHERE id = ?", popolato.pratica.id)
        }
        #expect(throws: ErroreArchivio.self) {
            try sqlGrezzo(popolato.archivio, "DELETE FROM contatto WHERE id = ?", popolato.contatto.id)
        }
        #expect(try popolato.grezza("fase_storia", popolato.faseStoria.id) != nil)
        #expect(try popolato.grezza("evento_persona", popolato.eventoPersona.id) != nil)
    }
}

@Suite("Closing, state and derived columns (decision #25)")
struct ClassiAggiornabiliTests {
    @Test("fase_storia.al and palla_storia.al are written once, from empty, then never again")
    func chiusuraUnaVolta() throws {
        let popolato = try ArchivioPopolato()
        var fase = popolato.faseStoria
        fase.al = Esempi.dataDopo
        try popolato.archivio.aggiorna(fase, adesso: Esempi.dataDopo)
        fase.al = Esempi.dataDopo.addingTimeInterval(60)
        #expect(throws: ErroreArchivio.immutabile(tabella: "fase_storia", campo: "al")) {
            try popolato.archivio.aggiorna(fase, adesso: Esempi.dataDopo)
        }
        fase.al = nil
        #expect(throws: ErroreArchivio.immutabile(tabella: "fase_storia", campo: "al")) {
            try popolato.archivio.aggiorna(fase, adesso: Esempi.dataDopo)
        }

        var palla = popolato.pallaStoria
        palla.al = Esempi.dataDopo
        try popolato.archivio.aggiorna(palla, adesso: Esempi.dataDopo)
        palla.al = Esempi.data
        #expect(throws: ErroreArchivio.immutabile(tabella: "palla_storia", campo: "al")) {
            try popolato.archivio.aggiorna(palla, adesso: Esempi.dataDopo)
        }
        // Class B writes no history.
        #expect(try popolato.righeStorico().isEmpty)
    }

    @Test("Every closing column, by raw SQL: written once from empty, then neither changed nor emptied")
    func ogniColonnaDiChiusura() throws {
        let popolato = try ArchivioPopolato()
        let evento = popolato.evento.id.uuidString.lowercased()
        let allegato = popolato.allegato.id.uuidString.lowercased()
        // First and second value of each class B column, valid for its foreign key.
        let valori: [String: (String, String)] = [
            "al": ("'2026-12-10 14:15:00.250'", "'2026-12-11 08:00:00.000'"),
            "assente_dal": ("'2026-12-10 14:15:00.250'", "'2026-12-11 08:00:00.000'"),
            "evento_id": ("'\(evento)'", "NULL"),
            "eml_allegato_id": ("'\(allegato)'", "NULL"),
            "html_allegato_id": ("'\(allegato)'", "NULL"),
        ]
        var provate: [String] = []
        for (tabella, classi) in RegoleImmutabili.classi.sorted(by: { $0.key < $1.key }) {
            for (colonna, classe) in classi.sorted(by: { $0.key < $1.key }) where classe == .chiusura {
                let (primo, secondo) = try #require(valori[colonna], "no sample values for \(tabella).\(colonna)")
                let id = popolato.id(tabella)
                try sqlGrezzo(popolato.archivio, "UPDATE \"\(tabella)\" SET \"\(colonna)\" = \(primo) WHERE id = ?", id)
                for diverso in Set([secondo, "NULL", "'valore-diverso'"]) {
                    #expect(throws: ErroreArchivio.immutabile(tabella: tabella, campo: colonna)) {
                        try sqlGrezzo(
                            popolato.archivio, "UPDATE \"\(tabella)\" SET \"\(colonna)\" = \(diverso) WHERE id = ?", id)
                    }
                }
                provate.append("\(tabella).\(colonna)")
            }
        }
        #expect(provate == [
            "fase_storia.al", "messaggio.assente_dal", "messaggio.eml_allegato_id", "messaggio.evento_id",
            "messaggio.html_allegato_id", "palla_storia.al",
        ])
    }

    @Test("messaggio: punto_taglio changes with history, closing columns once, derived only by the import chain")
    func messaggio() throws {
        let popolato = try ArchivioPopolato()
        var messaggio = popolato.messaggio
        messaggio.puntoTaglio = 240
        messaggio.eventoId = Esempi.evento
        messaggio.emlAllegatoId = popolato.allegato.id
        messaggio.htmlAllegatoId = popolato.allegato.id
        messaggio.assenteDal = Esempi.dataDopo
        let storico = try popolato.archivio.aggiorna(messaggio, adesso: Esempi.dataDopo)
        #expect(storico.map(\.campo) == ["punto_taglio"])
        #expect(storico.first?.valorePrima == "120")
        #expect(storico.first?.valoreDopo == "240")

        messaggio.puntoTaglio = nil
        #expect(try popolato.archivio.aggiorna(messaggio, adesso: Esempi.dataDopo).map(\.campo) == ["punto_taglio"])

        // "Correggi taglio" / "Riesegui pulizia": derived text and direction, by the cleaning chain only.
        var pulito = messaggio
        pulito.testoNuovo = "Elaboro e rispondo quanto prima, grazie"
        pulito.direzione = "inviato"
        var soloTesto = messaggio
        soloTesto.testoNuovo = pulito.testoNuovo
        #expect(throws: ErroreArchivio.derivatoRiservato(tabella: "messaggio", campo: "testo_nuovo")) {
            try popolato.archivio.aggiorna(soloTesto, adesso: Esempi.dataDopo)
        }
        var soloDirezione = messaggio
        soloDirezione.direzione = "inviato"
        #expect(throws: ErroreArchivio.derivatoRiservato(tabella: "messaggio", campo: "direzione")) {
            try popolato.archivio.aggiorna(soloDirezione, adesso: Esempi.dataDopo)
        }
        #expect(try popolato.archivio.aggiornaDerivati(pulito, adesso: Esempi.dataDopo).isEmpty)
        pulito.testoNuovo = "Rigenerato"
        #expect(try popolato.archivio.aggiornaDerivati(pulito, adesso: Esempi.dataDopo).isEmpty)
        #expect(try popolato.archivio.leggi { db in try RigaMessaggio.find(pulito.id).fetchOne(db) } == pulito)

        var chiuso = pulito
        chiuso.eventoId = nil
        #expect(throws: ErroreArchivio.immutabile(tabella: "messaggio", campo: "evento_id")) {
            try popolato.archivio.aggiornaDerivati(chiuso, adesso: Esempi.dataDopo)
        }
        var contenuto = pulito
        contenuto.oggetto = "Altro oggetto"
        #expect(throws: ErroreArchivio.immutabile(tabella: "messaggio", campo: "oggetto")) {
            try popolato.archivio.aggiorna(contenuto, adesso: Esempi.dataDopo)
        }
        #expect(throws: ErroreArchivio.immutabile(tabella: "messaggio", campo: "oggetto")) {
            try popolato.archivio.aggiornaDerivati(contenuto, adesso: Esempi.dataDopo)
        }
    }

    @Test("evento: pratica_id and tipo change with history; direzione is derived for mail events only")
    func classificazioneEvento() throws {
        let popolato = try ArchivioPopolato()
        var evento = popolato.evento
        evento.direzione = "ricevuto"
        #expect(throws: ErroreArchivio.derivatoRiservato(tabella: "evento", campo: "direzione")) {
            try popolato.archivio.aggiorna(evento, adesso: Esempi.dataDopo)
        }
        // A mail event: the import chain may correct the direction, without history.
        #expect(try popolato.archivio.aggiornaDerivati(evento, adesso: Esempi.dataDopo).isEmpty)

        evento.praticaId = popolato.altraPratica.id
        evento.tipo = "telefonata"
        let storico = try popolato.archivio.aggiorna(evento, adesso: Esempi.dataDopo)
        #expect(Set(storico.map(\.campo)) == ["pratica_id", "tipo"])
        #expect(storico.first { $0.campo == "pratica_id" }?.valoreDopo == popolato.altraPratica.id.uuidString.lowercased())
        #expect(storico.first { $0.campo == "tipo" }?.valorePrima == "posta")

        // No longer a mail event: direzione is content, refused even to the import chain.
        evento.direzione = "inviato"
        #expect(throws: ErroreArchivio.immutabile(tabella: "evento", campo: "direzione")) {
            try popolato.archivio.aggiornaDerivati(evento, adesso: Esempi.dataDopo)
        }
        let nota = RigaEvento(
            id: UUID(), praticaId: Esempi.pratica, tipo: "nota", dataEvento: Esempi.data, creatoIl: Esempi.data,
            dispositivo: "iPad", titolo: "Telefonata con Marco Bianchi", testo: nil, direzione: nil, canale: nil,
            rettificaDiId: nil)
        try popolato.archivio.inserisci(nota)
        #expect(throws: ErroreArchivio.immutabile(tabella: "evento", campo: "direzione")) {
            try sqlGrezzo(popolato.archivio, "UPDATE evento SET direzione = 'ricevuto' WHERE id = ?", nota.id)
        }
    }

    @Test("allegato: derived columns are refused to ordinary writes, filled and regenerated by the import chain")
    func derivatiAllegato() throws {
        let popolato = try ArchivioPopolato()
        var allegato = popolato.allegato
        allegato.pagine = 4
        allegato.testoEstratto = "Testo rigenerato"
        allegato.statoAnteprima = "da rigenerare"
        allegato.tipoRilevato = "PDF/A"
        for (campo, sql) in [
            ("pagine", "pagine = 4"), ("testo_estratto", "testo_estratto = 'x'"),
            ("stato_anteprima", "stato_anteprima = 'x'"), ("tipo_rilevato", "tipo_rilevato = 'x'"),
        ] {
            #expect(throws: ErroreArchivio.derivatoRiservato(tabella: "allegato", campo: campo)) {
                try sqlGrezzo(popolato.archivio, "UPDATE allegato SET \(sql) WHERE id = ?", allegato.id)
            }
        }
        #expect(throws: ErroreArchivio.self) {
            try popolato.archivio.aggiorna(allegato, adesso: Esempi.dataDopo)
        }
        #expect(try popolato.archivio.leggi { db in try RigaAllegato.find(allegato.id).fetchOne(db) } == popolato.allegato)
        #expect(try popolato.archivio.aggiornaDerivati(allegato, adesso: Esempi.dataDopo).isEmpty)
        allegato.pagine = 5
        allegato.testoEstratto = "Testo rigenerato di nuovo"
        #expect(try popolato.archivio.aggiornaDerivati(allegato, adesso: Esempi.dataDopo).isEmpty)
        #expect(try popolato.archivio.leggi { db in try RigaAllegato.find(allegato.id).fetchOne(db) } == allegato)
        #expect(try popolato.righeStorico().isEmpty)
    }

    @Test("annotazione: changeable with history at 23 hours, refused without history at 25 hours and before creation")
    func annotazione24Ore() throws {
        let popolato = try ArchivioPopolato()
        var annotazione = popolato.annotazione
        annotazione.datiPenna = [0x01, 0x02, 0x03]
        annotazione.pagina = 3
        let alle23 = Esempi.data.addingTimeInterval(23 * 3_600)
        let storico = try popolato.archivio.aggiorna(annotazione, adesso: alle23)
        #expect(try popolato.archivio.leggi { db in try RigaAnnotazione.find(annotazione.id).fetchOne(db) } == annotazione)
        #expect(storico.map(\.campo) == ["pagina", "dati_penna"])
        #expect(storico.allSatisfy {
            $0.tabella == "annotazione" && $0.rigaId == annotazione.id && $0.dispositivo == popolato.archivio.dispositivo
                && $0.quando == alle23
        })
        #expect(storico.first?.valorePrima == String(popolato.annotazione.pagina))
        #expect(storico.first?.valoreDopo == "3")
        #expect(storico.last?.valoreDopo == "010203")
        // Stored as UTC text, as every date of the archive.
        let quando = try popolato.archivio.leggi { db in
            try String.fetchAll(db, sql: "SELECT quando FROM storico_modifiche WHERE tabella = 'annotazione'")
        }
        #expect(quando == ["2026-12-11 12:15:00.250", "2026-12-11 12:15:00.250"])
        #expect(try popolato.righeStorico().count == 2)

        annotazione.datiPenna = [0x09]
        #expect(throws: ErroreArchivio.immutabile(tabella: "annotazione", campo: "dati_penna")) {
            try popolato.archivio.aggiorna(annotazione, adesso: Esempi.data.addingTimeInterval(25 * 3_600))
        }
        #expect(throws: ErroreArchivio.immutabile(tabella: "annotazione", campo: "dati_penna")) {
            try popolato.archivio.aggiorna(annotazione, adesso: Esempi.data.addingTimeInterval(-60))
        }
        var spostata = popolato.annotazione
        spostata.creataIl = Esempi.dataDopo
        #expect(throws: ErroreArchivio.immutabile(tabella: "annotazione", campo: "creata_il")) {
            try popolato.archivio.aggiorna(spostata, adesso: Esempi.data.addingTimeInterval(60))
        }
        #expect(try popolato.righeStorico().count == 2)
    }

    @Test("Rettifica: a new event points to the wrong one, which stays unchanged")
    func rettifica() throws {
        let popolato = try ArchivioPopolato()
        let prima = try popolato.grezza("evento", popolato.evento.id)
        let rettifica = RigaEvento(
            id: UUID(), praticaId: Esempi.pratica, tipo: "nota", dataEvento: Esempi.dataDopo,
            creatoIl: Esempi.dataDopo, dispositivo: "iPad", titolo: "Rettifica: proposta con 3 PDF",
            testo: "Il PDF del basamento mancava", direzione: nil, canale: nil, rettificaDiId: popolato.evento.id)
        try popolato.archivio.inserisci(rettifica)
        #expect(try popolato.grezza("evento", popolato.evento.id) == prima)
        // "Rettificato" is computed, never stored (decision #25).
        let rettificato = try popolato.archivio.leggi { db in
            try Bool.fetchOne(
                db, sql: "SELECT EXISTS (SELECT 1 FROM evento WHERE rettifica_di_id = ?)",
                arguments: [popolato.evento.id.uuidString.lowercased()])
        }
        #expect(rettificato == true)
    }
}

@Suite("History of changes (storico_modifiche)")
struct StoricoModificheTests {
    @Test("Changing pratica.oggetto writes one row with before, after, UTC time and device")
    func unaModifica() throws {
        let popolato = try ArchivioPopolato()
        var pratica = popolato.pratica
        pratica.oggetto = "Griglione vibrante, isolamento e collaudo"
        let scritte = try popolato.archivio.aggiorna(pratica, adesso: Esempi.dataDopo)
        let righe = try popolato.righeStorico()
        #expect(righe == scritte)
        #expect(righe.count == 1)
        let riga = try #require(righe.first)
        #expect(riga.tabella == "pratica")
        #expect(riga.rigaId == pratica.id)
        #expect(riga.campo == "oggetto")
        #expect(riga.valorePrima == "Griglione vibrante, isolamento")
        #expect(riga.valoreDopo == "Griglione vibrante, isolamento e collaudo")
        #expect(riga.dispositivo == "Mac")
        let quando = try popolato.archivio.leggi { db in
            try String.fetchOne(db, sql: "SELECT quando FROM storico_modifiche WHERE id = ?",
                                arguments: [riga.id.uuidString.lowercased()])
        }
        #expect(quando == "2026-12-10 14:15:00.250")
    }

    @Test("Two fields changed together write two rows; an unchanged value writes none")
    func dueCampi() throws {
        let popolato = try ArchivioPopolato()
        var pratica = popolato.pratica
        pratica.scadenza = Esempi.dataDopo
        pratica.motivoEsito = "In attesa del disegno"
        let righe = try popolato.archivio.aggiorna(pratica, adesso: Esempi.dataDopo)
        #expect(Set(righe.map(\.campo)) == ["scadenza", "motivo_esito"])
        #expect(righe.first { $0.campo == "scadenza" }?.valorePrima == nil)
        #expect(righe.first { $0.campo == "scadenza" }?.valoreDopo == "2026-12-10 14:15:00.250")
        #expect(try popolato.archivio.aggiorna(pratica, adesso: Esempi.dataDopo).isEmpty)
        #expect(try popolato.righeStorico().count == 2)
    }

    @Test("A failed change writes neither the change nor any history row")
    func modificaFallita() throws {
        let popolato = try ArchivioPopolato()
        var pratica = popolato.pratica
        pratica.oggetto = "Nuovo oggetto"
        pratica.clienteId = UUID() // no such azienda: the foreign key fails
        #expect(throws: (any Error).self) {
            try popolato.archivio.aggiorna(pratica, adesso: Esempi.dataDopo)
        }
        #expect(try popolato.righeStorico().isEmpty)
        #expect(try popolato.archivio.leggi { db in try RigaPratica.find(pratica.id).fetchOne(db) } == popolato.pratica)
    }

    @Test("A missing row is reported, nothing is written")
    func rigaInesistente() throws {
        let popolato = try ArchivioPopolato()
        var pratica = popolato.pratica
        let id = UUID()
        pratica = RigaPratica(
            id: id, clienteId: nil, oggetto: "x", tipo: nil, origine: nil, responsabileId: nil, fase: .richiesta,
            giro: nil, esito: .aperta, motivoEsito: nil, palla: .io, pallaAId: nil, pallaDal: Esempi.data,
            scadenza: nil, creataIl: Esempi.data, archiviata: false)
        #expect(throws: ErroreArchivio.rigaInesistente(tabella: "pratica", id: id)) {
            try popolato.archivio.aggiorna(pratica, adesso: Esempi.dataDopo)
        }
    }

    @Test("punto_aperto, azienda and contatto record every change too")
    func altreTabelle() throws {
        let popolato = try ArchivioPopolato()
        var punto = popolato.puntoAperto
        punto.stato = "chiuso"
        punto.chiusoIl = Esempi.dataDopo
        #expect(Set(try popolato.archivio.aggiorna(punto, adesso: Esempi.dataDopo).map(\.campo))
            == ["stato", "chiuso_il"])
        var azienda = popolato.azienda
        azienda.domini = ["officine-esempio.example", "esempio-gruppo.example"]
        let righeAzienda = try popolato.archivio.aggiorna(azienda, adesso: Esempi.dataDopo)
        #expect(righeAzienda.map(\.campo) == ["domini"])
        // The stored JSON text, as SQLiteData writes it (formatting included).
        let prima = try #require(righeAzienda.first?.valorePrima)
        let dopo = try #require(righeAzienda.first?.valoreDopo)
        #expect(try JSONDecoder().decode([String].self, from: Data(prima.utf8)) == ["officine-esempio.example"])
        #expect(try JSONDecoder().decode([String].self, from: Data(dopo.utf8)) == azienda.domini)
        var contatto = popolato.contatto
        contatto.ruolo = "Acquisti"
        #expect(try popolato.archivio.aggiorna(contatto, adesso: Esempi.dataDopo).map(\.campo) == ["ruolo"])
        #expect(try popolato.righeStorico().allSatisfy { $0.dispositivo == "Mac" && $0.quando == Esempi.dataDopo })
    }

    @Test("Tables with history are declared in one place")
    func dichiarazione() {
        #expect(RegoleStorico.registra(tabella: "pratica", campo: "oggetto"))
        #expect(!RegoleStorico.registra(tabella: "pratica", campo: "id"))
        #expect(RegoleStorico.registra(tabella: "evento", campo: "tipo"))
        #expect(!RegoleStorico.registra(tabella: "evento", campo: "direzione"))
        #expect(RegoleStorico.registra(tabella: "messaggio", campo: "punto_taglio"))
        #expect(!RegoleStorico.registra(tabella: "pratica_riferimento", campo: "valore"))
        #expect(RegoleStorico.registra(tabella: "annotazione", campo: "dati_penna"))
        #expect(!RegoleStorico.registra(tabella: "annotazione", campo: "creata_il"))
        #expect(Set(RegoleStorico.tabelle.keys)
            == ["pratica", "punto_aperto", "azienda", "contatto", "evento", "messaggio", "annotazione"])
    }

    @Test("The history triggers record exactly the columns RegoleStorico declares")
    func triggerComeRegole() throws {
        let popolato = try ArchivioPopolato()
        try popolato.archivio.leggi { db in
            for (tabella, _) in RegoleStorico.tabelle {
                let sql = try #require(try String.fetchOne(
                    db, sql: "SELECT sql FROM sqlite_master WHERE type = 'trigger' AND name = ?",
                    arguments: ["\(tabella)_storico"]))
                let colonne = try String.fetchAll(db, sql: "SELECT name FROM pragma_table_info(?)", arguments: [tabella])
                let attese = Set(colonne.filter { RegoleStorico.registra(tabella: tabella, campo: $0) })
                let registrate = Set(colonne.filter { sql.contains("'\(tabella)', NEW.\"id\", '\($0)'") })
                #expect(registrate == attese, "history columns of \(tabella)")
                #expect(!attese.isEmpty)
            }
        }
    }

    @Test(
        "A raw change of a column with history, outside the archive's write path, is refused and writes nothing",
        arguments: [
            ("pratica", "oggetto", "'Altro oggetto'"), ("pratica", "scadenza", "'2026-12-20 00:00:00.000'"),
            ("punto_aperto", "stato", "'chiuso'"), ("azienda", "citta", "'Reggio Emilia'"),
            ("contatto", "ruolo", "'Acquisti'"), ("evento", "tipo", "'nota'"), ("evento", "pratica_id", "NULL"),
            ("messaggio", "punto_taglio", "99"),
        ])
    func scritturaGrezzaSenzaStorico(tabella: String, campo: String, valore: String) throws {
        let popolato = try ArchivioPopolato()
        let id: UUID = switch tabella {
        case "pratica": popolato.pratica.id
        case "punto_aperto": popolato.puntoAperto.id
        case "azienda": popolato.azienda.id
        case "contatto": popolato.contatto.id
        default: popolato.id(tabella)
        }
        let colonna = tabella == "azienda" && campo == "citta"
            ? try #require(try popolato.archivio.leggi { db in
                try String.fetchOne(db, sql: "SELECT name FROM pragma_table_info('azienda') WHERE name LIKE 'citt%'")
            })
            : campo
        let prima = try popolato.grezza(tabella, id)
        #expect(throws: ErroreArchivio.scritturaSenzaStorico(tabella: tabella)) {
            try sqlGrezzo(popolato.archivio, "UPDATE \"\(tabella)\" SET \"\(colonna)\" = \(valore) WHERE id = ?", id)
        }
        // The same value again is no change: it passes and writes nothing.
        try sqlGrezzo(popolato.archivio, "UPDATE \"\(tabella)\" SET \"\(colonna)\" = \"\(colonna)\" WHERE id = ?", id)
        #expect(try popolato.grezza(tabella, id) == prima)
        #expect(try popolato.righeStorico().isEmpty)
    }

    @Test("A table with history cannot be rewritten by REPLACE, nor change its id or rowid")
    func sostituzioneConStorico() throws {
        let popolato = try ArchivioPopolato()
        let prima = try popolato.grezza("pratica", popolato.pratica.id)
        #expect(throws: ErroreArchivio.sostituzioneVietata(tabella: "pratica")) {
            try sqlGrezzo(popolato.archivio, """
                INSERT OR REPLACE INTO pratica (id, oggetto, fase, esito, palla, palla_dal, creata_il, archiviata)
                VALUES (?, 'Sostituita', 1, 'Aperta', 'Io', '2026-12-10 13:15:00.250', '2026-12-10 13:15:00.250', 0)
                """, popolato.pratica.id)
        }
        let rowid = try #require(try popolato.archivio.leggi { db in
            try Int.fetchOne(db, sql: "SELECT rowid FROM pratica WHERE id = ?", arguments: [popolato.pratica.id.uuidString.lowercased()])
        })
        #expect(throws: ErroreArchivio.sostituzioneVietata(tabella: "pratica")) {
            try sqlGrezzo(popolato.archivio, """
                INSERT OR REPLACE INTO pratica (rowid, id, oggetto, fase, esito, palla, palla_dal, creata_il, archiviata)
                VALUES (\(rowid), ?, 'Sostituita', 1, 'Aperta', 'Io', '2026-12-10 13:15:00.250', '2026-12-10 13:15:00.250', 0)
                """, UUID())
        }
        #expect(throws: ErroreArchivio.immutabile(tabella: "pratica", campo: "rowid")) {
            try sqlGrezzo(popolato.archivio, "UPDATE pratica SET rowid = rowid + 1000 WHERE id = ?", popolato.pratica.id)
        }
        #expect(throws: ErroreArchivio.immutabile(tabella: "pratica", campo: "id")) {
            try sqlGrezzo(popolato.archivio, "UPDATE pratica SET id = lower(hex(randomblob(16))) WHERE id = ?", popolato.pratica.id)
        }
        #expect(try popolato.grezza("pratica", popolato.pratica.id) == prima)
        #expect(try popolato.righeStorico().isEmpty)
    }

    @Test("An indirect change (ON DELETE SET NULL on evento.pratica_id) cannot skip the history")
    func setNullIndiretto() throws {
        let popolato = try ArchivioPopolato()
        // `altraPratica` has no immutable children that cascade: only an event pointing to it.
        var evento = popolato.evento
        evento.praticaId = popolato.altraPratica.id
        try popolato.archivio.aggiorna(evento, adesso: Esempi.dataDopo)
        let righe = try popolato.righeStorico().count
        #expect(throws: ErroreArchivio.scritturaSenzaStorico(tabella: "evento")) {
            try sqlGrezzo(popolato.archivio, "DELETE FROM pratica WHERE id = ?", popolato.altraPratica.id)
        }
        #expect(try popolato.archivio.leggi { db in try RigaEvento.find(evento.id).fetchOne(db) }?.praticaId
            == popolato.altraPratica.id)
        #expect(try popolato.righeStorico().count == righe)
    }

    @Test("Migration 0004 is exactly the generator's output over the registries")
    func migrazioneGenerata() throws {
        let popolato = try ArchivioPopolato()
        let generata = try popolato.archivio.leggi { db in
            try GeneratoreTrigger.fase1 { tabella in
                try String.fetchAll(db, sql: "SELECT name FROM pragma_table_info(?)", arguments: [tabella])
            }
        }
        let congelata = try #require(Migrazioni.elenco.first { $0.numero == 4 }).sql
        #expect(generata == congelata)
    }
}
