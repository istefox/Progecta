import Foundation
import SQLiteData

// Row types of proposal §12.2 (Eventi, file, posta). Column names exactly as in §12.

/// Row of `evento` (Dominio `Evento`). `data_evento`, `creato_il` and `dispositivo` stay
/// separate (prompt §7.1 rule 9). `rettifica_di_id` has no foreign key: SQLiteData refuses a
/// table that references itself (see `Migrazioni`, IPOTESI).
@Table("evento")
public struct RigaEvento: Hashable, Sendable {
    public let id: UUID
    @Column("pratica_id") public var praticaId: UUID?
    public var tipo: String
    @Column("data_evento") public var dataEvento: Date
    @Column("creato_il") public var creatoIl: Date
    public var dispositivo: String
    public var titolo: String
    public var testo: String?
    public var direzione: String?
    public var canale: String?
    @Column("rettifica_di_id") public var rettificaDiId: UUID?
}

/// Row of `evento_persona`. `id` added for SQLiteData (see `Migrazioni`, IPOTESI).
@Table("evento_persona")
public struct RigaEventoPersona: Hashable, Sendable {
    public let id: UUID
    @Column("evento_id") public var eventoId: UUID
    @Column("contatto_id") public var contattoId: UUID
    public var ruolo: String?
}

/// Row of `allegato` (Dominio `Allegato`). `id` = `IdentificativiDerivati.allegato(sha256:)`.
@Table("allegato")
public struct RigaAllegato: Hashable, Sendable {
    public let id: UUID
    public var sha256: String
    @Column("nome_originale") public var nomeOriginale: String
    @Column("tipo_rilevato") public var tipoRilevato: String?
    /// Size in bytes.
    public var dimensione: Int
    public var pagine: Int?
    @Column("testo_estratto") public var testoEstratto: String?
    public var origine: String?
    @Column("creato_il") public var creatoIl: Date
    @Column("stato_anteprima") public var statoAnteprima: String?
}

/// Row of `evento_allegato`. `id` added for SQLiteData (see `Migrazioni`, IPOTESI).
@Table("evento_allegato")
public struct RigaEventoAllegato: Hashable, Sendable {
    public let id: UUID
    @Column("evento_id") public var eventoId: UUID
    @Column("allegato_id") public var allegatoId: UUID
    public var ruolo: String?
    @Column("in_linea") public var inLinea: Bool = false
}

/// Row of `annotazione`. `dati_penna` is a BLOB (SQLiteData turns BLOB columns into CKAssets).
@Table("annotazione")
public struct RigaAnnotazione: Hashable, Sendable {
    public let id: UUID
    @Column("allegato_id") public var allegatoId: UUID
    public var pagina: Int
    @Column("dati_penna") public var datiPenna: [UInt8]
    @Column("creata_il") public var creataIl: Date
}

/// Row of `messaggio` (Dominio `Messaggio`). `id` = `IdentificativiDerivati.messaggio(idInternet:)`.
/// "sinc. solo se agganciato" (§12.2): the rule is Step 2's. `assente_dal` is decision #25.
@Table("messaggio")
public struct RigaMessaggio: Hashable, Sendable {
    public let id: UUID
    @Column("id_internet") public var idInternet: String
    @Column("id_graph") public var idGraph: String?
    @Column("conversazione_id") public var conversazioneId: UUID?
    public var casella: String
    public var oggetto: String
    public var mittente: String
    @Column(as: [String].JSONRepresentation.self) public var destinatari: [String]
    @Column(as: [String].JSONRepresentation.self) public var copie: [String]
    @Column("inviato_il") public var inviatoIl: Date?
    @Column("ricevuto_il") public var ricevutoIl: Date?
    public var direzione: String?
    @Column("testo_nuovo") public var testoNuovo: String?
    @Column("punto_taglio") public var puntoTaglio: Int?
    @Column("eml_allegato_id") public var emlAllegatoId: UUID?
    @Column("html_allegato_id") public var htmlAllegatoId: UUID?
    @Column("evento_id") public var eventoId: UUID?
    @Column("collegamento_web") public var collegamentoWeb: String?
    @Column("assente_dal") public var assenteDal: Date?
}

/// Row of `conversazione` (Dominio `Conversazione`).
@Table("conversazione")
public struct RigaConversazione: Hashable, Sendable {
    public let id: UUID
    @Column("id_graph") public var idGraph: String?
    @Column("pratica_id") public var praticaId: UUID?
    @Column("oggetto_normalizzato") public var oggettoNormalizzato: String
    @Column("primo_il") public var primoIl: Date?
    @Column("ultimo_il") public var ultimoIl: Date?
}

/// Row of `posta_candidata`. Local: never synchronised.
@Table("posta_candidata")
public struct RigaPostaCandidata: Hashable, Sendable {
    @Column("id_graph", primaryKey: true) public let idGraph: String
    public var intestazioni: String
    public var anteprima: String?
    public var suggerimento: String?
    @Column("scade_il") public var scadeIl: Date
}

/// Row of `posta_stato`. Local: never synchronised. Key: (`casella`, `cartella`).
@Table("posta_stato")
public struct RigaPostaStato: Hashable, Sendable {
    public var casella: String
    public var cartella: String
    @Column("segnalibro_delta") public var segnalibroDelta: String?
    @Column("ultima_sinc") public var ultimaSinc: Date?
    public var errore: String?
}

/// Row of `posta_regola`. `tipo`: esclusione or aggancio (§12.2).
@Table("posta_regola")
public struct RigaPostaRegola: Hashable, Sendable {
    public let id: UUID
    public var tipo: String
    @Column("schema") public var schemaRegola: String
    public var azione: String
}
