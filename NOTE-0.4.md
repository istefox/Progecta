# Note for ticket 0.4: Archivio schema and migrations of Step 1

Written 2026-12-11. Input for ticket 0.10 (end of Step 0 report).

## SQLiteData documentation read

All read on 2026-12-11 in the sources of SQLiteData 1.13.0 (commit `e72164ceb92a10b62407624c98e5bc2c47d8c0e1`)
and of its dependencies as resolved in `Pacchetti/Archivio/Package.resolved`.

| Source | Part read | Used for |
| --- | --- | --- |
| sqlite-data `Documentation.docc/Articles/PreparingDatabase.md` | whole | `DatabaseMigrator`, foreign keys, no `eraseDatabaseOnSchemaChange` |
| sqlite-data `Documentation.docc/Articles/CloudKitSync.md` | partial: lines 59–303, 440–530, 739–790 (preparing the schema, primary keys, unique constraints, foreign keys, reserved names, backwards compatible migrations, assets) | the `// IPOTESI:` constraints in `Migrazioni.swift` |
| sqlite-data `Sources/SQLiteData/CloudKit/SyncEngine.swift` | partial: `validateSchema` (about lines 2448–2560), `tablesByOrder` (about 2571–2625), failed records with foreign keys (about 1795–1850) | what the sync engine actually rejects: unique indexes other than the primary key, `ON DELETE` other than CASCADE / SET NULL / SET DEFAULT, foreign keys to non synchronised tables, cycles including self references |
| sqlite-data `Sources/SQLiteData/StructuredQueries+GRDB/QueryCursor.swift` | binding of values | `Date` and `UUID` storage |
| swift-structured-queries `Sources/StructuredQueriesCore/Documentation.docc/Articles/DefiningYourSchema.md` (about lines 100–262), `PrimaryKeyedTables.md` (lines 1–80) | schema definition, custom representations, primary keys | the `Riga*` row types |
| swift-structured-queries `StructuredQueriesCore/QueryBindable.swift`, `Internal/Date+ISO8601.swift`, `QueryRepresentable/RawRepresentable.swift`, `QueryRepresentable/Codable+JSON.swift`, `StructuredQueries/Macros.swift` | `@Table` / `@Column` signatures, date text format, JSON columns | enum columns by raw value, JSON array columns |
| GRDB.swift `GRDB/Core/Configuration.swift` | `foreignKeysEnabled` | foreign keys are on by default |

## Facts verified

- Dates are stored as TEXT `yyyy-MM-dd HH:mm:ss.SSS` in UTC, milliseconds kept. A test asserts the raw text
  and runs green with `TZ=America/Los_Angeles` too.
- UUIDs are stored as lowercase TEXT.
- Every column is NOT NULL in SQL exactly when its `Riga*` property is not optional (164 columns compared by script).

## Open hypotheses (to confirm in Step 4, sync)

- The two unique indexes required by ticket 0.4 (`messaggio.id_internet`, `allegato.sha256`) are rejected by
  `SyncEngine.validateSchema`. They live in their own migration (0002) and can be dropped by a later one.
- The column `città` (with the accent) has not been tried as a CloudKit field name.
- The primary key default suggested by CloudKitSync.md (`ON CONFLICT REPLACE DEFAULT (uuid())`) is not used:
  ids are always set by the app (v4, or v5 for derived ids).
