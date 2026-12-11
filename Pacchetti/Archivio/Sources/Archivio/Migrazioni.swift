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
