import Dominio
import Foundation
import SQLiteData

// Row types of proposal §12.1 (Pratica e stato). One struct per table, column names exactly as
// in §12 (prompt §2 rule 9). Values of `fase`, `esito`, `palla` are the Dominio enumerations of
// ticket 0.3, stored through their raw values.

/// Row of `pratica`.
///
/// The Collega or Fornitore name carried by `Dominio.Palla` is not a column of §12.1: the row
/// stores `palla_a_id`, whose target table (contatto or azienda) is still open, so it has no
/// foreign key.
@Table("pratica")
public struct RigaPratica: Hashable, Sendable {
    public let id: UUID
    @Column("cliente_id") public var clienteId: UUID?
    public var oggetto: String
    public var tipo: String?
    public var origine: String?
    @Column("responsabile_id") public var responsabileId: UUID?
    @Column(as: Fase.RawRepresentation.self) public var fase: Fase
    public var giro: Int?
    @Column(as: TipoEsito.RawRepresentation.self) public var esito: TipoEsito
    @Column("motivo_esito") public var motivoEsito: String?
    @Column(as: TipoPalla.RawRepresentation.self) public var palla: TipoPalla
    @Column("palla_a_id") public var pallaAId: UUID?
    @Column("palla_dal") public var pallaDal: Date
    public var scadenza: Date?
    @Column("creata_il") public var creataIl: Date
    public var archiviata: Bool = false
}

/// Row of `pratica_riferimento` (Dominio `Riferimento`).
@Table("pratica_riferimento")
public struct RigaPraticaRiferimento: Hashable, Sendable {
    public let id: UUID
    @Column("pratica_id") public var praticaId: UUID
    public var tipo: String
    public var valore: String
}

/// Row of `pratica_persona`. `id` is not in §12.1: SQLiteData needs one single primary key on
/// every synchronised table (see `Migrazioni`, IPOTESI).
@Table("pratica_persona")
public struct RigaPraticaPersona: Hashable, Sendable {
    public let id: UUID
    @Column("pratica_id") public var praticaId: UUID
    @Column("contatto_id") public var contattoId: UUID
    public var ruolo: String?
}

/// Row of `fase_storia`. Immutable after saving except `al` (decision #25, ticket 0.5).
@Table("fase_storia")
public struct RigaFaseStoria: Hashable, Sendable {
    public let id: UUID
    @Column("pratica_id") public var praticaId: UUID
    @Column(as: Fase.RawRepresentation.self) public var fase: Fase
    public var giro: Int?
    public var dal: Date
    public var al: Date?
    public var nota: String?
    @Column("evento_id") public var eventoId: UUID?
}

/// Row of `palla_storia`. Immutable after saving except `al` (decision #25, ticket 0.5).
@Table("palla_storia")
public struct RigaPallaStoria: Hashable, Sendable {
    public let id: UUID
    @Column("pratica_id") public var praticaId: UUID
    @Column(as: TipoPalla.RawRepresentation.self) public var palla: TipoPalla
    @Column("a_id") public var aId: UUID?
    public var dal: Date
    public var al: Date?
    public var motivo: String?
    @Column("evento_id") public var eventoId: UUID?
}

/// Row of `punto_aperto` (Dominio `PuntoAperto`).
@Table("punto_aperto")
public struct RigaPuntoAperto: Hashable, Sendable {
    public let id: UUID
    @Column("pratica_id") public var praticaId: UUID
    public var direzione: String
    public var testo: String
    @Column("assegnato_a_id") public var assegnatoAId: UUID?
    @Column("origine_evento_id") public var origineEventoId: UUID?
    public var scadenza: Date?
    public var stato: String
    @Column("chiuso_il") public var chiusoIl: Date?
    @Column("chiuso_da_evento_id") public var chiusoDaEventoId: UUID?
    @Column("motivo_chiusura") public var motivoChiusura: String?
}

/// Row of `storico_modifiche`. Immutable; written by ticket 0.5.
@Table("storico_modifiche")
public struct RigaStoricoModifiche: Hashable, Sendable {
    public let id: UUID
    public var tabella: String
    @Column("riga_id") public var rigaId: UUID
    public var campo: String
    @Column("valore_prima") public var valorePrima: String?
    @Column("valore_dopo") public var valoreDopo: String?
    public var quando: Date
    public var dispositivo: String
}
