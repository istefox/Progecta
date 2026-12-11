import Foundation

/// Fase axis of a Pratica: where the work stands (proposal §2.2, prompt §3).
///
/// The raw value is the phase number. The type imposes no order between phases: a Pratica may
/// move back to an earlier phase.
public enum Fase: Int, CaseIterable, Hashable, Sendable {
    case richiesta = 1
    case raccoltaDati = 2
    case analisi = 3
    case propostaTecnica = 4
    case affinamento = 5
    case offerta = 6
    case ordine = 7
    case produzioneEFornitura = 8
    case collaudoERelazione = 9
    case conclusa = 10

    /// Phase number, 1 to 10.
    public var numero: Int { rawValue }

    /// Exact name from proposal §2.2.
    public var nome: String {
        switch self {
        case .richiesta: "Richiesta"
        case .raccoltaDati: "Raccolta dati"
        case .analisi: "Analisi"
        case .propostaTecnica: "Proposta tecnica"
        case .affinamento: "Affinamento"
        case .offerta: "Offerta"
        case .ordine: "Ordine"
        case .produzioneEFornitura: "Produzione e fornitura"
        case .collaudoERelazione: "Collaudo e relazione"
        case .conclusa: "Conclusa"
        }
    }

    /// True for phases 4 and 5, which repeat and count their giri (proposal §2.2).
    public var siRipete: Bool {
        self == .propostaTecnica || self == .affinamento
    }
}

/// A Fase with its giro (columns `fase` and `giro` of `pratica`, proposal §12.1).
///
/// The giro exists only for phases 4 and 5, starts at 1 and defaults to 1. On the other eight
/// phases it is absent (`nil`), and an explicit giro is rejected.
public struct PosizioneFase: Hashable, Sendable, CustomStringConvertible {
    public let fase: Fase
    /// Giro of phases 4 and 5, `nil` for every other phase.
    public let giro: Int?

    /// Fails with `giroNonAmmesso` when a giro is given for a phase that does not repeat, and
    /// with `giroNonValido` when the giro of phase 4 or 5 is below 1.
    public init(fase: Fase, giro: Int? = nil) throws(ErroreDominio) {
        if fase.siRipete {
            let valore = giro ?? 1
            guard valore >= 1 else { throw .giroNonValido(valore) }
            self.giro = valore
        } else {
            if let giro { throw .giroNonAmmesso(fase: fase, giro: giro) }
            self.giro = nil
        }
        self.fase = fase
    }

    /// Descriptive text: "3 Analisi", "5 Affinamento · giro 2".
    ///
    /// The giro is shown from the second one on: a first giro reads "4 Proposta tecnica".
    public var testo: String {
        let base = "\(fase.numero) \(fase.nome)"
        if let giro, giro > 1 { return "\(base) · giro \(giro)" }
        return base
    }

    public var description: String { testo }
}
