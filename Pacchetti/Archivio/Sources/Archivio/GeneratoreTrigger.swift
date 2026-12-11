import Foundation

/// Builds the SQL of the immutability and history triggers from `RegoleImmutabili` and `RegoleStorico`.
///
/// A migration stores its SQL as frozen text (an applied migration never changes); this generator is
/// how that text is written. Migration 0004 is its output for the Step 1 tables, and a test fails if the
/// two differ. A later schema migration that adds an immutable table or a table with history declares
/// its columns in the two registries and writes `GeneratoreTrigger.immutabile` / `.storico` output
/// into its own SQL.
///
/// The triggers read four SQL functions registered by `ArchivioLocale`: `progecta_adesso()` (Julian day
/// of the current write, NULL outside one), `progecta_derivati()` (1 in a write of the import or
/// cleaning chain), `progecta_dispositivo()`, `progecta_nuovo_id()`.
public enum GeneratoreTrigger {
    /// Unique keys, besides `id`, that an insert must not replace.
    public static let chiaviUniche: [String: [String]] = [
        "allegato": ["sha256"],
        "messaggio": ["id_internet"],
    ]

    /// The three triggers of an immutable table: insert over an existing row, per-column update rules,
    /// delete. `colonne` in schema order; a column without a class is content (class A).
    public static func immutabile(
        tabella: String, colonne: [String], classi: [String: ClasseColonna], chiaviUniche: [String] = []
    ) -> String {
        var righe = ["CREATE TRIGGER \"\(tabella)_immutabile_inserimento\" BEFORE INSERT ON \"\(tabella)\" FOR EACH ROW BEGIN"]
        righe.append("  SELECT RAISE(ABORT, 'progecta.immutabile:\(tabella).id') WHERE EXISTS (SELECT 1 FROM \"\(tabella)\" WHERE \"id\" = NEW.\"id\");")
        righe.append("  SELECT RAISE(ABORT, 'progecta.immutabile:\(tabella).rowid') WHERE EXISTS (SELECT 1 FROM \"\(tabella)\" WHERE rowid = NEW.rowid);")
        for chiave in chiaviUniche {
            righe.append("  SELECT RAISE(ABORT, 'progecta.immutabile:\(tabella).\(chiave)') WHERE EXISTS (SELECT 1 FROM \"\(tabella)\" WHERE \"\(chiave)\" = NEW.\"\(chiave)\");")
        }
        righe.append("END;")
        righe.append("CREATE TRIGGER \"\(tabella)_immutabile_modifica\" BEFORE UPDATE ON \"\(tabella)\" FOR EACH ROW BEGIN")
        righe.append("  SELECT RAISE(ABORT, 'progecta.immutabile:\(tabella).rowid') WHERE NEW.rowid IS NOT OLD.rowid;")
        let derivati = "IFNULL(progecta_derivati(), 0) = 0"
        for colonna in colonne {
            let immutabile = "'progecta.immutabile:\(tabella).\(colonna)'"
            let riservato = "'progecta.derivato_riservato:\(tabella).\(colonna)'"
            let cambiato = "NEW.\"\(colonna)\" IS NOT OLD.\"\(colonna)\""
            switch classi[colonna] ?? .contenuto {
            case .contenuto:
                righe.append("  SELECT RAISE(ABORT, \(immutabile)) WHERE \(cambiato);")
            case .chiusura:
                righe.append("  SELECT RAISE(ABORT, \(immutabile)) WHERE OLD.\"\(colonna)\" IS NOT NULL AND \(cambiato);")
            case .stato:
                break
            case .derivato:
                righe.append("  SELECT RAISE(ABORT, \(riservato)) WHERE \(cambiato) AND \(derivati);")
            case .derivatoPerPosta:
                righe.append("  SELECT RAISE(ABORT, \(immutabile)) WHERE \(cambiato) AND OLD.\"tipo\" IS NOT 'posta';")
                righe.append("  SELECT RAISE(ABORT, \(riservato)) WHERE \(cambiato) AND \(derivati);")
            case .libera24Ore:
                righe.append("  SELECT RAISE(ABORT, \(immutabile)) WHERE \(cambiato)")
                righe.append("    AND NOT IFNULL(progecta_adesso() - julianday(OLD.\"creata_il\") >= 0")
                righe.append("      AND progecta_adesso() - julianday(OLD.\"creata_il\") < 1, 0);")
            }
        }
        righe.append("END;")
        righe.append("CREATE TRIGGER \"\(tabella)_immutabile_eliminazione\" BEFORE DELETE ON \"\(tabella)\" FOR EACH ROW BEGIN")
        righe.append("  SELECT RAISE(ABORT, 'progecta.eliminazione_vietata:\(tabella)');")
        righe.append("END;")
        return righe.joined(separator: "\n")
    }

