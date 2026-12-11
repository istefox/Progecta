import Foundation

/// Allegato: a file, identified by its SHA-256 fingerprint (v1 term, kept by proposal §2.1;
/// proposal §2.3 rule 5). Immutable after saving. Fields follow table `allegato` of proposal
/// §12.2.
public struct Allegato: Hashable, Sendable {
    public let id: Identificativo<Allegato>
    /// SHA-256 fingerprint in hexadecimal.
    public let sha256: String
    public let nomeOriginale: String
    public let tipoRilevato: String?
    /// Size in bytes.
    public let dimensione: Int
    public let pagine: Int?
    public let testoEstratto: String?
    public let origine: String?
    public let creatoIl: Date
    public let statoAnteprima: String?

    public init(
        id: Identificativo<Allegato>,
        sha256: String,
        nomeOriginale: String,
        tipoRilevato: String?,
        dimensione: Int,
        pagine: Int?,
        testoEstratto: String?,
        origine: String?,
        creatoIl: Date,
        statoAnteprima: String?
    ) {
        self.id = id
        self.sha256 = sha256
        self.nomeOriginale = nomeOriginale
        self.tipoRilevato = tipoRilevato
        self.dimensione = dimensione
        self.pagine = pagine
        self.testoEstratto = testoEstratto
        self.origine = origine
        self.creatoIl = creatoIl
        self.statoAnteprima = statoAnteprima
    }
}
