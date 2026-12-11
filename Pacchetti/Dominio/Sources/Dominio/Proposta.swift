import Foundation

/// Output of every domain rule: a proposed change with its written reason (prompt §8,
/// proposal §2.3 rule 3).
///
/// A Proposta never carries an applied change: it only describes what a rule suggests. The
/// reason is never empty. Applying it is not part of this type.
public struct Proposta<Cambio: Sendable>: Sendable {
    /// The proposed change, not applied.
    public let cambio: Cambio
    /// Written reason, never empty.
    public let motivo: TestoNonVuoto

    public init(cambio: Cambio, motivo: TestoNonVuoto) {
        self.cambio = cambio
        self.motivo = motivo
    }

    /// Fails with `ErroreDominio.testoVuoto` when the reason is empty or only whitespace.
    public init(cambio: Cambio, motivo: String) throws(ErroreDominio) {
        self.init(cambio: cambio, motivo: try TestoNonVuoto(motivo))
    }
}

extension Proposta: Equatable where Cambio: Equatable {}
extension Proposta: Hashable where Cambio: Hashable {}

/// The two answers to a Proposta (proposal §2.3 rule 3): "Accetta" and "Correggi".
/// Values only, no application logic.
public enum RispostaAllaProposta: String, CaseIterable, Hashable, Sendable {
    case accetta = "Accetta"
    case correggi = "Correggi"

    /// Exact label from proposal §2.3 rule 3.
    public var nome: String { rawValue }
}
