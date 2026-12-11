import CryptoKit
import Foundation
import SQLiteData

/// File store by fingerprint (proposal §2.3 rule 5, prompt §7.1 rules 6 and 7, first part).
///
/// Each content is kept once, at `<radice>/Allegati/ab/cdef…` (first two hexadecimal characters of
/// its SHA-256 as folder, the other 62 as file name), with one single `allegato` row whose id is
/// `IdentificativiDerivati.allegato(sha256:)`. Local only: iCloud resources, previews and their
/// backup exclusion are Step 1 (P4, P10) and Step 2.
public struct DepositoAllegati: Sendable {
    /// Text of the warning for two different contents with the same name (prompt §7.1 rule 6).
    public static let testoAvvisoOmonimo = "stesso nome, contenuto diverso"

    /// Size of the blocks read while hashing and copying.
    static let dimensioneBlocco = 1 << 20

    /// Root of the store; the files go under `Allegati/`.
    public let radice: URL
    public let archivio: ArchivioLocale

    public init(radice: URL, archivio: ArchivioLocale) {
        self.radice = radice
        self.archivio = archivio
    }

    /// `Allegati/` under the root.
    public var cartellaAllegati: URL {
        radice.appendingPathComponent("Allegati", isDirectory: true)
    }

    /// Where the content with this fingerprint lives.
    public func percorso(sha256: String) -> URL {
        let impronta = sha256.lowercased()
        return cartellaAllegati
            .appendingPathComponent(String(impronta.prefix(2)), isDirectory: true)
            .appendingPathComponent(String(impronta.dropFirst(2)), isDirectory: false)
    }

    /// Stores the file at `file` and returns its `allegato` row.
    ///
    /// - Same content already stored: returns the existing row, writes no file and no row.
    /// - Another row with the same `nome_originale` and a different fingerprint: both are kept and
    ///   the result carries the warning "stesso nome, contenuto diverso" with the other rows.
    ///
    /// Safe write: the content is copied to a temporary file inside the store while it is hashed,
    /// then moved to its place; a file already present for that fingerprint is never rewritten.
    /// The file is written before the row, so a row never points to a missing file.
    ///
    /// - Parameters:
    ///   - nomeOriginale: name to record; the last path component of `file` when nil.
    ///   - adesso: `creato_il` of a new row (never the hidden clock).
    public func deposita(
        file: URL, nomeOriginale: String? = nil, origine: String? = nil, adesso: Date
    ) throws -> EsitoDeposito {
        let nome = nomeOriginale ?? file.lastPathComponent
        let gestore = FileManager.default

        // IPOTESI: temporary files live in `Allegati/.in-corso/`, on the same volume as their
        // destination, so the final move is a rename.
        let cartellaTemporanea = cartellaAllegati.appendingPathComponent(".in-corso", isDirectory: true)
        try gestore.createDirectory(at: cartellaTemporanea, withIntermediateDirectories: true)
        let temporaneo = cartellaTemporanea.appendingPathComponent(UUID().uuidString, isDirectory: false)
        defer { try? gestore.removeItem(at: temporaneo) }

        let (impronta, dimensione) = try Self.copiaConImpronta(da: file, a: temporaneo)
        let destinazione = percorso(sha256: impronta)
        var fileScritto = false
        if !gestore.fileExists(atPath: destinazione.path) {
            try gestore.createDirectory(
                at: destinazione.deletingLastPathComponent(), withIntermediateDirectories: true)
            do {
                try gestore.moveItem(at: temporaneo, to: destinazione)
                fileScritto = true
            } catch where gestore.fileExists(atPath: destinazione.path) {
                // Written meanwhile by another store on the same root: same content, keep it.
            }
        }

        let id = IdentificativiDerivati.allegato(sha256: impronta)
        return try ErroreArchivio.traduci {
            try archivio.coda.write { db in
                let esistente = try RigaAllegato.find(id).fetchOne(db)
                let riga: RigaAllegato
                if let esistente {
                    // IPOTESI: the same content under another name keeps the first name recorded.
                    riga = esistente
                } else {
                    riga = RigaAllegato(
                        id: id, sha256: impronta, nomeOriginale: nome, tipoRilevato: nil, dimensione: dimensione,
                        pagine: nil, testoEstratto: nil, origine: origine, creatoIl: adesso, statoAnteprima: nil)
                    try RigaAllegato.insert { riga }.execute(db)
                }
                let omonimi = try RigaAllegato
                    .where { $0.nomeOriginale.eq(riga.nomeOriginale) && $0.sha256.neq(impronta) }
                    .fetchAll(db)
                    .map(\.id)
                return EsitoDeposito(
                    allegato: riga, nuovo: esistente == nil, fileScritto: fileScritto,
                    avviso: omonimi.isEmpty ? nil : AvvisoOmonimo(altri: omonimi))
            }
        }
    }

    /// SHA-256 (lowercase hexadecimal) of the file at `url`, read in blocks.
    public static func impronta(di url: URL) throws -> String {
        let lettore = try FileHandle(forReadingFrom: url)
        defer { try? lettore.close() }
        var hasher = SHA256()
        while let blocco = try lettore.read(upToCount: dimensioneBlocco), !blocco.isEmpty {
            hasher.update(data: blocco)
        }
        return esadecimale(hasher.finalize())
    }

    /// Copies `origine` to `destinazione` in blocks, hashing what it writes.
    static func copiaConImpronta(da origine: URL, a destinazione: URL) throws -> (sha256: String, dimensione: Int) {
        let lettore = try FileHandle(forReadingFrom: origine)
        defer { try? lettore.close() }
        guard FileManager.default.createFile(atPath: destinazione.path, contents: nil) else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: destinazione.path])
        }
        let scrittore = try FileHandle(forWritingTo: destinazione)
        defer { try? scrittore.close() }
        var hasher = SHA256()
        var dimensione = 0
        while let blocco = try lettore.read(upToCount: dimensioneBlocco), !blocco.isEmpty {
            hasher.update(data: blocco)
            try scrittore.write(contentsOf: blocco)
            dimensione += blocco.count
        }
        try scrittore.synchronize()
        return (esadecimale(hasher.finalize()), dimensione)
    }

    private static func esadecimale(_ digest: SHA256.Digest) -> String {
        digest.map { String(format: "%02x", $0) }.joined()
    }
}

/// Result of `DepositoAllegati.deposita`.
public struct EsitoDeposito: Sendable, Equatable {
    /// The one row for this content.
    public let allegato: RigaAllegato
    /// True when this call created the row.
    public let nuovo: Bool
    /// True when this call wrote the file on disk.
    public let fileScritto: Bool
    /// Set when other rows have the same `nome_originale` and a different content.
    public let avviso: AvvisoOmonimo?
}

/// Warning "stesso nome, contenuto diverso" (prompt §7.1 rule 6).
public struct AvvisoOmonimo: Sendable, Equatable {
    public var testo: String { DepositoAllegati.testoAvvisoOmonimo }
    /// The other `allegato` rows with the same `nome_originale`.
    public let altri: [UUID]
}
