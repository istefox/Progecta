import Foundation
import SQLiteData

// Row types of proposal §12.5 needed in Step 1, plus the tables of decision #17
// (docs/risposte-domande-aperte.md). Column names exactly as in the sources.

/// Row of `azienda`. `tipo`: cliente, fornitore, Vibrofer (§12.5). `domini` is a JSON array.
@Table("azienda")
public struct RigaAzienda: Hashable, Sendable {
    public let id: UUID
    @Column("ragione_sociale") public var ragioneSociale: String
    public var tipo: String
    @Column("città") public var citta: String?
    @Column(as: [String].JSONRepresentation.self) public var domini: [String]
    public var nota: String?
}

/// Row of `contatto`. `indirizzi` and `telefoni` are JSON arrays.
@Table("contatto")
public struct RigaContatto: Hashable, Sendable {
    public let id: UUID
    @Column("azienda_id") public var aziendaId: UUID?
    public var nome: String
    public var ruolo: String?
    public var tipo: String?
    @Column(as: [String].JSONRepresentation.self) public var indirizzi: [String]
    @Column(as: [String].JSONRepresentation.self) public var telefoni: [String]
}

/// Row of `etichetta` (decision #17). `id` = `IdentificativiDerivati.etichetta(nome:)`.
@Table("etichetta")
public struct RigaEtichetta: Hashable, Sendable {
    public let id: UUID
    public var nome: String
    @Column("esclusa_da_assistente") public var esclusaDaAssistente: Bool = false
    public var archiviata: Bool = false
    @Column("creata_il") public var creataIl: Date
}

/// Row of `etichetta_uso` (decision #17): links a label to a row of any table.
@Table("etichetta_uso")
public struct RigaEtichettaUso: Hashable, Sendable {
    public let id: UUID
    @Column("etichetta_id") public var etichettaId: UUID
    public var tabella: String
    @Column("riga_id") public var rigaId: UUID
    @Column("creata_il") public var creataIl: Date
}

/// Row of `impostazione` (decision #17). `id` = `IdentificativiDerivati.impostazione(chiave:)`,
/// `valore` is JSON text.
@Table("impostazione")
public struct RigaImpostazione: Hashable, Sendable {
    public let id: UUID
    public var chiave: String
    public var valore: String
    @Column("aggiornata_il") public var aggiornataIl: Date
    public var dispositivo: String
}

/// Row of `impostazione_locale` (decision #17). Local: never synchronised.
@Table("impostazione_locale")
public struct RigaImpostazioneLocale: Hashable, Sendable {
    @Column(primaryKey: true) public let chiave: String
    public var valore: String
    @Column("aggiornata_il") public var aggiornataIl: Date
}
