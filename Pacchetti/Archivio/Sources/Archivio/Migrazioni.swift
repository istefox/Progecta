import Foundation
import SQLiteData

/// Numbered migrations of the archive (prompt §7.1 rule 10).
///
/// Rules for whoever adds a migration:
/// - A migration is never rewritten once merged. A schema change is a NEW migration with the next
///   number, tried first on a copy of the archive.
/// - The SQL of a migration is a frozen literal: no value computed from other code, so that later
///   edits elsewhere cannot change what an old migration does.
/// - Money is stored in euro cents as INTEGER, quantities as INTEGER, the unit price per piece
///   (prompt §7.1 rule 8). The Step 1 tables hold no money field.
/// - Dates are stored in UTC as TEXT `yyyy-MM-dd HH:mm:ss.SSS`, the format SQLiteData binds for
///   `Date` (prompt §7.1 rule 9).
/// - UUIDs are stored as lowercase TEXT, the format SQLiteData binds for `UUID`.
/// - Removing or renaming a column or a table is not allowed on synchronised tables
///   (SQLiteData, CloudKitSync.md, "Disallowed migrations").
public enum Migrazioni {
    /// One numbered migration.
    public struct Migrazione: Sendable {
        public let numero: Int
        public let nome: String
        let sql: String

        /// Identifier written in GRDB's `grdb_migrations` table: `0001_tabelle_fase_1`.
        public var identificativo: String {
            let cifre = String(numero)
            return String(repeating: "0", count: max(0, 4 - cifre.count)) + cifre + "_" + nome
        }
    }

    /// Every migration, in order. Append only.
    public static let elenco: [Migrazione] = [
        Migrazione(numero: 1, nome: "tabelle_fase_1", sql: sql0001),
        Migrazione(numero: 2, nome: "indici_fase_1", sql: sql0002),
        Migrazione(numero: 3, nome: "etichetta_riservata", sql: sql0003),
        Migrazione(numero: 4, nome: "immutabili_e_storico_fase_1", sql: sql0004),
    ]

    /// Migrator with every migration registered. Never sets `eraseDatabaseOnSchemaChange`:
    /// an archive is never erased to follow a schema change (rule 10).
    public static var migratore: DatabaseMigrator {
        var migratore = DatabaseMigrator()
        for migrazione in elenco {
            let sql = migrazione.sql
            migratore.registerMigration(migrazione.identificativo) { db in
                try db.execute(sql: sql)
            }
        }
        return migratore
    }

    /// Applies the migrations not yet applied. Already applied ones are skipped.
    public static func applica(a archivio: any DatabaseWriter) throws {
        try migratore.migrate(archivio)
    }
}

