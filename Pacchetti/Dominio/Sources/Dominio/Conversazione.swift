import Foundation

/// Conversazione: chain of Messaggi with the same subject and the same origin (proposal
/// §2.1). Fields follow table `conversazione` of proposal §12.2.
public struct Conversazione: Hashable, Sendable {
    public let id: Identificativo<Conversazione>
    public let idGraph: String?
    public var praticaId: Identificativo<Pratica>?
    public var oggettoNormalizzato: String
    public var primoIl: Date?
    public var ultimoIl: Date?

    public init(
        id: Identificativo<Conversazione>,
        idGraph: String?,
        praticaId: Identificativo<Pratica>?,
        oggettoNormalizzato: String,
        primoIl: Date?,
        ultimoIl: Date?
    ) {
        self.id = id
        self.idGraph = idGraph
        self.praticaId = praticaId
        self.oggettoNormalizzato = oggettoNormalizzato
        self.primoIl = primoIl
        self.ultimoIl = ultimoIl
    }
}
