import Foundation

/// Evento: something that happened in a Pratica (v1 term, kept by proposal §2.1). Immutable
/// after saving (proposal §2.3 rule 1): a mistake is fixed with a Rettifica, a new Evento whose
/// `rettificaDiId` points to the wrong one (v1 §0.3). Fields follow table `evento` of proposal
/// §12.2.
///
/// `dataEvento` (when it happened), `creatoIl` (when it was recorded) and `dispositivo` stay
/// separate (prompt §7.1 rule 9). Value sets of `tipo`, `direzione`, `canale` are not fixed yet.
public struct Evento: Hashable, Sendable {
    public let id: Identificativo<Evento>
    public let praticaId: Identificativo<Pratica>?
    public let tipo: String
    public let dataEvento: Date
    public let creatoIl: Date
    public let dispositivo: String
    public let titolo: String
    public let testo: String?
    public let direzione: String?
    public let canale: String?
    /// Evento corrected by this one, when this Evento is a Rettifica.
    public let rettificaDiId: Identificativo<Evento>?

    public init(
        id: Identificativo<Evento>,
        praticaId: Identificativo<Pratica>?,
        tipo: String,
        dataEvento: Date,
        creatoIl: Date,
        dispositivo: String,
        titolo: String,
        testo: String?,
        direzione: String?,
        canale: String?,
        rettificaDiId: Identificativo<Evento>?
    ) {
        self.id = id
        self.praticaId = praticaId
        self.tipo = tipo
        self.dataEvento = dataEvento
        self.creatoIl = creatoIl
        self.dispositivo = dispositivo
        self.titolo = titolo
        self.testo = testo
        self.direzione = direzione
        self.canale = canale
        self.rettificaDiId = rettificaDiId
    }
}