// MARK: - 0001: tables of Step 1 (proposal §12.1, §12.2, §12.5; docs/risposte-domande-aperte.md #17, #25)
//
// IPOTESI (prompt §7.1 rule 1, to verify in prototype P4): SQLiteData 1.13.0 constraints on
// synchronised tables, read in Sources/SQLiteData/Documentation.docc/Articles/CloudKitSync.md and
// Sources/SQLiteData/CloudKit/SyncEngine.swift (validateSchema, tablesByOrder):
// - one single, non-compound TEXT primary key per synchronised table: so `pratica_persona`,
//   `evento_persona`, `evento_allegato` get an `id` that §12 does not list;
// - every REFERENCES needs ON DELETE CASCADE, SET NULL or SET DEFAULT (NO ACTION and RESTRICT are
//   rejected): required parents use CASCADE, optional ones SET NULL. The sources do not choose the
//   action; deletions are ruled by Step 2 (prompt §7.1 rule 5);
// - no cycle between synchronised tables, a table referencing itself included: so
//   `evento.rettifica_di_id` holds an `evento` id WITHOUT a REFERENCES clause;
// - `palla_a_id`, `palla_storia.a_id` (Collega or Fornitore, target not fixed by §12),
//   `storico_modifiche.riga_id` and `etichetta_uso.riga_id` (any table) have no REFERENCES;
// - primary keys have no DEFAULT: every id is generated in Swift on the device, random (v4) or
//   derived (v5, see `IdentificativiDerivati`). CloudKitSync.md suggests
//   `NOT NULL ON CONFLICT REPLACE DEFAULT (uuid())` for drafts inserted without id.
// - `città`: SQLite accepts the accented column name; that CloudKit accepts it as a record field
//   key is not verified.
// Local tables (`posta_candidata`, `posta_stato`, `impostazione_locale`) keep their natural keys
// and reference no synchronised table. STRICT tables, as in the SQLiteData samples.
private let sql0001 = """
    CREATE TABLE "azienda" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "ragione_sociale" TEXT NOT NULL,
      "tipo" TEXT NOT NULL,
      "città" TEXT,
      "domini" TEXT NOT NULL DEFAULT '[]',
      "nota" TEXT
    ) STRICT;

    CREATE TABLE "contatto" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "azienda_id" TEXT REFERENCES "azienda"("id") ON DELETE SET NULL,
      "nome" TEXT NOT NULL,
      "ruolo" TEXT,
      "tipo" TEXT,
      "indirizzi" TEXT NOT NULL DEFAULT '[]',
      "telefoni" TEXT NOT NULL DEFAULT '[]'
    ) STRICT;

    CREATE TABLE "pratica" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "cliente_id" TEXT REFERENCES "azienda"("id") ON DELETE SET NULL,
      "oggetto" TEXT NOT NULL,
      "tipo" TEXT,
      "origine" TEXT,
      "responsabile_id" TEXT REFERENCES "contatto"("id") ON DELETE SET NULL,
      "fase" INTEGER NOT NULL,
      "giro" INTEGER,
      "esito" TEXT NOT NULL,
      "motivo_esito" TEXT,
      "palla" TEXT NOT NULL,
      "palla_a_id" TEXT,
      "palla_dal" TEXT NOT NULL,
      "scadenza" TEXT,
      "creata_il" TEXT NOT NULL,
      "archiviata" INTEGER NOT NULL DEFAULT 0
    ) STRICT;

    CREATE TABLE "pratica_riferimento" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "pratica_id" TEXT NOT NULL REFERENCES "pratica"("id") ON DELETE CASCADE,
      "tipo" TEXT NOT NULL,
      "valore" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "pratica_persona" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "pratica_id" TEXT NOT NULL REFERENCES "pratica"("id") ON DELETE CASCADE,
      "contatto_id" TEXT NOT NULL REFERENCES "contatto"("id") ON DELETE CASCADE,
      "ruolo" TEXT
    ) STRICT;

    CREATE TABLE "evento" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "pratica_id" TEXT REFERENCES "pratica"("id") ON DELETE SET NULL,
      "tipo" TEXT NOT NULL,
      "data_evento" TEXT NOT NULL,
      "creato_il" TEXT NOT NULL,
      "dispositivo" TEXT NOT NULL,
      "titolo" TEXT NOT NULL,
      "testo" TEXT,
      "direzione" TEXT,
      "canale" TEXT,
      "rettifica_di_id" TEXT
    ) STRICT;

    CREATE TABLE "fase_storia" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "pratica_id" TEXT NOT NULL REFERENCES "pratica"("id") ON DELETE CASCADE,
      "fase" INTEGER NOT NULL,
      "giro" INTEGER,
      "dal" TEXT NOT NULL,
      "al" TEXT,
      "nota" TEXT,
      "evento_id" TEXT REFERENCES "evento"("id") ON DELETE SET NULL
    ) STRICT;

    CREATE TABLE "palla_storia" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "pratica_id" TEXT NOT NULL REFERENCES "pratica"("id") ON DELETE CASCADE,
      "palla" TEXT NOT NULL,
      "a_id" TEXT,
      "dal" TEXT NOT NULL,
      "al" TEXT,
      "motivo" TEXT,
      "evento_id" TEXT REFERENCES "evento"("id") ON DELETE SET NULL
    ) STRICT;

    CREATE TABLE "punto_aperto" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "pratica_id" TEXT NOT NULL REFERENCES "pratica"("id") ON DELETE CASCADE,
      "direzione" TEXT NOT NULL,
      "testo" TEXT NOT NULL,
      "assegnato_a_id" TEXT REFERENCES "contatto"("id") ON DELETE SET NULL,
      "origine_evento_id" TEXT REFERENCES "evento"("id") ON DELETE SET NULL,
      "scadenza" TEXT,
      "stato" TEXT NOT NULL,
      "chiuso_il" TEXT,
      "chiuso_da_evento_id" TEXT REFERENCES "evento"("id") ON DELETE SET NULL,
      "motivo_chiusura" TEXT
    ) STRICT;

    CREATE TABLE "storico_modifiche" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "tabella" TEXT NOT NULL,
      "riga_id" TEXT NOT NULL,
      "campo" TEXT NOT NULL,
      "valore_prima" TEXT,
      "valore_dopo" TEXT,
      "quando" TEXT NOT NULL,
      "dispositivo" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "evento_persona" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "evento_id" TEXT NOT NULL REFERENCES "evento"("id") ON DELETE CASCADE,
      "contatto_id" TEXT NOT NULL REFERENCES "contatto"("id") ON DELETE CASCADE,
      "ruolo" TEXT
    ) STRICT;

    CREATE TABLE "allegato" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "sha256" TEXT NOT NULL,
      "nome_originale" TEXT NOT NULL,
      "tipo_rilevato" TEXT,
      "dimensione" INTEGER NOT NULL,
      "pagine" INTEGER,
      "testo_estratto" TEXT,
      "origine" TEXT,
      "creato_il" TEXT NOT NULL,
      "stato_anteprima" TEXT
    ) STRICT;

    CREATE TABLE "evento_allegato" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "evento_id" TEXT NOT NULL REFERENCES "evento"("id") ON DELETE CASCADE,
      "allegato_id" TEXT NOT NULL REFERENCES "allegato"("id") ON DELETE CASCADE,
      "ruolo" TEXT,
      "in_linea" INTEGER NOT NULL DEFAULT 0
    ) STRICT;

    CREATE TABLE "annotazione" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "allegato_id" TEXT NOT NULL REFERENCES "allegato"("id") ON DELETE CASCADE,
      "pagina" INTEGER NOT NULL,
      "dati_penna" BLOB NOT NULL,
      "creata_il" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "conversazione" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "id_graph" TEXT,
      "pratica_id" TEXT REFERENCES "pratica"("id") ON DELETE SET NULL,
      "oggetto_normalizzato" TEXT NOT NULL,
      "primo_il" TEXT,
      "ultimo_il" TEXT
    ) STRICT;

    CREATE TABLE "messaggio" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "id_internet" TEXT NOT NULL,
      "id_graph" TEXT,
      "conversazione_id" TEXT REFERENCES "conversazione"("id") ON DELETE SET NULL,
      "casella" TEXT NOT NULL,
      "oggetto" TEXT NOT NULL,
      "mittente" TEXT NOT NULL,
      "destinatari" TEXT NOT NULL DEFAULT '[]',
      "copie" TEXT NOT NULL DEFAULT '[]',
      "inviato_il" TEXT,
      "ricevuto_il" TEXT,
      "direzione" TEXT,
      "testo_nuovo" TEXT,
      "punto_taglio" INTEGER,
      "eml_allegato_id" TEXT REFERENCES "allegato"("id") ON DELETE SET NULL,
      "html_allegato_id" TEXT REFERENCES "allegato"("id") ON DELETE SET NULL,
      "evento_id" TEXT REFERENCES "evento"("id") ON DELETE SET NULL,
      "collegamento_web" TEXT,
      "assente_dal" TEXT
    ) STRICT;

    CREATE TABLE "posta_candidata" (
      "id_graph" TEXT PRIMARY KEY NOT NULL,
      "intestazioni" TEXT NOT NULL,
      "anteprima" TEXT,
      "suggerimento" TEXT,
      "scade_il" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "posta_stato" (
      "casella" TEXT NOT NULL,
      "cartella" TEXT NOT NULL,
      "segnalibro_delta" TEXT,
      "ultima_sinc" TEXT,
      "errore" TEXT,
      PRIMARY KEY ("casella", "cartella")
    ) STRICT;

    CREATE TABLE "posta_regola" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "tipo" TEXT NOT NULL,
      "schema" TEXT NOT NULL,
      "azione" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "etichetta" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "nome" TEXT NOT NULL,
      "esclusa_da_assistente" INTEGER NOT NULL DEFAULT 0,
      "archiviata" INTEGER NOT NULL DEFAULT 0,
      "creata_il" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "etichetta_uso" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "etichetta_id" TEXT NOT NULL REFERENCES "etichetta"("id") ON DELETE CASCADE,
      "tabella" TEXT NOT NULL,
      "riga_id" TEXT NOT NULL,
      "creata_il" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "impostazione" (
      "id" TEXT PRIMARY KEY NOT NULL,
      "chiave" TEXT NOT NULL,
      "valore" TEXT NOT NULL,
      "aggiornata_il" TEXT NOT NULL,
      "dispositivo" TEXT NOT NULL
    ) STRICT;

    CREATE TABLE "impostazione_locale" (
      "chiave" TEXT PRIMARY KEY NOT NULL,
      "valore" TEXT NOT NULL,
      "aggiornata_il" TEXT NOT NULL
    ) STRICT;
    """

