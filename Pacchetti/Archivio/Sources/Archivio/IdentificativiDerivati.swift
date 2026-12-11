import CryptoKit
import Foundation

/// Deterministic primary keys (prompt §7.1 rule 1; decision #17 of
/// docs/risposte-domande-aperte.md): two devices that import the same thing create the same row.
///
/// UUID version 5 (RFC 9562 §5.5): SHA-1 of the 16 namespace bytes followed by the name in UTF-8,
/// first 16 bytes kept, then version and variant bits set. Every other table uses a random UUID
/// (version 4) generated on the device.
public enum IdentificativiDerivati {
    /// Progecta namespace, fixed forever.
    public static let spazioDeiNomi = UUID(uuid: (
        0x4f, 0x30, 0xc2, 0x0d, 0x2f, 0x9a, 0x41, 0xed,
        0xaf, 0xf4, 0x34, 0x53, 0x3c, 0xf4, 0xec, 0x38
    ))

    /// UUID version 5 of `nome` in `spazio`.
    public static func uuidVersione5(spazio: UUID, nome: String) -> UUID {
        var dati = Data()
        withUnsafeBytes(of: spazio.uuid) { dati.append(contentsOf: $0) }
        dati.append(contentsOf: Array(nome.utf8))
        var byte = Array(Insecure.SHA1.hash(data: dati).prefix(16))
        byte[6] = (byte[6] & 0x0F) | 0x50
        byte[8] = (byte[8] & 0x3F) | 0x80
        return UUID(uuid: (
            byte[0], byte[1], byte[2], byte[3], byte[4], byte[5], byte[6], byte[7],
            byte[8], byte[9], byte[10], byte[11], byte[12], byte[13], byte[14], byte[15]
        ))
    }

    /// `messaggio` id from the internet message identifier. Trims whitespace at the edges and the
    /// outer angle brackets; case is kept.
    public static func messaggio(idInternet: String) -> UUID {
        var valore = idInternet.trimmingCharacters(in: .whitespacesAndNewlines)
        if valore.hasPrefix("<"), valore.hasSuffix(">"), valore.count >= 2 {
            valore = String(valore.dropFirst().dropLast())
        }
        return progecta("messaggio:" + valore)
    }

    /// `allegato` id from the SHA-256 fingerprint in hexadecimal (64 lowercase characters).
    public static func allegato(sha256: String) -> UUID {
        progecta("allegato:" + sha256.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }

    /// `impostazione` id from its dotted key, as written.
    public static func impostazione(chiave: String) -> UUID {
        progecta("impostazione:" + chiave)
    }

    /// `etichetta` id from its name: trimmed, lowercase, Unicode NFC.
    public static func etichetta(nome: String) -> UUID {
        let valore = nome.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .precomposedStringWithCanonicalMapping
        return progecta("etichetta:" + valore)
    }

    /// `prodotto` id from its code: trimmed, uppercase. The table arrives in a later step.
    public static func prodotto(codice: String) -> UUID {
        progecta("prodotto:" + codice.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
    }

    /// `conversazione` id from the Graph conversation identifier.
    ///
    /// IPOTESI (to verify in P1 and P3): the identifier is the same in the two mailboxes.
    public static func conversazione(idGraph: String) -> UUID {
        progecta("conversazione:" + idGraph)
    }

    private static func progecta(_ nome: String) -> UUID {
        uuidVersione5(spazio: spazioDeiNomi, nome: nome)
    }
}