    /// The history trigger of a table: one `storico_modifiche` row per changed column of `colonne`,
    /// refused outside a write of the archive. A mutable table (`immutabile` false) also gets the guards
    /// against REPLACE over an existing id or rowid and against a change of `id` or rowid.
    public static func storico(tabella: String, colonne: [String], immutabile: Bool) -> String {
        var righe: [String] = []
        if !immutabile {
            righe.append("CREATE TRIGGER \"\(tabella)_storico_inserimento\" BEFORE INSERT ON \"\(tabella)\" FOR EACH ROW BEGIN")
            righe.append("  SELECT RAISE(ABORT, 'progecta.sostituzione_vietata:\(tabella)')")
            righe.append("    WHERE EXISTS (SELECT 1 FROM \"\(tabella)\" WHERE \"id\" = NEW.\"id\" OR rowid = NEW.rowid);")
            righe.append("END;")
            righe.append("CREATE TRIGGER \"\(tabella)_storico_rowid\" BEFORE UPDATE ON \"\(tabella)\" FOR EACH ROW BEGIN")
            righe.append("  SELECT RAISE(ABORT, 'progecta.immutabile:\(tabella).rowid') WHERE NEW.rowid IS NOT OLD.rowid;")
            righe.append("  SELECT RAISE(ABORT, 'progecta.immutabile:\(tabella).id') WHERE NEW.\"id\" IS NOT OLD.\"id\";")
            righe.append("END;")
        }
        let cambiato = colonne.map { "NEW.\"\($0)\" IS NOT OLD.\"\($0)\"" }.joined(separator: " OR ")
        righe.append("CREATE TRIGGER \"\(tabella)_storico\" AFTER UPDATE ON \"\(tabella)\" FOR EACH ROW BEGIN")
        righe.append("  SELECT RAISE(ABORT, 'progecta.scrittura_senza_storico:\(tabella)')")
        righe.append("    WHERE progecta_adesso() IS NULL AND (\(cambiato));")
        for colonna in colonne {
            righe.append("  INSERT INTO \"storico_modifiche\" (\"id\", \"tabella\", \"riga_id\", \"campo\", \"valore_prima\", \"valore_dopo\", \"quando\", \"dispositivo\")")
            righe.append("    SELECT progecta_nuovo_id(), '\(tabella)', NEW.\"id\", '\(colonna)', \(testo("OLD", colonna)), \(testo("NEW", colonna)),")
            righe.append("      strftime('%Y-%m-%d %H:%M:%f', progecta_adesso()), progecta_dispositivo()")
            righe.append("    WHERE NEW.\"\(colonna)\" IS NOT OLD.\"\(colonna)\";")
        }
        righe.append("END;")
        return righe.joined(separator: "\n")
    }

    /// Immutable tables of Step 1, in the order of migration 0004.
    static let immutabiliFase1 = [
        "evento", "evento_persona", "allegato", "evento_allegato", "annotazione", "messaggio", "fase_storia",
        "palla_storia", "storico_modifiche",
    ]
    /// Tables with history of Step 1, in the order of migration 0004.
    static let storicoFase1 = ["pratica", "punto_aperto", "azienda", "contatto", "evento", "annotazione", "messaggio"]

    /// The SQL of migration 0004, from the registries and the columns of the schema of migrations
    /// 0001-0003 (`colonne` gives a table's columns in schema order).
    public static func fase1(colonne: (String) throws -> [String]) rethrows -> String {
        var blocchi: [String] = []
        for tabella in immutabiliFase1 {
            blocchi.append(immutabile(
                tabella: tabella, colonne: try colonne(tabella), classi: RegoleImmutabili.classi[tabella] ?? [:],
                chiaviUniche: chiaviUniche[tabella] ?? []))
        }
        for tabella in storicoFase1 {
            let registrate = try colonne(tabella).filter { RegoleStorico.registra(tabella: tabella, campo: $0) }
            blocchi.append(storico(
                tabella: tabella, colonne: registrate, immutabile: RegoleImmutabili.classi[tabella] != nil))
        }
        return blocchi.joined(separator: "\n\n")
    }

    /// A value as text for `storico_modifiche`: BLOBs as lowercase hex.
    private static func testo(_ riga: String, _ colonna: String) -> String {
        "CASE typeof(\(riga).\"\(colonna)\") WHEN 'blob' THEN lower(hex(\(riga).\"\(colonna)\")) ELSE CAST(\(riga).\"\(colonna)\" AS TEXT) END"
    }
}