// MARK: - 0002: indexes of proposal §12.6 that concern Step 1 tables
//
// `invio_documento.prodotto_id` and `invio.inviato_il` belong to Step 2+ tables; FTS5 to Step 2.
//
// IPOTESI (to settle in P4): SQLiteData 1.13.0 refuses to start a SyncEngine when a synchronised
// table has a UNIQUE index other than its primary key (SyncEngine.swift, validateSchema,
// `PragmaIndexList ... isUnique && origin != "pk"`). The two unique indexes below are kept
// because §12.6 asks for them, as separate named indexes so that a later migration can drop them:
// the primary key, derived from the same value (`IdentificativiDerivati`), already keeps two
// devices from creating two rows for the same message or file.
private let sql0002 = """
    CREATE UNIQUE INDEX "messaggio_id_internet_unico" ON "messaggio"("id_internet");
    CREATE UNIQUE INDEX "allegato_sha256_unico" ON "allegato"("sha256");
    CREATE INDEX "pratica_riferimento_valore" ON "pratica_riferimento"("valore");
    """

// MARK: - 0003: initial row of `etichetta` (docs/risposte-domande-aperte.md #17)
//
// "Riservata", excluded from the network assistant. Its id is the v5 derivation of
// `etichetta:riservata` (93d8849f-fc08-533c-abff-9c4062196053, checked by a test against
// `IdentificativiDerivati.etichetta(nome:)`), and its date is a fixed literal, so that every
// device creates the same row. INSERT OR IGNORE: a row already received from another device wins.
private let sql0003 = """
    INSERT OR IGNORE INTO "etichetta" ("id", "nome", "esclusa_da_assistente", "archiviata", "creata_il")
    VALUES ('93d8849f-fc08-533c-abff-9c4062196053', 'Riservata', 1, 0, '2026-01-01 00:00:00.000');
    """

