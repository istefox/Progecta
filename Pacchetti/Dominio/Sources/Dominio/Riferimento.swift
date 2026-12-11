import Foundation

/// Riferimento: a code that identifies the Pratica in a system or with someone (proposal
/// §2.1), for example the Pratica number, the hub offer number, the customer job number or the
/// customer drawing code. Fields follow table `pratica_riferimento` of proposal §12.1.
public struct Riferimento: Hashable, Sendable {
    public let id: Identificativo<Riferimento>
    public let praticaId: Identificativo<Pratica>
    /// Kind of code. The sources list examples, not a closed set: plain text for now.
    public var tipo: String
    public var valore: String

    public init(id: Identificativo<Riferimento>, praticaId: Identificativo<Pratica>, tipo: String, valore: String) {
        self.id = id
        self.praticaId = praticaId
        self.tipo = tipo
        self.valore = valore
    }
}
