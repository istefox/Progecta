import Foundation

/// Natura of a communicated number (proposal §2.3 rule 4, prompt §3).
///
/// Six values: the five of §2.3 rule 4 plus "Da offerta" for prices (prompt §3). Decision of
/// 2026-12-11 (team run, ticket 0.3): six natures.
public enum Natura: String, CaseIterable, Hashable, Sendable {
    case teorico = "Teorico"
    case daProva = "Da prova"
    case daCatalogo = "Da catalogo"
    case misurato = "Misurato"
    case stimato = "Stimato"
    case daOfferta = "Da offerta"

    /// Exact name from proposal §2.3 rule 4 and prompt §3.
    public var nome: String { rawValue }
}
