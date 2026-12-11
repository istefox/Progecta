import Foundation

/// Pratica: one customer case, from the first contact to its conclusion (v1 term, kept by
/// proposal §2.1). Fields follow table `pratica` of proposal §12.1.
///
/// The state has three independent axes (proposal §2.2): `fase` (with giro), `esito`, `palla`.
/// Value sets not fixed by the sources (`tipo`, `origine`) stay plain text for now.
/// Foreign keys towards tables outside the 22 glossary concepts (`azienda`, `contatto`) are
/// plain UUIDs.
public struct Pratica: Hashable, Sendable {
    public let id: Identificativo<Pratica>
    /// `cliente_id`, row of `azienda`.
    public var clienteId: UUID?
    public var oggetto: String
    public var tipo: String?
    public var origine: String?
    /// `responsabile_id`, row of `contatto`.
    public var responsabileId: UUID?
    /// Columns `fase` and `giro`.
    public var fase: PosizioneFase
    /// Columns `esito` and `motivo_esito`.
    public var esito: Esito
    /// Columns `palla` and `palla_dal`.
    public var palla: Palla
    /// `palla_a_id`: who holds the Palla when it is a Collega or a Fornitore. Its target table
    /// is still open (ticket 0.4).
    public var pallaAId: UUID?
    public var scadenza: Date?
    public let creataIl: Date
    public var archiviata: Bool

    public init(
        id: Identificativo<Pratica>,
        clienteId: UUID?,
        oggetto: String,
        tipo: String?,
        origine: String?,
        responsabileId: UUID?,
        fase: PosizioneFase,
        esito: Esito,
        palla: Palla,
        pallaAId: UUID?,
        scadenza: Date?,
        creataIl: Date,
        archiviata: Bool
    ) {
        self.id = id
        self.clienteId = clienteId
        self.oggetto = oggetto
        self.tipo = tipo
        self.origine = origine
        self.responsabileId = responsabileId
        self.fase = fase
        self.esito = esito
        self.palla = palla
        self.pallaAId = pallaAId
        self.scadenza = scadenza
        self.creataIl = creataIl
        self.archiviata = archiviata
    }
}
