import Foundation
import SQLiteData

/// Where each table lives with respect to iCloud (proposal §12 introduction, prompt §7.1 rule 2).
///
/// No synchronisation runs in Step 0: this is the list a future `SyncEngine` will receive
/// (SQLiteData synchronises only the tables passed to it explicitly, CloudKitSync.md,
/// "Setting up a SyncEngine"). Local tables stay in the same archive and are left out of it.
public enum Schema {
    /// Synchronised tables ("sinc." in §12), with their row types.
    ///
    /// `messaggio` is "sinc. solo se agganciato" (§12.2): it belongs here, and the rule that
    /// keeps unattached messages local is Step 2's.
    public static let tabelleSincronizzabili: [any PrimaryKeyedTable.Type] = [
        RigaAzienda.self,
        RigaContatto.self,
        RigaPratica.self,
        RigaPraticaRiferimento.self,
        RigaPraticaPersona.self,
        RigaFaseStoria.self,
        RigaPallaStoria.self,
        RigaPuntoAperto.self,
        RigaStoricoModifiche.self,
        RigaEvento.self,
        RigaEventoPersona.self,
        RigaAllegato.self,
        RigaEventoAllegato.self,
        RigaAnnotazione.self,
        RigaMessaggio.self,
        RigaConversazione.self,
        RigaPostaRegola.self,
        RigaEtichetta.self,
        RigaEtichettaUso.self,
        RigaImpostazione.self,
    ]

    /// Device-only tables ("locale" in §12.2 and decision #17).
    public static let tabelleLocali: [any Table.Type] = [
        RigaPostaCandidata.self,
        RigaPostaStato.self,
        RigaImpostazioneLocale.self,
    ]

    /// Names of the synchronised tables.
    public static var nomiSincronizzabili: Set<String> {
        Set(tabelleSincronizzabili.map { $0.tableName })
    }

    /// Names of the local tables.
    public static var nomiLocali: Set<String> {
        Set(tabelleLocali.map { $0.tableName })
    }

    /// Opens (or creates) the archive at `percorso` and applies the migrations.
    /// Foreign keys are enforced (GRDB `Configuration.foreignKeysEnabled`, default true).
    ///
    /// The connection registers the SQL functions of the triggers with no write context: a change
    /// that needs "adesso" (history, `annotazione`) or the import chain (class D) is refused with an
    /// `ErroreArchivio`. Writes go through `ArchivioLocale`.
    public static func apriArchivio(percorso: String) throws -> DatabaseQueue {
        let archivio = try DatabaseQueue(path: percorso, configuration: ArchivioLocale.configurazioneSenzaContesto())
        try Migrazioni.applica(a: archivio)
        return archivio
    }

    /// In-memory archive with the migrations applied, for tests and previews. Same rules as
    /// `apriArchivio(percorso:)`.
    public static func archivioInMemoria() throws -> DatabaseQueue {
        let archivio = try DatabaseQueue(configuration: ArchivioLocale.configurazioneSenzaContesto())
        try Migrazioni.applica(a: archivio)
        return archivio
    }
}
