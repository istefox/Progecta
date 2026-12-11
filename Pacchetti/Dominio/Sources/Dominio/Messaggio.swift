import Foundation

/// Messaggio: a mail synchronised from M365, unique by its internet identifier (proposal
/// §2.1). Immutable except `puntoTaglio` (proposal §2.3 rule 1, §12.2). Fields follow table
/// `messaggio` of proposal §12.2.
///
/// The `id` is derived from `idInternet` by `Archivio` (ticket 0.4); this type does not derive
/// it. Value set of `direzione` is fixed by the rules of later steps (proposal §8.4).
public struct Messaggio: Hashable, Sendable {
    public let id: Identificativo<Messaggio>
    public let idInternet: String
    public let idGraph: String?
    public let conversazioneId: Identificativo<Conversazione>?
    public let casella: String
    public let oggetto: String
    public let mittente: String
    public let destinatari: [String]
    public let copie: [String]
    public let inviatoIl: Date?
    public let ricevutoIl: Date?
    public let direzione: String?
    public let testoNuovo: String?
    /// The only field that may change after saving.
    public var puntoTaglio: Int?
    public let emlAllegatoId: Identificativo<Allegato>?
    public let htmlAllegatoId: Identificativo<Allegato>?
    public let eventoId: Identificativo<Evento>?
    public let collegamentoWeb: String?

    public init(
        id: Identificativo<Messaggio>,
        idInternet: String,
        idGraph: String?,
        conversazioneId: Identificativo<Conversazione>?,
        casella: String,
        oggetto: String,
        mittente: String,
        destinatari: [String],
        copie: [String],
        inviatoIl: Date?,
        ricevutoIl: Date?,
        direzione: String?,
        testoNuovo: String?,
        puntoTaglio: Int?,
        emlAllegatoId: Identificativo<Allegato>?,
        htmlAllegatoId: Identificativo<Allegato>?,
        eventoId: Identificativo<Evento>?,
        collegamentoWeb: String?
    ) {
        self.id = id
        self.idInternet = idInternet
        self.idGraph = idGraph
        self.conversazioneId = conversazioneId
        self.casella = casella
        self.oggetto = oggetto
        self.mittente = mittente
        self.destinatari = destinatari
        self.copie = copie
        self.inviatoIl = inviatoIl
        self.ricevutoIl = ricevutoIl
        self.direzione = direzione
        self.testoNuovo = testoNuovo
        self.puntoTaglio = puntoTaglio
        self.emlAllegatoId = emlAllegatoId
        self.htmlAllegatoId = htmlAllegatoId
        self.eventoId = eventoId
        self.collegamentoWeb = collegamentoWeb
    }
}
