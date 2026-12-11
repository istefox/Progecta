import Foundation
import SQLiteData
import Testing
@testable import Archivio

/// Expected schema, written by hand from proposal §12 and decisions #17 and #25: it must not be
/// derived from the migrations it checks.
private let schemaAtteso: [String: [String]] = [
    // §12.1
    "pratica": ["id", "cliente_id", "oggetto", "tipo", "origine", "responsabile_id", "fase", "giro", "esito",
                "motivo_esito", "palla", "palla_a_id", "palla_dal", "scadenza", "creata_il", "archiviata"],
    "pratica_riferimento": ["id", "pratica_id", "tipo", "valore"],
    "pratica_persona": ["id", "pratica_id", "contatto_id", "ruolo"],
    "fase_storia": ["id", "pratica_id", "fase", "giro", "dal", "al", "nota", "evento_id"],
    "palla_storia": ["id", "pratica_id", "palla", "a_id", "dal", "al", "motivo", "evento_id"],
    "punto_aperto": ["id", "pratica_id", "direzione", "testo", "assegnato_a_id", "origine_evento_id", "scadenza",
                     "stato", "chiuso_il", "chiuso_da_evento_id", "motivo_chiusura"],
    "storico_modifiche": ["id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo"],
    // §12.2
    "evento": ["id", "pratica_id", "tipo", "data_evento", "creato_il", "dispositivo", "titolo", "testo", "direzione",
               "canale", "rettifica_di_id"],
    "evento_persona": ["id", "evento_id", "contatto_id", "ruolo"],
    "allegato": ["id", "sha256", "nome_originale", "tipo_rilevato", "dimensione", "pagine", "testo_estratto", "origine",
                 "creato_il", "stato_anteprima"],
    "evento_allegato": ["id", "evento_id", "allegato_id", "ruolo", "in_linea"],
    "annotazione": ["id", "allegato_id", "pagina", "dati_penna", "creata_il"],
    "messaggio": ["id", "id_internet", "id_graph", "conversazione_id", "casella", "oggetto", "mittente", "destinatari",
                  "copie", "inviato_il", "ricevuto_il", "direzione", "testo_nuovo", "punto_taglio", "eml_allegato_id",
                  "html_allegato_id", "evento_id", "collegamento_web", "assente_dal"],
    "conversazione": ["id", "id_graph", "pratica_id", "oggetto_normalizzato", "primo_il", "ultimo_il"],
    "posta_candidata": ["id_graph", "intestazioni", "anteprima", "suggerimento", "scade_il"],
    "posta_stato": ["casella", "cartella", "segnalibro_delta", "ultima_sinc", "errore"],
    "posta_regola": ["id", "tipo", "schema", "azione"],
    // §12.5
    "azienda": ["id", "ragione_sociale", "tipo", "città", "domini", "nota"],
    "contatto": ["id", "azienda_id", "nome", "ruolo", "tipo", "indirizzi", "telefoni"],
    // Decision #17
    "etichetta": ["id", "nome", "esclusa_da_assistente", "archiviata", "creata_il"],
    "etichetta_uso": ["id", "etichetta_id", "tabella", "riga_id", "creata_il"],
    "impostazione": ["id", "chiave", "valore", "aggiornata_il", "dispositivo"],
    "impostazione_locale": ["chiave", "valore", "aggiornata_il"],
]

private func nomiTabelle(_ db: Database) throws -> Set<String> {
    Set(try String.fetchAll(db, sql: """
        SELECT name FROM sqlite_master
        WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name <> 'grdb_migrations'
        """))
}

private func colonne(_ db: Database, _ tabella: String) throws -> [String] {
    try String.fetchAll(db, sql: "SELECT name FROM pragma_table_info(?) ORDER BY cid", arguments: [tabella])
}

/// Full dump of the schema plus the migration log, to compare two archives.
private func impronta(_ db: Database) throws -> [String] {
    try String.fetchAll(db, sql: """
        SELECT type || '|' || name || '|' || IFNULL(sql, '') FROM sqlite_master ORDER BY type, name
        """) + String.fetchAll(db, sql: "SELECT identifier FROM grdb_migrations ORDER BY identifier")
}

