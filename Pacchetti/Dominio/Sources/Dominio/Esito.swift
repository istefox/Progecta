import Foundation

/// Esito axis of a Pratica (proposal §2.2, prompt §3).
///
/// Persa and Annullata carry a mandatory written reason, so they cannot be built without one.
/// Decision of 2026-12-11 (team run, ticket 0.3): the reason is mandatory for both, as in
/// prompt §3.
public enum Esito: Hashable, Sendable {
    case aperta
    case sospesa
    case vinta
    case persa(motivo: TestoNonVuoto)
    case annullata(motivo: TestoNonVuoto)

    /// Builds an Esito from its flat form (columns `esito` and `motivo_esito`, proposal §12.1).
    ///
    /// Fails with `ErroreDominio.motivoMancante` when Persa or Annullata has no reason, or only
    /// whitespace. A reason given for the other values is ignored.
    public static func convalidato(_ tipo: TipoEsito, motivo: String?) throws(ErroreDominio) -> Esito {
        switch tipo {
        case .aperta: return .aperta
        case .sospesa: return .sospesa
        case .vinta: return .vinta
        case .persa: return .persa(motivo: try motivoObbligatorio(motivo, per: tipo))
        case .annullata: return .annullata(motivo: try motivoObbligatorio(motivo, per: tipo))
        }
    }

    private static func motivoObbligatorio(_ motivo: String?, per tipo: TipoEsito) throws(ErroreDominio) -> TestoNonVuoto {
        do {
            return try TestoNonVuoto(motivo ?? "")
        } catch {
            throw .motivoMancante(tipo)
        }
    }

    /// Value without its reason.
    public var tipo: TipoEsito {
        switch self {
        case .aperta: .aperta
        case .sospesa: .sospesa
        case .vinta: .vinta
        case .persa: .persa
        case .annullata: .annullata
        }
    }

    /// Reason, present only for Persa and Annullata.
    public var motivo: TestoNonVuoto? {
        switch self {
        case .persa(let motivo), .annullata(let motivo): motivo
        case .aperta, .sospesa, .vinta: nil
        }
    }
}

/// The five Esito values without their reason (proposal §2.2).
public enum TipoEsito: String, CaseIterable, Hashable, Sendable {
    case aperta = "Aperta"
    case sospesa = "Sospesa"
    case vinta = "Vinta"
    case persa = "Persa"
    case annullata = "Annullata"

    /// Exact name from proposal §2.2.
    public var nome: String { rawValue }

    /// True for Persa and Annullata.
    public var richiedeMotivo: Bool { self == .persa || self == .annullata }
}
