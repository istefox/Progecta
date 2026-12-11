import Foundation
import SQLiteData

/// The local archive: one SQLite file with the migrations applied, and its write paths
/// (proposal §2.3 rules 1 and 2, prompt §7.1 rules 3 and 4).
///
/// The rules do not depend on this type: the triggers of migration 0004 refuse a forbidden change
/// and write `storico_modifiche` on any connection. This type gives the triggers what they read
/// through SQL functions registered on its connections: the "adesso" of a write as a parameter
/// (never the hidden clock), the device name, and whether the write belongs to the import or
/// cleaning chain. A change of a table with history made outside `aggiorna` / `aggiornaDerivati`
/// (for example raw SQL on `coda`) is refused, because nothing could say when and where it happened.
///
/// No definitive deletion is offered (prompt §7.1 rule 5): the full rule (24 hours, not linked,
/// Cestino for 30 days) is Step 2's.
public final class ArchivioLocale: Sendable {
    /// The database. Writes through it still pass the triggers of migration 0004.
    public let coda: DatabaseQueue
    /// Device written in `storico_modifiche.dispositivo` (prompt §7.1 rule 9).
    public let dispositivo: String
    private let contesto: ContestoScrittura

    /// Opens (or creates) the archive at `percorso`, or an in-memory archive when `percorso` is nil,
    /// and applies the migrations.
    public init(percorso: String?, dispositivo: String) throws {
        let contesto = ContestoScrittura()
        let configurazione = Self.configurazione(contesto: contesto, dispositivo: dispositivo)
        if let percorso {
            coda = try DatabaseQueue(path: percorso, configuration: configurazione)
        } else {
            coda = try DatabaseQueue(configuration: configurazione)
        }
        try Migrazioni.applica(a: coda)
        self.contesto = contesto
        self.dispositivo = dispositivo
    }

    /// Connection settings that register the SQL functions read by the triggers of migration 0004.
    static func configurazione(contesto: ContestoScrittura, dispositivo: String) -> Configuration {
        var configurazione = Configuration()
        configurazione.prepareDatabase { db in
            db.add(function: FunzioneAdesso(contesto: contesto))
            db.add(function: FunzioneDerivati(contesto: contesto))
            db.add(function: FunzioneDispositivo(dispositivo: dispositivo))
            db.add(function: FunzioneNuovoId())
        }
        return configurazione
    }

    /// The same functions with a context that is never set: no "adesso", no import chain.
    static func configurazioneSenzaContesto() -> Configuration {
        configurazione(contesto: ContestoScrittura(), dispositivo: "")
    }

    /// Read-only access.
    public func leggi<T>(_ blocco: (Database) throws -> T) throws -> T {
        try coda.read(blocco)
    }

    /// Inserts a new row. On an immutable table an id already present is refused
    /// (`ErroreArchivio.immutabile(tabella:campo: "id")`), on a table with history
    /// (`ErroreArchivio.sostituzioneVietata`).
    public func inserisci<T: Table>(_ riga: T) throws where T.QueryOutput == T {
        try ErroreArchivio.traduci {
            try coda.write { db in try T.insert { riga }.execute(db) }
        }
    }

    /// Writes `riga` over the stored row with the same id, at `adesso`: the ordinary write path
    /// (the user's changes).
    ///
    /// The triggers write one `storico_modifiche` row for each changed column that keeps history,
    /// with the value before and after as stored, `quando` = `adesso` (UTC) and this archive's
    /// device, in the same transaction. A column whose value does not change writes nothing. If
    /// anything fails, nothing is written.
    ///
    /// On an immutable table the triggers refuse a class A column, a class B column already set
    /// (`ErroreArchivio.immutabile`) and any class D column (`ErroreArchivio.derivatoRiservato`).
    /// `adesso` is also the time against which the 24 hours of `annotazione` are measured.
    ///
    /// - Returns: the history rows written.
    @discardableResult
    public func aggiorna<T: PrimaryKeyedTable & Identifiable>(_ riga: T, adesso: Date) throws -> [RigaStoricoModifiche]
    where T.ID == UUID {
        try scrivi(riga, adesso: adesso, derivati: false)
    }

    /// Writes `riga` for the import or cleaning chain (#25 class D): derived columns such as
    /// `allegato.pagine` or `messaggio.testo_nuovo` may be filled or regenerated here, without
    /// history. Every other rule is the same as `aggiorna`. Not for the user's changes.
    @discardableResult
    public func aggiornaDerivati<T: PrimaryKeyedTable & Identifiable>(_ riga: T, adesso: Date) throws
        -> [RigaStoricoModifiche] where T.ID == UUID
    {
        try scrivi(riga, adesso: adesso, derivati: true)
    }