@Suite("Schema and migrations")
struct SchemaTests {
    @Test("An empty archive gets exactly the 23 tables, each with the listed columns in order")
    func tabelleEColonne() throws {
        let archivio = try Schema.archivioInMemoria()
        try archivio.read { db in
            let tabelle = try nomiTabelle(db)
            #expect(tabelle == Set(schemaAtteso.keys))
            #expect(schemaAtteso.count == 23)
            for (tabella, attese) in schemaAtteso {
                let trovate = try colonne(db, tabella)
                #expect(trovate == attese, "columns of \(tabella)")
            }
        }
    }

    @Test("Migrations are numbered 1, 2, 3… with unique names, and all are applied")
    func migrazioniNumerate() throws {
        let numeri = Migrazioni.elenco.map(\.numero)
        #expect(numeri == Array(1...numeri.count))
        #expect(Set(Migrazioni.elenco.map(\.nome)).count == numeri.count)
        #expect(Migrazioni.elenco.first?.identificativo == "0001_tabelle_fase_1")
        let archivio = try Schema.archivioInMemoria()
        let applicate = try archivio.read { db in
            try String.fetchAll(db, sql: "SELECT identifier FROM grdb_migrations ORDER BY identifier")
        }
        #expect(applicate == Migrazioni.elenco.map(\.identificativo))
    }

    @Test("Re-applying the migrations to a copy of a migrated archive changes nothing")
    func riapplicazioneIdempotente() throws {
        let cartella = FileManager.default.temporaryDirectory
            .appendingPathComponent("archivio-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cartella, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: cartella) }
        let originale = cartella.appendingPathComponent("originale.sqlite").path
        let copia = cartella.appendingPathComponent("copia.sqlite").path

        let primo = try Schema.apriArchivio(percorso: originale)
        let prima = try primo.read(impronta)
        try primo.close()
        try FileManager.default.copyItem(atPath: originale, toPath: copia)

        let secondo = try Schema.apriArchivio(percorso: copia)
        try Migrazioni.applica(a: secondo)
        let dopo = try secondo.read(impronta)
        let riservate = try secondo.read { db in
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM etichetta WHERE nome = 'Riservata'")
        }
        try secondo.close()

        #expect(dopo == prima)
        #expect(riservate == 1)
    }

    @Test("The three indexes of §12.6 exist; id_internet and sha256 are unique")
    func indici() throws {
        let archivio = try Schema.archivioInMemoria()
        try archivio.read { db in
            func indice(_ nome: String) throws -> (tabella: String, unico: Bool, colonne: [String])? {
                guard let tabella = try String.fetchOne(
                    db, sql: "SELECT tbl_name FROM sqlite_master WHERE type = 'index' AND name = ?",
                    arguments: [nome]) else { return nil }
                let unico = try Bool.fetchOne(
                    db, sql: "SELECT \"unique\" FROM pragma_index_list(?) WHERE name = ?",
                    arguments: [tabella, nome]) ?? false
                let colonne = try String.fetchAll(
                    db, sql: "SELECT name FROM pragma_index_info(?) ORDER BY seqno", arguments: [nome])
                return (tabella, unico, colonne)
            }
            let messaggio = try #require(try indice("messaggio_id_internet_unico"))
            #expect(messaggio.tabella == "messaggio" && messaggio.unico && messaggio.colonne == ["id_internet"])
            let allegato = try #require(try indice("allegato_sha256_unico"))
            #expect(allegato.tabella == "allegato" && allegato.unico && allegato.colonne == ["sha256"])
            let riferimento = try #require(try indice("pratica_riferimento_valore"))
            #expect(riferimento.tabella == "pratica_riferimento" && !riferimento.unico
                && riferimento.colonne == ["valore"])
        }
    }

