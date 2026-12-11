import Foundation

/// Text that is never empty once trimmed of whitespace and newlines.
///
/// Used for every mandatory written reason ("motivo") and for the names carried by the Palla
/// axis. The stored value is the trimmed text.
public struct TestoNonVuoto: Hashable, Sendable, CustomStringConvertible {
    /// Trimmed, non-empty text.
    public let testo: String

    /// Fails with `ErroreDominio.testoVuoto` when the text is empty or only whitespace.
    public init(_ testo: String) throws(ErroreDominio) {
        let ripulito = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ripulito.isEmpty else { throw .testoVuoto }
        self.testo = ripulito
    }

    public var description: String { testo }
}

/// Typed validation errors of the domain types.
public enum ErroreDominio: Error, Hashable, Sendable {
    /// A text that must be written is empty or only whitespace.
    case testoVuoto
    /// Esito Persa or Annullata without a reason (proposal §2.2, prompt §3).
    case motivoMancante(TipoEsito)
    /// Palla Collega or Fornitore without a name (proposal §2.2).
    case nomeMancante(TipoPalla)
    /// Giro of phase 4 or 5 lower than 1.
    case giroNonValido(Int)
    /// Explicit giro on a phase that does not repeat (only phases 4 and 5 have a giro).
    case giroNonAmmesso(fase: Fase, giro: Int)
    /// Valore dichiarato without a natura (proposal §2.3 rule 4).
    case naturaMancante
}
