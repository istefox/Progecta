import Foundation

/// Typed identifier of a domain entity.
///
/// The generic parameter only tags the identifier, so an `Identificativo<Evento>` cannot be
/// passed where an `Identificativo<Pratica>` is expected. Primary keys are UUIDs generated on
/// the device (prompt §7.1 rule 1); deterministic derivations (messaggio, allegato) belong to
/// `Archivio` (ticket 0.4).
public struct Identificativo<Entita>: Hashable, Sendable {
    /// Underlying UUID, as stored in the archive.
    public let uuid: UUID

    /// Wraps an existing UUID. No hidden generation: the caller supplies the value.
    public init(_ uuid: UUID) {
        self.uuid = uuid
    }
}
