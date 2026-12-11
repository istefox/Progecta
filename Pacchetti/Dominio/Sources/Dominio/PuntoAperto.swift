import Foundation

/// Punto aperto: something someone owes someone else (proposal §2.1). Editable with history
/// (proposal §2.3 rule 2). Fields follow table `punto_aperto` of proposal §12.1.
///
/// `direzione` values in proposal §6.3: Chiesto dal cliente · Promesso da me · Chiesto al
/// cliente · Chiesto al fornitore · Interno. `direzione` and `stato` stay plain text until the
/// step that writes the Punti aperti rules.
public struct PuntoAperto: Hashable, Sendable {
    public let id: Identificativo<PuntoAperto>
    public let praticaId: Identificativo<Pratica>
    public var direzione: String
    public var testo: String
    /// `assegnato_a_id`, row of `contatto`.
    public var assegnatoAId: UUID?
    public var origineEventoId: Identificativo<Evento>?
    public var scadenza: Date?
    public var stato: String
    public var chiusoIl: Date?
    public var chiusoDaEventoId: Identificativo<Evento>?
    public var motivoChiusura: String?

    public init(
        id: Identificativo<PuntoAperto>,
        praticaId: Identificativo<Pratica>,
        direzione: String,
        testo: String,
        assegnatoAId: UUID?,
        origineEventoId: Identificativo<Evento>?,
        scadenza: Date?,
        stato: String,
        chiusoIl: Date?,
        chiusoDaEventoId: Identificativo<Evento>?,
        motivoChiusura: String?
    ) {
        self.id = id
        self.praticaId = praticaId
        self.direzione = direzione
        self.testo = testo
        self.assegnatoAId = assegnatoAId
        self.origineEventoId = origineEventoId
        self.scadenza = scadenza
        self.stato = stato
        self.chiusoIl = chiusoIl
        self.chiusoDaEventoId = chiusoDaEventoId
        self.motivoChiusura = motivoChiusura
    }
}