    private func scrivi<T: PrimaryKeyedTable & Identifiable>(_ riga: T, adesso: Date, derivati: Bool) throws
        -> [RigaStoricoModifiche] where T.ID == UUID
    {
        let tabella = T.tableName
        let id = riga.id
        return try ErroreArchivio.traduci {
            try coda.write { db in
                contesto.imposta(adesso: adesso, derivati: derivati)
                defer { contesto.imposta(adesso: nil, derivati: false) }

                let ultima = try Int.fetchOne(db, sql: "SELECT IFNULL(MAX(rowid), 0) FROM storico_modifiche") ?? 0
                try T.update(riga).execute(db)
                guard db.changesCount > 0 else {
                    throw ErroreArchivio.rigaInesistente(tabella: tabella, id: id)
                }
                let nuove = try String.fetchAll(
                    db, sql: "SELECT id FROM storico_modifiche WHERE rowid > ? ORDER BY rowid", arguments: [ultima])
                    .compactMap(UUID.init(uuidString:))
                return try RigaStoricoModifiche.where { $0.id.in(nuove) }.fetchAll(db)
                    .sorted { (nuove.firstIndex(of: $0.id) ?? 0) < (nuove.firstIndex(of: $1.id) ?? 0) }
            }
        }
    }

    /// The stored values of one row as text, in the order of `colonne`, NULL as nil: dates as their
    /// UTC text, JSON arrays as their text, numbers in decimal. Nil when the row does not exist.
    ///
    /// IPOTESI: a BLOB (none is recorded in Step 1) is written as lowercase hexadecimal.
    static func valoriGrezzi(_ db: Database, tabella: String, colonne: [String], id: UUID) throws -> [String?]? {
        let espressioni = colonne.map { colonna in
            let nome = "\"" + colonna.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            return "CASE typeof(\(nome)) WHEN 'blob' THEN lower(hex(\(nome))) ELSE CAST(\(nome) AS TEXT) END"
        }
        let sql = "SELECT json_array(\(espressioni.joined(separator: ", "))) FROM \"\(tabella)\" WHERE \"id\" = ?"
        guard let json = try String.fetchOne(db, sql: sql, arguments: [id.uuidString.lowercased()]) else {
            return nil
        }
        return try JSONDecoder().decode([String?].self, from: Data(json.utf8))
    }
}

/// "Adesso" of the write in progress and its kind, read by the SQL functions of the triggers.
///
/// Set and cleared inside the write closure: `DatabaseQueue` runs one write at a time, so the values
/// belong to that write only.
final class ContestoScrittura: @unchecked Sendable {
    private let lock = NSLock()
    private var adesso: Date?
    private var derivati = false

    func imposta(adesso data: Date?, derivati: Bool) {
        lock.withLock {
            adesso = data
            self.derivati = derivati
        }
    }

    /// Julian day of "adesso", the unit of SQLite `julianday()`. NULL when no write set it.
    var adessoGiuliano: Double? {
        lock.withLock { adesso.map { $0.timeIntervalSince1970 / 86_400 + 2_440_587.5 } }
    }

    /// Whether the write in progress belongs to the import or cleaning chain.
    var scritturaDerivati: Bool {
        lock.withLock { adesso != nil && derivati }
    }
}

/// SQL function `progecta_adesso()`: "adesso" of the write in progress as a Julian day, NULL outside.
///
/// Written by hand rather than with the `@DatabaseFunction` macro because it reads the context of
/// one archive, not a global value.
struct FunzioneAdesso: ScalarDatabaseFunction {
    typealias Input = ()
    typealias Output = Double?

    let contesto: ContestoScrittura
    var name: String { "progecta_adesso" }
    var argumentCount: Int? { 0 }
    var isDeterministic: Bool { false }

    func invoke(_ decoder: inout some QueryDecoder) throws -> QueryBinding {
        contesto.adessoGiuliano.map { .double($0) } ?? .null
    }
}

/// SQL function `progecta_derivati()`: 1 inside a write of the import or cleaning chain, else 0.
struct FunzioneDerivati: ScalarDatabaseFunction {
    typealias Input = ()
    typealias Output = Int

    let contesto: ContestoScrittura
    var name: String { "progecta_derivati" }
    var argumentCount: Int? { 0 }
    var isDeterministic: Bool { false }

    func invoke(_ decoder: inout some QueryDecoder) throws -> QueryBinding {
        .int(contesto.scritturaDerivati ? 1 : 0)
    }
}

/// SQL function `progecta_dispositivo()`: the device of this archive, for `storico_modifiche`.
struct FunzioneDispositivo: ScalarDatabaseFunction {
    typealias Input = ()
    typealias Output = String

    let dispositivo: String
    var name: String { "progecta_dispositivo" }
    var argumentCount: Int? { 0 }
    var isDeterministic: Bool { false }

    func invoke(_ decoder: inout some QueryDecoder) throws -> QueryBinding {
        .text(dispositivo)
    }
}

/// SQL function `progecta_nuovo_id()`: a new random UUID, lowercase text like every id of the archive.
struct FunzioneNuovoId: ScalarDatabaseFunction {
    typealias Input = ()
    typealias Output = String

    var name: String { "progecta_nuovo_id" }
    var argumentCount: Int? { 0 }
    var isDeterministic: Bool { false }

    func invoke(_ decoder: inout some QueryDecoder) throws -> QueryBinding {
        .text(UUID().uuidString.lowercased())
    }
}
