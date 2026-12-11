import Foundation
import SQLiteData

/// Typed errors of the archive.
public enum ErroreArchivio: Error, Equatable, Sendable {
    /// The archive refused to change `campo` of an immutable row of `tabella`.
    case immutabile(tabella: String, campo: String)
    /// The archive refused to delete a row of `tabella`.
    case eliminazioneVietata(tabella: String)
    /// No row of `tabella` has this id.
    case rigaInesistente(tabella: String, id: UUID)
    /// A derived (class D) column may be written only by the import or cleaning chain
    /// (`ArchivioLocale.aggiornaDerivati`).
    case derivatoRiservato(tabella: String, campo: String)
    /// A change of a table with history was attempted outside a write of `ArchivioLocale`, where it
    /// could not be recorded.
    case scritturaSenzaStorico(tabella: String)
    /// An insert would have replaced an existing row of a table with history.
    case sostituzioneVietata(tabella: String)

    private static let prefissoImmutabile = "progecta.immutabile:"
    private static let prefissoEliminazione = "progecta.eliminazione_vietata:"
    private static let prefissoDerivato = "progecta.derivato_riservato:"
    private static let prefissoSenzaStorico = "progecta.scrittura_senza_storico:"
    private static let prefissoSostituzione = "progecta.sostituzione_vietata:"

    /// Splits `<tabella>.<campo>`.
    private static func tabellaCampo(_ testo: Substring) -> (String, String)? {
        guard let punto = testo.firstIndex(of: ".") else { return nil }
        return (String(testo[..<punto]), String(testo[testo.index(after: punto)...]))
    }

    /// Reads the fixed message raised by a trigger of migration 0004. `nil` for any other error.
    public init?(_ errore: any Error) {
        if let proprio = errore as? ErroreArchivio {
            self = proprio
            return
        }
        guard let errore = errore as? DatabaseError, let messaggio = errore.message else { return nil }
        if messaggio.hasPrefix(Self.prefissoImmutabile) {
            guard let (tabella, campo) = Self.tabellaCampo(messaggio.dropFirst(Self.prefissoImmutabile.count))
            else { return nil }
            self = .immutabile(tabella: tabella, campo: campo)
        } else if messaggio.hasPrefix(Self.prefissoDerivato) {
            guard let (tabella, campo) = Self.tabellaCampo(messaggio.dropFirst(Self.prefissoDerivato.count))
            else { return nil }
            self = .derivatoRiservato(tabella: tabella, campo: campo)
        } else if messaggio.hasPrefix(Self.prefissoEliminazione) {
            self = .eliminazioneVietata(tabella: String(messaggio.dropFirst(Self.prefissoEliminazione.count)))
        } else if messaggio.hasPrefix(Self.prefissoSenzaStorico) {
            self = .scritturaSenzaStorico(tabella: String(messaggio.dropFirst(Self.prefissoSenzaStorico.count)))
        } else if messaggio.hasPrefix(Self.prefissoSostituzione) {
            self = .sostituzioneVietata(tabella: String(messaggio.dropFirst(Self.prefissoSostituzione.count)))
        } else {
            return nil
        }
    }

    /// Runs `blocco` and turns a trigger refusal into the typed error.
    static func traduci<T>(_ blocco: () throws -> T) throws -> T {
        do {
            return try blocco()
        } catch {
            if let tipizzato = ErroreArchivio(error) { throw tipizzato }
            throw error
        }
    }
}
