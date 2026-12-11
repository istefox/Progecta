# Note for ticket 0.5: Archivio immutability, change history, file store by fingerprint

Written 2026-12-11. Input for ticket 0.10 (end of Step 0 report).

## Sources read

All read on 2026-12-11 in the sources of SQLiteData 1.13.0 as resolved in `Pacchetti/Archivio/Package.resolved`.

| Source | Part read | Used for |
| --- | --- | --- |
| sqlite-data `Documentation.docc/Articles/CloudKitSync.md` | section "Updating triggers to be compatible with synchronization" (about line 741) | triggers and the sync engine: what happens when the engine writes rows received from iCloud |
| sqlite-data `Sources/SQLiteData/CloudKit/SyncEngine.swift` | `sqlitedata_icloud_syncEngineIsSynchronizingChanges` (about line 977) | the function a trigger can call to skip rows written by the engine; not used yet |
| swift-structured-queries `ScalarDatabaseFunction` | protocol and `Database.add(function:)` | `progecta_adesso()`, the clock the 24 hour rule reads |
| decision #25 (ticket 0.5, PM comment of 10/12) | class table A/B/C/D | `RegoleImmutabili.classi` and migration 0004 |

## Design

- **Migration 0004 `immutabili_e_storico_fase_1`** (`Migrazioni.swift`): frozen output of `GeneratoreTrigger.fase1`: all
  rules live in triggers, so raw SQL and any other connection obey them. Refusals raise fixed messages that
  `ErroreArchivio` turns into typed errors (`immutabile`, `eliminazioneVietata`, `derivatoRiservato`,
  `scritturaSenzaStorico`, `sostituzioneVietata`).
  - Immutable tables, three triggers each (`<table>_immutabile_inserimento`, `_modifica`, `_eliminazione`):
    class A any change refused (`IS NOT`, the same value passes); class B written once from NULL; class C free
    and recorded; class D refused unless the write belongs to the import or cleaning chain;
    `evento.direzione` is D only on mail events (`tipo` = 'posta'), A otherwise; `annotazione.pagina` and
    `dati_penna` free for 24 hours from `creata_il`, each change recorded (#25 lists them as class C). DELETE always refused. BEFORE INSERT refuses an existing
    id, unique key (`messaggio.id_internet`, `allegato.sha256`) or rowid, BEFORE UPDATE a change of rowid:
    without it `INSERT OR REPLACE` would rewrite the row (SQLite fires delete triggers on REPLACE only with
    `recursive_triggers`).
  - History, `<table>_storico` AFTER UPDATE: one `storico_modifiche` row per changed column of `pratica`,
    `punto_aperto`, `azienda`, `contatto` (all but `id`) and per changed class C column (`evento.pratica_id`,
    `evento.tipo`, `messaggio.punto_taglio`, `annotazione.pagina`, `annotazione.dati_penna`), in the same statement and transaction, with `quando` and
    `dispositivo` of the write. Outside a write of `ArchivioLocale` the change is refused
    (`scritturaSenzaStorico`), indirect changes included (`ON DELETE SET NULL` on `evento.pratica_id`). The four
    mutable tables refuse REPLACE over an existing id or rowid and a change of `id` or rowid.
  - SQL functions read by the triggers, registered by `ArchivioLocale` (and by `Schema.apriArchivio` /
    `archivioInMemoria` with an empty context): `progecta_adesso()`, `progecta_derivati()`,
    `progecta_dispositivo()`, `progecta_nuovo_id()`. A bare connection that registers none of them fails on any
    statement that fires the triggers ("no such function"), so it cannot write around them either.
- **`RegoleImmutabili` / `RegoleStorico`** (`RegoleImmutabili.swift`): the class of every column and the
  columns with history. **`GeneratoreTrigger`** (`GeneratoreTrigger.swift`) builds the triggers from them
  (`immutabile`, `storico`, `fase1`); a test fails if migration 0004 differs from its output, another if a
  column of the schema has no class. A later schema migration declares its tables in the registries and
  freezes the generator's output in its own SQL.
- **`ArchivioLocale`** (`ArchivioLocale.swift`): `aggiorna(_:adesso:)` is the ordinary write path (the user's
  changes); `aggiornaDerivati(_:adesso:)` is reserved to the import and cleaning chain (class D, no history).
  Both set "adesso" for the duration of one write and return the history rows the triggers wrote.
- **Rettifica**: a new `evento` with `rettifica_di_id`; the original stays as it was. "Rettificato" is computed
  (`EXISTS ... rettifica_di_id = id`), never stored.
- **`DepositoAllegati`** (`DepositoAllegati.swift`): root passed as a parameter, files under
  `Allegati/<2 hex>/<62 hex>`. The source is copied to a temporary file while SHA-256 is computed in 1 MiB
  blocks (CryptoKit), then moved into place only if no file has that name; an existing file is never rewritten.
  One `allegato` row per fingerprint, id = `IdentificativiDerivati.allegato(sha256:)`. Same name with a different
  fingerprint returns the warning "stesso nome, contenuto diverso" with the ids of the other rows.
- No function deletes a row or a file.

## Facts verified

- `swift test` (Pacchetti/Archivio): 55 tests in 7 suites green (a parameterised test counts once); the immutability test is parameterised over the
  nine tables and tries every class A column with a different value and with NULL, plus DELETE.
- Deleting a `pratica` that has `fase_storia` rows, or a `contatto` used in `evento_persona`, is refused: the
  `ON DELETE CASCADE` reaches the delete triggers.
- `storico_modifiche` keeps JSON columns (`domini`, `indirizzi`, ...) as the text SQLiteData stores, formatting
  included (pretty printed on several lines).

## Open hypotheses (`// IPOTESI:` in the code)

1. Upsert on an existing immutable row is refused. The sync engine (Step 4) may write received rows with an upsert:
   to check, and if needed guard the triggers with `sqlitedata_icloud_syncEngineIsSynchronizingChanges()`.
2. Triggers and sync in general: rows received from another device that legitimately change a class B/C/D column
   pass; a class A difference received from iCloud would be refused. To confirm in Step 4 (#9 P4).
3. `annotazione.id`, `allegato_id`, `creata_il` are class A; the 24 hour window is `[creata_il, creata_il + 24h)`.
   A clock before `creata_il` refuses the change.
4. `messaggio.id_graph`, `conversazione_id`, `collegamento_web` are class A (not named in decision #25).
5. A "mail event" (#25: `direzione` derived for mail events) is an `evento` whose stored `tipo` is 'posta'.
6. History is kept for `azienda` and `contatto` too (the ticket names pratica and punto_aperto; the PM assignment
   names all four), for every column except `id`.
7. BLOB values are written in `storico_modifiche` as lowercase hex.
8. Temporary files of the store go in `Allegati/.in-corso/` (same volume, so the move is atomic).
9. When the same content arrives with a different name, the row keeps the first name; the new name is not stored.
10. A change made outside `ArchivioLocale` (raw SQL, `Schema` connections) to a column with history is refused, not
    recorded: without a write context there is no "adesso". Deleting a row of a mutable table writes no history
    (no deletion function exists yet; deletion is Step 2's).
11. Class D is told apart from user writes by the write path: `aggiornaDerivati` is public API, reserved by
    convention to the import and cleaning chain (Step 2 `Importazione`).
12. Class C columns have no transition rules (any value to any value).
13. Rows written by the SyncEngine (Step 4) pass the same triggers: a change received from iCloud needs a write
    context and would be recorded a second time on this device. To decide in #9 P4, probably by skipping the
    engine's writes with `sqlitedata_icloud_syncEngineIsSynchronizingChanges()`.
14. An existing `pratica`, `punto_aperto`, `azienda` or `contatto` cannot be upserted (`ON CONFLICT DO UPDATE`):
    BEFORE INSERT refuses the existing id. Changes go through `aggiorna`.

## Not done here

- No user interface (ticket says none).
- No new columns (`assente_dal`, `audio_eliminato_il` belong to later steps).
