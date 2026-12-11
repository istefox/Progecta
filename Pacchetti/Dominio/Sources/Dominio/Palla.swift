import Foundation

/// Palla axis of a Pratica: who has to act next, and since when (proposal §2.2, prompt §3).
///
/// The "dal" date is mandatory for all five values, Nessuno included, and is always a
/// parameter: no hidden clock (prompt §6, architecture rule 1). Columns `palla`, `palla_a_id`,
/// `palla_dal` of `pratica`, proposal §12.1. The automatic proposal rules of §2.2 are out of
/// scope here (later steps).
public struct Palla: Hashable, Sendable {
    /// Who holds the Palla.
    public let destinatario: DestinatarioPalla
    /// Since when.
    public let dal: Date

    public init(destinatario: DestinatarioPalla, dal: Date) {
        self.destinatario = destinatario
        self.dal = dal
    }

    /// Builds a Palla from its flat form. Fails with `ErroreDominio.nomeMancante` when Collega
    /// or Fornitore has no name.
    public static func convalidata(_ tipo: TipoPalla, nome: String?, dal: Date) throws(ErroreDominio) -> Palla {
        Palla(destinatario: try DestinatarioPalla.convalidato(tipo, nome: nome), dal: dal)
    }

    /// Value without its name.
    public var tipo: TipoPalla { destinatario.tipo }

    /// Name, present only for Collega and Fornitore.
    public var nome: TestoNonVuoto? { destinatario.nome }
}

/// Who holds the Palla, without the date (proposal §2.2). Collega and Fornitore carry a name.
/// A Palla is always this value plus its "dal" date.
public enum DestinatarioPalla: Hashable, Sendable {
    case io
    case collega(nome: TestoNonVuoto)
    case cliente
    case fornitore(nome: TestoNonVuoto)
    case nessuno

    /// Fails with `ErroreDominio.nomeMancante` when Collega or Fornitore has no name, or only
    /// whitespace. A name given for the other values is ignored.
    public static func convalidato(_ tipo: TipoPalla, nome: String?) throws(ErroreDominio) -> DestinatarioPalla {
        switch tipo {
        case .io: return .io
        case .cliente: return .cliente
        case .nessuno: return .nessuno
        case .collega: return .collega(nome: try nomeObbligatorio(nome, per: tipo))
        case .fornitore: return .fornitore(nome: try nomeObbligatorio(nome, per: tipo))
        }
    }

    private static func nomeObbligatorio(_ nome: String?, per tipo: TipoPalla) throws(ErroreDominio) -> TestoNonVuoto {
        do {
            return try TestoNonVuoto(nome ?? "")
        } catch {
            throw .nomeMancante(tipo)
        }
    }

    /// Value without its name.
    public var tipo: TipoPalla {
        switch self {
        case .io: .io
        case .collega: .collega
        case .cliente: .cliente
        case .fornitore: .fornitore
        case .nessuno: .nessuno
        }
    }

    /// Name, present only for Collega and Fornitore.
    public var nome: TestoNonVuoto? {
        switch self {
        case .collega(let nome), .fornitore(let nome): nome
        case .io, .cliente, .nessuno: nil
        }
    }
}

/// The five Palla values without name and date (proposal §2.2).
public enum TipoPalla: String, CaseIterable, Hashable, Sendable {
    case io = "Io"
    case collega = "Collega"
    case cliente = "Cliente"
    case fornitore = "Fornitore"
    case nessuno = "Nessuno"

    /// Exact name from proposal §2.2.
    public var nome: String { rawValue }

    /// True for Collega and Fornitore.
    public var richiedeNome: Bool { self == .collega || self == .fornitore }
}