    @Test("A second messaggio with the same id_internet is refused")
    func idInternetUnico() throws {
        let archivio = try Schema.archivioInMemoria()
        try archivio.write { db in
            try RigaMessaggio.insert { Esempi.messaggio() }.execute(db)
        }
        #expect(throws: (any Error).self) {
            try archivio.write { db in
                var doppione = Esempi.messaggio()
                doppione = RigaMessaggio(
                    id: UUID(), idInternet: doppione.idInternet, idGraph: nil, conversazioneId: nil,
                    casella: doppione.casella, oggetto: doppione.oggetto, mittente: doppione.mittente,
                    destinatari: [], copie: [], inviatoIl: nil, ricevutoIl: nil, direzione: nil,
                    testoNuovo: nil, puntoTaglio: nil, emlAllegatoId: nil, htmlAllegatoId: nil,
                    eventoId: nil, collegamentoWeb: nil, assenteDal: nil)
                try RigaMessaggio.insert { doppione }.execute(db)
            }
        }
    }

    @Test("A second allegato with the same sha256 is refused")
    func sha256Unico() throws {
        let archivio = try Schema.archivioInMemoria()
        try archivio.write { db in
            try RigaAllegato.insert { Esempi.allegato() }.execute(db)
        }
        #expect(throws: (any Error).self) {
            try archivio.write { db in
                var doppione = Esempi.allegato()
                doppione = RigaAllegato(
                    id: UUID(), sha256: doppione.sha256, nomeOriginale: "altro nome.pdf", tipoRilevato: nil,
                    dimensione: doppione.dimensione, pagine: nil, testoEstratto: nil, origine: nil,
                    creatoIl: doppione.creatoIl, statoAnteprima: nil)
                try RigaAllegato.insert { doppione }.execute(db)
            }
        }
    }

    @Test("posta_candidata, posta_stato and impostazione_locale are not synchronisable")
    func tabelleLocali() throws {
        let sincronizzabili = Schema.nomiSincronizzabili
        #expect(!sincronizzabili.contains("posta_candidata"))
        #expect(!sincronizzabili.contains("posta_stato"))
        #expect(!sincronizzabili.contains("impostazione_locale"))
        #expect(Schema.nomiLocali == ["posta_candidata", "posta_stato", "impostazione_locale"])
        #expect(sincronizzabili.count == 20)
        #expect(sincronizzabili.isDisjoint(with: Schema.nomiLocali))
        #expect(sincronizzabili.union(Schema.nomiLocali) == Set(schemaAtteso.keys))
    }

    @Test("Every synchronised table has one single primary key and only CASCADE or SET NULL foreign keys")
    func vincoliSincronizzazione() throws {
        let archivio = try Schema.archivioInMemoria()
        try archivio.read { db in
            for tabella in Schema.nomiSincronizzabili {
                let chiavi = try String.fetchAll(
                    db, sql: "SELECT name FROM pragma_table_info(?) WHERE pk > 0", arguments: [tabella])
                #expect(chiavi == ["id"], "primary key of \(tabella)")
                let azioni = try String.fetchAll(
                    db, sql: "SELECT on_delete FROM pragma_foreign_key_list(?)", arguments: [tabella])
                #expect(azioni.allSatisfy { $0 == "CASCADE" || $0 == "SET NULL" }, "ON DELETE of \(tabella)")
                let bersagli = try String.fetchAll(
                    db, sql: "SELECT \"table\" FROM pragma_foreign_key_list(?)", arguments: [tabella])
                #expect(!bersagli.contains(tabella), "\(tabella) references itself")
                #expect(Set(bersagli).isSubset(of: Schema.nomiSincronizzabili), "\(tabella) references a local table")
            }
        }
    }

    @Test("Foreign keys point to the tables of the ticket")
    func chiaviEsterne() throws {
        let attese: Set<String> = [
            "contatto.azienda_id>azienda", "pratica.cliente_id>azienda", "pratica.responsabile_id>contatto",
            "pratica_riferimento.pratica_id>pratica", "pratica_persona.pratica_id>pratica",
            "pratica_persona.contatto_id>contatto", "fase_storia.pratica_id>pratica", "fase_storia.evento_id>evento",
            "palla_storia.pratica_id>pratica", "palla_storia.evento_id>evento", "punto_aperto.pratica_id>pratica",
            "punto_aperto.assegnato_a_id>contatto", "punto_aperto.origine_evento_id>evento",
            "punto_aperto.chiuso_da_evento_id>evento", "evento.pratica_id>pratica", "evento_persona.evento_id>evento",
            "evento_persona.contatto_id>contatto", "evento_allegato.evento_id>evento",
            "evento_allegato.allegato_id>allegato", "annotazione.allegato_id>allegato",
            "conversazione.pratica_id>pratica", "messaggio.conversazione_id>conversazione",
            "messaggio.eml_allegato_id>allegato", "messaggio.html_allegato_id>allegato",
            "messaggio.evento_id>evento", "etichetta_uso.etichetta_id>etichetta",
        ]
        let archivio = try Schema.archivioInMemoria()
        let trovate = try archivio.read { db in
            var trovate = Set<String>()
            for tabella in schemaAtteso.keys {
                let righe = try String.fetchAll(db, sql: """
                    SELECT ? || '.' || "from" || '>' || "table" FROM pragma_foreign_key_list(?)
                    """, arguments: [tabella, tabella])
                trovate.formUnion(righe)
            }
            return trovate
        }
        #expect(trovate == attese)
    }

    @Test("Foreign keys are enforced")
    func chiaviEsterneAttive() throws {
        let archivio = try Schema.archivioInMemoria()
        #expect(throws: (any Error).self) {
            try archivio.write { db in
                try RigaPraticaRiferimento.insert {
                    RigaPraticaRiferimento(id: UUID(), praticaId: UUID(), tipo: "Pratica", valore: "260001")
                }.execute(db)
            }
        }
    }

    @Test("Migration 0003 creates the Riservata label with its derived id")
    func etichettaRiservata() throws {
        let archivio = try Schema.archivioInMemoria()
        let righe = try archivio.read { db in try RigaEtichetta.all.fetchAll(db) }
        #expect(righe.count == 1)
        let riservata = try #require(righe.first)
        #expect(riservata.id == IdentificativiDerivati.etichetta(nome: "Riservata"))
        #expect(riservata.nome == "Riservata")
        #expect(riservata.esclusaDaAssistente)
        #expect(!riservata.archiviata)
    }

    @Test("Columns with a default get it when the insert leaves them out")
    func valoriPredefiniti() throws {
        let archivio = try Schema.archivioInMemoria()
        let valori = try archivio.write { db -> [String] in
            let quando = "2026-12-10 13:15:00.000"
            try db.execute(sql: """
                INSERT INTO azienda (id, ragione_sociale, tipo) VALUES ('a1', 'Officine Esempio Srl', 'cliente');
                INSERT INTO contatto (id, nome) VALUES ('c1', 'Marco Bianchi');
                INSERT INTO pratica (id, oggetto, fase, esito, palla, palla_dal, creata_il)
                    VALUES ('p1', 'Basamento pompa', 1, 'Aperta', 'Io', ?, ?);
                INSERT INTO evento (id, tipo, data_evento, creato_il, dispositivo, titolo)
                    VALUES ('e1', 'nota', ?, ?, 'Mac', 'Nota');
                INSERT INTO allegato (id, sha256, nome_originale, dimensione, creato_il)
                    VALUES ('f1', 'abc', 'Disegno D-1001.pdf', 1, ?);
                INSERT INTO evento_allegato (id, evento_id, allegato_id) VALUES ('ea1', 'e1', 'f1');
                INSERT INTO messaggio (id, id_internet, casella, oggetto, mittente)
                    VALUES ('m1', 'x@mail.example', 'vendite', 'Oggetto', 'marco.bianchi@officine-esempio.example');
                INSERT INTO etichetta (id, nome, creata_il) VALUES ('t1', 'Urgente', ?);
                """, arguments: [quando, quando, quando, quando, quando, quando])
            return try String.fetchAll(db, sql: """
                SELECT domini FROM azienda
                UNION ALL SELECT indirizzi || telefoni FROM contatto
                UNION ALL SELECT archiviata FROM pratica
                UNION ALL SELECT in_linea FROM evento_allegato
                UNION ALL SELECT destinatari || copie FROM messaggio
                UNION ALL SELECT esclusa_da_assistente || archiviata FROM etichetta WHERE id = 't1'
                """)
        }
        #expect(valori == ["[]", "[][]", "0", "0", "[][]", "00"])
    }
}