// MARK: - 0004: immutable rows and change history of Step 1 (proposal §2.3 rules 1 and 2, §12 column
// "Imm."; prompt §7.1 rules 3 and 4; docs/risposte-domande-aperte.md #25; ticket 0.5)
//
// Everything lives in triggers, so raw SQL and any other connection obey the same rules.
// The SQL below is the frozen output of `GeneratoreTrigger.fase1` over `RegoleImmutabili` and
// `RegoleStorico`; a test fails if the two differ. Messages are fixed text parsed by `ErroreArchivio`:
// `progecta.immutabile:<tabella>.<campo>`, `progecta.eliminazione_vietata:<tabella>`,
// `progecta.derivato_riservato:<tabella>.<campo>`, `progecta.scrittura_senza_storico:<tabella>`,
// `progecta.sostituzione_vietata:<tabella>`.
//
// SQL functions registered by `ArchivioLocale` on its connections (a connection that never registered
// them fails with "no such function" on any statement that fires these triggers, so it cannot write
// around the rules):
// - `progecta_adesso()`: the "adesso" given to the write in progress, as a Julian day; NULL outside
//   such a write.
// - `progecta_derivati()`: 1 only inside a write of the import or cleaning chain
//   (`ArchivioLocale.aggiornaDerivati`), else 0 or NULL.
// - `progecta_dispositivo()`, `progecta_nuovo_id()`: device and new UUID of a history row.
//
// Immutable tables (BEFORE INSERT / UPDATE / DELETE):
// - Class A (content): any change is refused, compared by value (`IS NOT`), so an UPDATE that writes
//   the same value again passes (a whole-row update or an upsert sets every column).
// - Class B (closing): refused once the old value is not NULL.
// - Class C (state): free here; written to history by the AFTER UPDATE trigger below.
// - Class D (derived): refused unless `progecta_derivati()` is 1. `evento.direzione` is derived only
//   for mail events (#25): IPOTESI, a mail event is one whose `tipo` is 'posta'; for the others it is
//   class A.
// - DELETE is always refused (prompt §7.1 rule 5: the full deletion rule is Step 2's).
// - BEFORE INSERT refuses a row whose id, unique key or SQLite rowid already exists, and BEFORE UPDATE
//   refuses a change of rowid: without it `INSERT OR REPLACE` would delete and rewrite the row without
//   firing the DELETE trigger (SQLite fires delete triggers on REPLACE only with `recursive_triggers`).
//   IPOTESI (to verify in #9 P4): it also refuses an upsert (`ON CONFLICT DO UPDATE`) on an existing
//   row, which the SyncEngine may use to apply a record received again.
// - `annotazione` (§12.2): `pagina` and `dati_penna` are free while `progecta_adesso()` is less than
//   24 hours after `creata_il`, then class A. NULL refuses: the window never opens by mistake.
//   IPOTESI: `id`, `allegato_id` and `creata_il` are class A from the start (an annotation stays on
//   its file and its 24 hours cannot be restarted); the window is [0, 24 h), 24 h exactly refuses.
// - `messaggio` (#25): `evento_id`, `eml_allegato_id`, `html_allegato_id`, `assente_dal` class B;
//   `punto_taglio` class C; `testo_nuovo`, `direzione` class D. IPOTESI: `id_graph`,
//   `conversazione_id`, `collegamento_web` are not listed by #25, so they are class A.
//
// History (`<tabella>_storico`, AFTER UPDATE): one `storico_modifiche` row per changed column of
// `pratica`, `punto_aperto`, `azienda`, `contatto` (every column but `id`) and per changed class C
// column of `evento`, `messaggio` and `annotazione` (`pagina`, `dati_penna` within their 24 hours),
// in the same statement, so in the same transaction. A change
// outside a write of `ArchivioLocale` (no "adesso") is refused; an unchanged value writes nothing.
// Indirect changes are recorded too (`evento.pratica_id` set to NULL by ON DELETE SET NULL).
// The four mutable tables also refuse an insert over an existing id or rowid (REPLACE would rewrite the
// row without an UPDATE) and a change of `id` or rowid.
// IPOTESI (to verify in #9 P4): rows written by the SyncEngine pass the same triggers; a change received
// from another device would be recorded a second time unless the triggers skip the engine's writes
// with `sqlitedata_icloud_syncEngineIsSynchronizingChanges()`.
private let sql0004 = """
    CREATE TRIGGER "evento_immutabile_inserimento" BEFORE INSERT ON "evento" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.id') WHERE EXISTS (SELECT 1 FROM "evento" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.rowid') WHERE EXISTS (SELECT 1 FROM "evento" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "evento_immutabile_modifica" BEFORE UPDATE ON "evento" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.data_evento') WHERE NEW."data_evento" IS NOT OLD."data_evento";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.creato_il') WHERE NEW."creato_il" IS NOT OLD."creato_il";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.dispositivo') WHERE NEW."dispositivo" IS NOT OLD."dispositivo";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.titolo') WHERE NEW."titolo" IS NOT OLD."titolo";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.testo') WHERE NEW."testo" IS NOT OLD."testo";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.direzione') WHERE NEW."direzione" IS NOT OLD."direzione" AND OLD."tipo" IS NOT 'posta';
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:evento.direzione') WHERE NEW."direzione" IS NOT OLD."direzione" AND IFNULL(progecta_derivati(), 0) = 0;
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.canale') WHERE NEW."canale" IS NOT OLD."canale";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento.rettifica_di_id') WHERE NEW."rettifica_di_id" IS NOT OLD."rettifica_di_id";
    END;
    CREATE TRIGGER "evento_immutabile_eliminazione" BEFORE DELETE ON "evento" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:evento');
    END;

    CREATE TRIGGER "evento_persona_immutabile_inserimento" BEFORE INSERT ON "evento_persona" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.id') WHERE EXISTS (SELECT 1 FROM "evento_persona" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.rowid') WHERE EXISTS (SELECT 1 FROM "evento_persona" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "evento_persona_immutabile_modifica" BEFORE UPDATE ON "evento_persona" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.evento_id') WHERE NEW."evento_id" IS NOT OLD."evento_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.contatto_id') WHERE NEW."contatto_id" IS NOT OLD."contatto_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_persona.ruolo') WHERE NEW."ruolo" IS NOT OLD."ruolo";
    END;
    CREATE TRIGGER "evento_persona_immutabile_eliminazione" BEFORE DELETE ON "evento_persona" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:evento_persona');
    END;

    CREATE TRIGGER "allegato_immutabile_inserimento" BEFORE INSERT ON "allegato" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.id') WHERE EXISTS (SELECT 1 FROM "allegato" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.rowid') WHERE EXISTS (SELECT 1 FROM "allegato" WHERE rowid = NEW.rowid);
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.sha256') WHERE EXISTS (SELECT 1 FROM "allegato" WHERE "sha256" = NEW."sha256");
    END;
    CREATE TRIGGER "allegato_immutabile_modifica" BEFORE UPDATE ON "allegato" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.sha256') WHERE NEW."sha256" IS NOT OLD."sha256";
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.nome_originale') WHERE NEW."nome_originale" IS NOT OLD."nome_originale";
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:allegato.tipo_rilevato') WHERE NEW."tipo_rilevato" IS NOT OLD."tipo_rilevato" AND IFNULL(progecta_derivati(), 0) = 0;
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.dimensione') WHERE NEW."dimensione" IS NOT OLD."dimensione";
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:allegato.pagine') WHERE NEW."pagine" IS NOT OLD."pagine" AND IFNULL(progecta_derivati(), 0) = 0;
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:allegato.testo_estratto') WHERE NEW."testo_estratto" IS NOT OLD."testo_estratto" AND IFNULL(progecta_derivati(), 0) = 0;
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.origine') WHERE NEW."origine" IS NOT OLD."origine";
      SELECT RAISE(ABORT, 'progecta.immutabile:allegato.creato_il') WHERE NEW."creato_il" IS NOT OLD."creato_il";
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:allegato.stato_anteprima') WHERE NEW."stato_anteprima" IS NOT OLD."stato_anteprima" AND IFNULL(progecta_derivati(), 0) = 0;
    END;
    CREATE TRIGGER "allegato_immutabile_eliminazione" BEFORE DELETE ON "allegato" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:allegato');
    END;

    CREATE TRIGGER "evento_allegato_immutabile_inserimento" BEFORE INSERT ON "evento_allegato" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.id') WHERE EXISTS (SELECT 1 FROM "evento_allegato" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.rowid') WHERE EXISTS (SELECT 1 FROM "evento_allegato" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "evento_allegato_immutabile_modifica" BEFORE UPDATE ON "evento_allegato" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.evento_id') WHERE NEW."evento_id" IS NOT OLD."evento_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.allegato_id') WHERE NEW."allegato_id" IS NOT OLD."allegato_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.ruolo') WHERE NEW."ruolo" IS NOT OLD."ruolo";
      SELECT RAISE(ABORT, 'progecta.immutabile:evento_allegato.in_linea') WHERE NEW."in_linea" IS NOT OLD."in_linea";
    END;
    CREATE TRIGGER "evento_allegato_immutabile_eliminazione" BEFORE DELETE ON "evento_allegato" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:evento_allegato');
    END;

    CREATE TRIGGER "annotazione_immutabile_inserimento" BEFORE INSERT ON "annotazione" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.id') WHERE EXISTS (SELECT 1 FROM "annotazione" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.rowid') WHERE EXISTS (SELECT 1 FROM "annotazione" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "annotazione_immutabile_modifica" BEFORE UPDATE ON "annotazione" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.allegato_id') WHERE NEW."allegato_id" IS NOT OLD."allegato_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.pagina') WHERE NEW."pagina" IS NOT OLD."pagina"
        AND NOT IFNULL(progecta_adesso() - julianday(OLD."creata_il") >= 0
          AND progecta_adesso() - julianday(OLD."creata_il") < 1, 0);
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.dati_penna') WHERE NEW."dati_penna" IS NOT OLD."dati_penna"
        AND NOT IFNULL(progecta_adesso() - julianday(OLD."creata_il") >= 0
          AND progecta_adesso() - julianday(OLD."creata_il") < 1, 0);
      SELECT RAISE(ABORT, 'progecta.immutabile:annotazione.creata_il') WHERE NEW."creata_il" IS NOT OLD."creata_il";
    END;
    CREATE TRIGGER "annotazione_immutabile_eliminazione" BEFORE DELETE ON "annotazione" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:annotazione');
    END;

    CREATE TRIGGER "messaggio_immutabile_inserimento" BEFORE INSERT ON "messaggio" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.id') WHERE EXISTS (SELECT 1 FROM "messaggio" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.rowid') WHERE EXISTS (SELECT 1 FROM "messaggio" WHERE rowid = NEW.rowid);
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.id_internet') WHERE EXISTS (SELECT 1 FROM "messaggio" WHERE "id_internet" = NEW."id_internet");
    END;
    CREATE TRIGGER "messaggio_immutabile_modifica" BEFORE UPDATE ON "messaggio" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.id_internet') WHERE NEW."id_internet" IS NOT OLD."id_internet";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.id_graph') WHERE NEW."id_graph" IS NOT OLD."id_graph";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.conversazione_id') WHERE NEW."conversazione_id" IS NOT OLD."conversazione_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.casella') WHERE NEW."casella" IS NOT OLD."casella";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.oggetto') WHERE NEW."oggetto" IS NOT OLD."oggetto";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.mittente') WHERE NEW."mittente" IS NOT OLD."mittente";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.destinatari') WHERE NEW."destinatari" IS NOT OLD."destinatari";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.copie') WHERE NEW."copie" IS NOT OLD."copie";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.inviato_il') WHERE NEW."inviato_il" IS NOT OLD."inviato_il";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.ricevuto_il') WHERE NEW."ricevuto_il" IS NOT OLD."ricevuto_il";
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:messaggio.direzione') WHERE NEW."direzione" IS NOT OLD."direzione" AND IFNULL(progecta_derivati(), 0) = 0;
      SELECT RAISE(ABORT, 'progecta.derivato_riservato:messaggio.testo_nuovo') WHERE NEW."testo_nuovo" IS NOT OLD."testo_nuovo" AND IFNULL(progecta_derivati(), 0) = 0;
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.eml_allegato_id') WHERE OLD."eml_allegato_id" IS NOT NULL AND NEW."eml_allegato_id" IS NOT OLD."eml_allegato_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.html_allegato_id') WHERE OLD."html_allegato_id" IS NOT NULL AND NEW."html_allegato_id" IS NOT OLD."html_allegato_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.evento_id') WHERE OLD."evento_id" IS NOT NULL AND NEW."evento_id" IS NOT OLD."evento_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.collegamento_web') WHERE NEW."collegamento_web" IS NOT OLD."collegamento_web";
      SELECT RAISE(ABORT, 'progecta.immutabile:messaggio.assente_dal') WHERE OLD."assente_dal" IS NOT NULL AND NEW."assente_dal" IS NOT OLD."assente_dal";
    END;
    CREATE TRIGGER "messaggio_immutabile_eliminazione" BEFORE DELETE ON "messaggio" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:messaggio');
    END;

    CREATE TRIGGER "fase_storia_immutabile_inserimento" BEFORE INSERT ON "fase_storia" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.id') WHERE EXISTS (SELECT 1 FROM "fase_storia" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.rowid') WHERE EXISTS (SELECT 1 FROM "fase_storia" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "fase_storia_immutabile_modifica" BEFORE UPDATE ON "fase_storia" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.pratica_id') WHERE NEW."pratica_id" IS NOT OLD."pratica_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.fase') WHERE NEW."fase" IS NOT OLD."fase";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.giro') WHERE NEW."giro" IS NOT OLD."giro";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.dal') WHERE NEW."dal" IS NOT OLD."dal";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.al') WHERE OLD."al" IS NOT NULL AND NEW."al" IS NOT OLD."al";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.nota') WHERE NEW."nota" IS NOT OLD."nota";
      SELECT RAISE(ABORT, 'progecta.immutabile:fase_storia.evento_id') WHERE NEW."evento_id" IS NOT OLD."evento_id";
    END;
    CREATE TRIGGER "fase_storia_immutabile_eliminazione" BEFORE DELETE ON "fase_storia" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:fase_storia');
    END;

    CREATE TRIGGER "palla_storia_immutabile_inserimento" BEFORE INSERT ON "palla_storia" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.id') WHERE EXISTS (SELECT 1 FROM "palla_storia" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.rowid') WHERE EXISTS (SELECT 1 FROM "palla_storia" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "palla_storia_immutabile_modifica" BEFORE UPDATE ON "palla_storia" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.pratica_id') WHERE NEW."pratica_id" IS NOT OLD."pratica_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.palla') WHERE NEW."palla" IS NOT OLD."palla";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.a_id') WHERE NEW."a_id" IS NOT OLD."a_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.dal') WHERE NEW."dal" IS NOT OLD."dal";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.al') WHERE OLD."al" IS NOT NULL AND NEW."al" IS NOT OLD."al";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.motivo') WHERE NEW."motivo" IS NOT OLD."motivo";
      SELECT RAISE(ABORT, 'progecta.immutabile:palla_storia.evento_id') WHERE NEW."evento_id" IS NOT OLD."evento_id";
    END;
    CREATE TRIGGER "palla_storia_immutabile_eliminazione" BEFORE DELETE ON "palla_storia" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:palla_storia');
    END;

    CREATE TRIGGER "storico_modifiche_immutabile_inserimento" BEFORE INSERT ON "storico_modifiche" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.id') WHERE EXISTS (SELECT 1 FROM "storico_modifiche" WHERE "id" = NEW."id");
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.rowid') WHERE EXISTS (SELECT 1 FROM "storico_modifiche" WHERE rowid = NEW.rowid);
    END;
    CREATE TRIGGER "storico_modifiche_immutabile_modifica" BEFORE UPDATE ON "storico_modifiche" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.id') WHERE NEW."id" IS NOT OLD."id";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.tabella') WHERE NEW."tabella" IS NOT OLD."tabella";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.riga_id') WHERE NEW."riga_id" IS NOT OLD."riga_id";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.campo') WHERE NEW."campo" IS NOT OLD."campo";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.valore_prima') WHERE NEW."valore_prima" IS NOT OLD."valore_prima";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.valore_dopo') WHERE NEW."valore_dopo" IS NOT OLD."valore_dopo";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.quando') WHERE NEW."quando" IS NOT OLD."quando";
      SELECT RAISE(ABORT, 'progecta.immutabile:storico_modifiche.dispositivo') WHERE NEW."dispositivo" IS NOT OLD."dispositivo";
    END;
    CREATE TRIGGER "storico_modifiche_immutabile_eliminazione" BEFORE DELETE ON "storico_modifiche" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:storico_modifiche');
    END;

    CREATE TRIGGER "pratica_storico_inserimento" BEFORE INSERT ON "pratica" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.sostituzione_vietata:pratica')
        WHERE EXISTS (SELECT 1 FROM "pratica" WHERE "id" = NEW."id" OR rowid = NEW.rowid);
    END;
    CREATE TRIGGER "pratica_storico_rowid" BEFORE UPDATE ON "pratica" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:pratica.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:pratica.id') WHERE NEW."id" IS NOT OLD."id";
    END;
    CREATE TRIGGER "pratica_storico" AFTER UPDATE ON "pratica" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:pratica')
        WHERE progecta_adesso() IS NULL AND (NEW."cliente_id" IS NOT OLD."cliente_id" OR NEW."oggetto" IS NOT OLD."oggetto" OR NEW."tipo" IS NOT OLD."tipo" OR NEW."origine" IS NOT OLD."origine" OR NEW."responsabile_id" IS NOT OLD."responsabile_id" OR NEW."fase" IS NOT OLD."fase" OR NEW."giro" IS NOT OLD."giro" OR NEW."esito" IS NOT OLD."esito" OR NEW."motivo_esito" IS NOT OLD."motivo_esito" OR NEW."palla" IS NOT OLD."palla" OR NEW."palla_a_id" IS NOT OLD."palla_a_id" OR NEW."palla_dal" IS NOT OLD."palla_dal" OR NEW."scadenza" IS NOT OLD."scadenza" OR NEW."creata_il" IS NOT OLD."creata_il" OR NEW."archiviata" IS NOT OLD."archiviata");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'cliente_id', CASE typeof(OLD."cliente_id") WHEN 'blob' THEN lower(hex(OLD."cliente_id")) ELSE CAST(OLD."cliente_id" AS TEXT) END, CASE typeof(NEW."cliente_id") WHEN 'blob' THEN lower(hex(NEW."cliente_id")) ELSE CAST(NEW."cliente_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."cliente_id" IS NOT OLD."cliente_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'oggetto', CASE typeof(OLD."oggetto") WHEN 'blob' THEN lower(hex(OLD."oggetto")) ELSE CAST(OLD."oggetto" AS TEXT) END, CASE typeof(NEW."oggetto") WHEN 'blob' THEN lower(hex(NEW."oggetto")) ELSE CAST(NEW."oggetto" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."oggetto" IS NOT OLD."oggetto";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'tipo', CASE typeof(OLD."tipo") WHEN 'blob' THEN lower(hex(OLD."tipo")) ELSE CAST(OLD."tipo" AS TEXT) END, CASE typeof(NEW."tipo") WHEN 'blob' THEN lower(hex(NEW."tipo")) ELSE CAST(NEW."tipo" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."tipo" IS NOT OLD."tipo";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'origine', CASE typeof(OLD."origine") WHEN 'blob' THEN lower(hex(OLD."origine")) ELSE CAST(OLD."origine" AS TEXT) END, CASE typeof(NEW."origine") WHEN 'blob' THEN lower(hex(NEW."origine")) ELSE CAST(NEW."origine" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."origine" IS NOT OLD."origine";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'responsabile_id', CASE typeof(OLD."responsabile_id") WHEN 'blob' THEN lower(hex(OLD."responsabile_id")) ELSE CAST(OLD."responsabile_id" AS TEXT) END, CASE typeof(NEW."responsabile_id") WHEN 'blob' THEN lower(hex(NEW."responsabile_id")) ELSE CAST(NEW."responsabile_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."responsabile_id" IS NOT OLD."responsabile_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'fase', CASE typeof(OLD."fase") WHEN 'blob' THEN lower(hex(OLD."fase")) ELSE CAST(OLD."fase" AS TEXT) END, CASE typeof(NEW."fase") WHEN 'blob' THEN lower(hex(NEW."fase")) ELSE CAST(NEW."fase" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."fase" IS NOT OLD."fase";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'giro', CASE typeof(OLD."giro") WHEN 'blob' THEN lower(hex(OLD."giro")) ELSE CAST(OLD."giro" AS TEXT) END, CASE typeof(NEW."giro") WHEN 'blob' THEN lower(hex(NEW."giro")) ELSE CAST(NEW."giro" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."giro" IS NOT OLD."giro";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'esito', CASE typeof(OLD."esito") WHEN 'blob' THEN lower(hex(OLD."esito")) ELSE CAST(OLD."esito" AS TEXT) END, CASE typeof(NEW."esito") WHEN 'blob' THEN lower(hex(NEW."esito")) ELSE CAST(NEW."esito" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."esito" IS NOT OLD."esito";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'motivo_esito', CASE typeof(OLD."motivo_esito") WHEN 'blob' THEN lower(hex(OLD."motivo_esito")) ELSE CAST(OLD."motivo_esito" AS TEXT) END, CASE typeof(NEW."motivo_esito") WHEN 'blob' THEN lower(hex(NEW."motivo_esito")) ELSE CAST(NEW."motivo_esito" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."motivo_esito" IS NOT OLD."motivo_esito";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'palla', CASE typeof(OLD."palla") WHEN 'blob' THEN lower(hex(OLD."palla")) ELSE CAST(OLD."palla" AS TEXT) END, CASE typeof(NEW."palla") WHEN 'blob' THEN lower(hex(NEW."palla")) ELSE CAST(NEW."palla" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."palla" IS NOT OLD."palla";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'palla_a_id', CASE typeof(OLD."palla_a_id") WHEN 'blob' THEN lower(hex(OLD."palla_a_id")) ELSE CAST(OLD."palla_a_id" AS TEXT) END, CASE typeof(NEW."palla_a_id") WHEN 'blob' THEN lower(hex(NEW."palla_a_id")) ELSE CAST(NEW."palla_a_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."palla_a_id" IS NOT OLD."palla_a_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'palla_dal', CASE typeof(OLD."palla_dal") WHEN 'blob' THEN lower(hex(OLD."palla_dal")) ELSE CAST(OLD."palla_dal" AS TEXT) END, CASE typeof(NEW."palla_dal") WHEN 'blob' THEN lower(hex(NEW."palla_dal")) ELSE CAST(NEW."palla_dal" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."palla_dal" IS NOT OLD."palla_dal";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'scadenza', CASE typeof(OLD."scadenza") WHEN 'blob' THEN lower(hex(OLD."scadenza")) ELSE CAST(OLD."scadenza" AS TEXT) END, CASE typeof(NEW."scadenza") WHEN 'blob' THEN lower(hex(NEW."scadenza")) ELSE CAST(NEW."scadenza" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."scadenza" IS NOT OLD."scadenza";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'creata_il', CASE typeof(OLD."creata_il") WHEN 'blob' THEN lower(hex(OLD."creata_il")) ELSE CAST(OLD."creata_il" AS TEXT) END, CASE typeof(NEW."creata_il") WHEN 'blob' THEN lower(hex(NEW."creata_il")) ELSE CAST(NEW."creata_il" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."creata_il" IS NOT OLD."creata_il";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'pratica', NEW."id", 'archiviata', CASE typeof(OLD."archiviata") WHEN 'blob' THEN lower(hex(OLD."archiviata")) ELSE CAST(OLD."archiviata" AS TEXT) END, CASE typeof(NEW."archiviata") WHEN 'blob' THEN lower(hex(NEW."archiviata")) ELSE CAST(NEW."archiviata" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."archiviata" IS NOT OLD."archiviata";
    END;

    CREATE TRIGGER "punto_aperto_storico_inserimento" BEFORE INSERT ON "punto_aperto" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.sostituzione_vietata:punto_aperto')
        WHERE EXISTS (SELECT 1 FROM "punto_aperto" WHERE "id" = NEW."id" OR rowid = NEW.rowid);
    END;
    CREATE TRIGGER "punto_aperto_storico_rowid" BEFORE UPDATE ON "punto_aperto" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:punto_aperto.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:punto_aperto.id') WHERE NEW."id" IS NOT OLD."id";
    END;
    CREATE TRIGGER "punto_aperto_storico" AFTER UPDATE ON "punto_aperto" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:punto_aperto')
        WHERE progecta_adesso() IS NULL AND (NEW."pratica_id" IS NOT OLD."pratica_id" OR NEW."direzione" IS NOT OLD."direzione" OR NEW."testo" IS NOT OLD."testo" OR NEW."assegnato_a_id" IS NOT OLD."assegnato_a_id" OR NEW."origine_evento_id" IS NOT OLD."origine_evento_id" OR NEW."scadenza" IS NOT OLD."scadenza" OR NEW."stato" IS NOT OLD."stato" OR NEW."chiuso_il" IS NOT OLD."chiuso_il" OR NEW."chiuso_da_evento_id" IS NOT OLD."chiuso_da_evento_id" OR NEW."motivo_chiusura" IS NOT OLD."motivo_chiusura");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'pratica_id', CASE typeof(OLD."pratica_id") WHEN 'blob' THEN lower(hex(OLD."pratica_id")) ELSE CAST(OLD."pratica_id" AS TEXT) END, CASE typeof(NEW."pratica_id") WHEN 'blob' THEN lower(hex(NEW."pratica_id")) ELSE CAST(NEW."pratica_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."pratica_id" IS NOT OLD."pratica_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'direzione', CASE typeof(OLD."direzione") WHEN 'blob' THEN lower(hex(OLD."direzione")) ELSE CAST(OLD."direzione" AS TEXT) END, CASE typeof(NEW."direzione") WHEN 'blob' THEN lower(hex(NEW."direzione")) ELSE CAST(NEW."direzione" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."direzione" IS NOT OLD."direzione";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'testo', CASE typeof(OLD."testo") WHEN 'blob' THEN lower(hex(OLD."testo")) ELSE CAST(OLD."testo" AS TEXT) END, CASE typeof(NEW."testo") WHEN 'blob' THEN lower(hex(NEW."testo")) ELSE CAST(NEW."testo" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."testo" IS NOT OLD."testo";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'assegnato_a_id', CASE typeof(OLD."assegnato_a_id") WHEN 'blob' THEN lower(hex(OLD."assegnato_a_id")) ELSE CAST(OLD."assegnato_a_id" AS TEXT) END, CASE typeof(NEW."assegnato_a_id") WHEN 'blob' THEN lower(hex(NEW."assegnato_a_id")) ELSE CAST(NEW."assegnato_a_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."assegnato_a_id" IS NOT OLD."assegnato_a_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'origine_evento_id', CASE typeof(OLD."origine_evento_id") WHEN 'blob' THEN lower(hex(OLD."origine_evento_id")) ELSE CAST(OLD."origine_evento_id" AS TEXT) END, CASE typeof(NEW."origine_evento_id") WHEN 'blob' THEN lower(hex(NEW."origine_evento_id")) ELSE CAST(NEW."origine_evento_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."origine_evento_id" IS NOT OLD."origine_evento_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'scadenza', CASE typeof(OLD."scadenza") WHEN 'blob' THEN lower(hex(OLD."scadenza")) ELSE CAST(OLD."scadenza" AS TEXT) END, CASE typeof(NEW."scadenza") WHEN 'blob' THEN lower(hex(NEW."scadenza")) ELSE CAST(NEW."scadenza" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."scadenza" IS NOT OLD."scadenza";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'stato', CASE typeof(OLD."stato") WHEN 'blob' THEN lower(hex(OLD."stato")) ELSE CAST(OLD."stato" AS TEXT) END, CASE typeof(NEW."stato") WHEN 'blob' THEN lower(hex(NEW."stato")) ELSE CAST(NEW."stato" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."stato" IS NOT OLD."stato";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'chiuso_il', CASE typeof(OLD."chiuso_il") WHEN 'blob' THEN lower(hex(OLD."chiuso_il")) ELSE CAST(OLD."chiuso_il" AS TEXT) END, CASE typeof(NEW."chiuso_il") WHEN 'blob' THEN lower(hex(NEW."chiuso_il")) ELSE CAST(NEW."chiuso_il" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."chiuso_il" IS NOT OLD."chiuso_il";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'chiuso_da_evento_id', CASE typeof(OLD."chiuso_da_evento_id") WHEN 'blob' THEN lower(hex(OLD."chiuso_da_evento_id")) ELSE CAST(OLD."chiuso_da_evento_id" AS TEXT) END, CASE typeof(NEW."chiuso_da_evento_id") WHEN 'blob' THEN lower(hex(NEW."chiuso_da_evento_id")) ELSE CAST(NEW."chiuso_da_evento_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."chiuso_da_evento_id" IS NOT OLD."chiuso_da_evento_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'punto_aperto', NEW."id", 'motivo_chiusura', CASE typeof(OLD."motivo_chiusura") WHEN 'blob' THEN lower(hex(OLD."motivo_chiusura")) ELSE CAST(OLD."motivo_chiusura" AS TEXT) END, CASE typeof(NEW."motivo_chiusura") WHEN 'blob' THEN lower(hex(NEW."motivo_chiusura")) ELSE CAST(NEW."motivo_chiusura" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."motivo_chiusura" IS NOT OLD."motivo_chiusura";
    END;

    CREATE TRIGGER "azienda_storico_inserimento" BEFORE INSERT ON "azienda" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.sostituzione_vietata:azienda')
        WHERE EXISTS (SELECT 1 FROM "azienda" WHERE "id" = NEW."id" OR rowid = NEW.rowid);
    END;
    CREATE TRIGGER "azienda_storico_rowid" BEFORE UPDATE ON "azienda" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:azienda.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:azienda.id') WHERE NEW."id" IS NOT OLD."id";
    END;
    CREATE TRIGGER "azienda_storico" AFTER UPDATE ON "azienda" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:azienda')
        WHERE progecta_adesso() IS NULL AND (NEW."ragione_sociale" IS NOT OLD."ragione_sociale" OR NEW."tipo" IS NOT OLD."tipo" OR NEW."città" IS NOT OLD."città" OR NEW."domini" IS NOT OLD."domini" OR NEW."nota" IS NOT OLD."nota");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'azienda', NEW."id", 'ragione_sociale', CASE typeof(OLD."ragione_sociale") WHEN 'blob' THEN lower(hex(OLD."ragione_sociale")) ELSE CAST(OLD."ragione_sociale" AS TEXT) END, CASE typeof(NEW."ragione_sociale") WHEN 'blob' THEN lower(hex(NEW."ragione_sociale")) ELSE CAST(NEW."ragione_sociale" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."ragione_sociale" IS NOT OLD."ragione_sociale";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'azienda', NEW."id", 'tipo', CASE typeof(OLD."tipo") WHEN 'blob' THEN lower(hex(OLD."tipo")) ELSE CAST(OLD."tipo" AS TEXT) END, CASE typeof(NEW."tipo") WHEN 'blob' THEN lower(hex(NEW."tipo")) ELSE CAST(NEW."tipo" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."tipo" IS NOT OLD."tipo";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'azienda', NEW."id", 'città', CASE typeof(OLD."città") WHEN 'blob' THEN lower(hex(OLD."città")) ELSE CAST(OLD."città" AS TEXT) END, CASE typeof(NEW."città") WHEN 'blob' THEN lower(hex(NEW."città")) ELSE CAST(NEW."città" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."città" IS NOT OLD."città";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'azienda', NEW."id", 'domini', CASE typeof(OLD."domini") WHEN 'blob' THEN lower(hex(OLD."domini")) ELSE CAST(OLD."domini" AS TEXT) END, CASE typeof(NEW."domini") WHEN 'blob' THEN lower(hex(NEW."domini")) ELSE CAST(NEW."domini" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."domini" IS NOT OLD."domini";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'azienda', NEW."id", 'nota', CASE typeof(OLD."nota") WHEN 'blob' THEN lower(hex(OLD."nota")) ELSE CAST(OLD."nota" AS TEXT) END, CASE typeof(NEW."nota") WHEN 'blob' THEN lower(hex(NEW."nota")) ELSE CAST(NEW."nota" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."nota" IS NOT OLD."nota";
    END;

    CREATE TRIGGER "contatto_storico_inserimento" BEFORE INSERT ON "contatto" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.sostituzione_vietata:contatto')
        WHERE EXISTS (SELECT 1 FROM "contatto" WHERE "id" = NEW."id" OR rowid = NEW.rowid);
    END;
    CREATE TRIGGER "contatto_storico_rowid" BEFORE UPDATE ON "contatto" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.immutabile:contatto.rowid') WHERE NEW.rowid IS NOT OLD.rowid;
      SELECT RAISE(ABORT, 'progecta.immutabile:contatto.id') WHERE NEW."id" IS NOT OLD."id";
    END;
    CREATE TRIGGER "contatto_storico" AFTER UPDATE ON "contatto" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:contatto')
        WHERE progecta_adesso() IS NULL AND (NEW."azienda_id" IS NOT OLD."azienda_id" OR NEW."nome" IS NOT OLD."nome" OR NEW."ruolo" IS NOT OLD."ruolo" OR NEW."tipo" IS NOT OLD."tipo" OR NEW."indirizzi" IS NOT OLD."indirizzi" OR NEW."telefoni" IS NOT OLD."telefoni");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'contatto', NEW."id", 'azienda_id', CASE typeof(OLD."azienda_id") WHEN 'blob' THEN lower(hex(OLD."azienda_id")) ELSE CAST(OLD."azienda_id" AS TEXT) END, CASE typeof(NEW."azienda_id") WHEN 'blob' THEN lower(hex(NEW."azienda_id")) ELSE CAST(NEW."azienda_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."azienda_id" IS NOT OLD."azienda_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'contatto', NEW."id", 'nome', CASE typeof(OLD."nome") WHEN 'blob' THEN lower(hex(OLD."nome")) ELSE CAST(OLD."nome" AS TEXT) END, CASE typeof(NEW."nome") WHEN 'blob' THEN lower(hex(NEW."nome")) ELSE CAST(NEW."nome" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."nome" IS NOT OLD."nome";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'contatto', NEW."id", 'ruolo', CASE typeof(OLD."ruolo") WHEN 'blob' THEN lower(hex(OLD."ruolo")) ELSE CAST(OLD."ruolo" AS TEXT) END, CASE typeof(NEW."ruolo") WHEN 'blob' THEN lower(hex(NEW."ruolo")) ELSE CAST(NEW."ruolo" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."ruolo" IS NOT OLD."ruolo";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'contatto', NEW."id", 'tipo', CASE typeof(OLD."tipo") WHEN 'blob' THEN lower(hex(OLD."tipo")) ELSE CAST(OLD."tipo" AS TEXT) END, CASE typeof(NEW."tipo") WHEN 'blob' THEN lower(hex(NEW."tipo")) ELSE CAST(NEW."tipo" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."tipo" IS NOT OLD."tipo";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'contatto', NEW."id", 'indirizzi', CASE typeof(OLD."indirizzi") WHEN 'blob' THEN lower(hex(OLD."indirizzi")) ELSE CAST(OLD."indirizzi" AS TEXT) END, CASE typeof(NEW."indirizzi") WHEN 'blob' THEN lower(hex(NEW."indirizzi")) ELSE CAST(NEW."indirizzi" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."indirizzi" IS NOT OLD."indirizzi";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'contatto', NEW."id", 'telefoni', CASE typeof(OLD."telefoni") WHEN 'blob' THEN lower(hex(OLD."telefoni")) ELSE CAST(OLD."telefoni" AS TEXT) END, CASE typeof(NEW."telefoni") WHEN 'blob' THEN lower(hex(NEW."telefoni")) ELSE CAST(NEW."telefoni" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."telefoni" IS NOT OLD."telefoni";
    END;

    CREATE TRIGGER "evento_storico" AFTER UPDATE ON "evento" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:evento')
        WHERE progecta_adesso() IS NULL AND (NEW."pratica_id" IS NOT OLD."pratica_id" OR NEW."tipo" IS NOT OLD."tipo");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'evento', NEW."id", 'pratica_id', CASE typeof(OLD."pratica_id") WHEN 'blob' THEN lower(hex(OLD."pratica_id")) ELSE CAST(OLD."pratica_id" AS TEXT) END, CASE typeof(NEW."pratica_id") WHEN 'blob' THEN lower(hex(NEW."pratica_id")) ELSE CAST(NEW."pratica_id" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."pratica_id" IS NOT OLD."pratica_id";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'evento', NEW."id", 'tipo', CASE typeof(OLD."tipo") WHEN 'blob' THEN lower(hex(OLD."tipo")) ELSE CAST(OLD."tipo" AS TEXT) END, CASE typeof(NEW."tipo") WHEN 'blob' THEN lower(hex(NEW."tipo")) ELSE CAST(NEW."tipo" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."tipo" IS NOT OLD."tipo";
    END;

    CREATE TRIGGER "annotazione_storico" AFTER UPDATE ON "annotazione" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:annotazione')
        WHERE progecta_adesso() IS NULL AND (NEW."pagina" IS NOT OLD."pagina" OR NEW."dati_penna" IS NOT OLD."dati_penna");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'annotazione', NEW."id", 'pagina', CASE typeof(OLD."pagina") WHEN 'blob' THEN lower(hex(OLD."pagina")) ELSE CAST(OLD."pagina" AS TEXT) END, CASE typeof(NEW."pagina") WHEN 'blob' THEN lower(hex(NEW."pagina")) ELSE CAST(NEW."pagina" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."pagina" IS NOT OLD."pagina";
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'annotazione', NEW."id", 'dati_penna', CASE typeof(OLD."dati_penna") WHEN 'blob' THEN lower(hex(OLD."dati_penna")) ELSE CAST(OLD."dati_penna" AS TEXT) END, CASE typeof(NEW."dati_penna") WHEN 'blob' THEN lower(hex(NEW."dati_penna")) ELSE CAST(NEW."dati_penna" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."dati_penna" IS NOT OLD."dati_penna";
    END;

    CREATE TRIGGER "messaggio_storico" AFTER UPDATE ON "messaggio" FOR EACH ROW BEGIN
      SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:messaggio')
        WHERE progecta_adesso() IS NULL AND (NEW."punto_taglio" IS NOT OLD."punto_taglio");
      INSERT INTO "storico_modifiche" ("id", "tabella", "riga_id", "campo", "valore_prima", "valore_dopo", "quando", "dispositivo")
        SELECT progecta_nuovo_id(), 'messaggio', NEW."id", 'punto_taglio', CASE typeof(OLD."punto_taglio") WHEN 'blob' THEN lower(hex(OLD."punto_taglio")) ELSE CAST(OLD."punto_taglio" AS TEXT) END, CASE typeof(NEW."punto_taglio") WHEN 'blob' THEN lower(hex(NEW."punto_taglio")) ELSE CAST(NEW."punto_taglio" AS TEXT) END,
          strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()
        WHERE NEW."punto_taglio" IS NOT OLD."punto_taglio";
    END;
    """
