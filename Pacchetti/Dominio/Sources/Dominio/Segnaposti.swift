import Foundation

// Documented placeholders for the glossary concepts that need no structure in Step 0
// (ticket 0.3). Each one only carries its typed identifier; full fields arrive with the
// steps of their phase. Names follow the glossary of proposal §2.1 (prompt §2 rule 9).

/// Invio: record of something that went out: when, to whom, through which channel, with which documents (proposal §2.1). Table `invio`, proposal §12.3.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Invio: Hashable, Sendable {
    public let id: Identificativo<Invio>

    public init(id: Identificativo<Invio>) {
        self.id = id
    }
}

/// Documento inviato: one file inside an Invio, with its role (proposal §2.1). Table `invio_documento`, proposal §12.3.
///
/// Placeholder: fields arrive with the step of its phase.
public struct DocumentoInviato: Hashable, Sendable {
    public let id: Identificativo<DocumentoInviato>

    public init(id: Identificativo<DocumentoInviato>) {
        self.id = id
    }
}

/// Avvertenza: a limit or condition communicated to the customer (proposal §2.1). Table `avvertenza`, proposal §12.3.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Avvertenza: Hashable, Sendable {
    public let id: Identificativo<Avvertenza>

    public init(id: Identificativo<Avvertenza>) {
        self.id = id
    }
}

/// Dato di ingresso: a technical datum of the Pratica with source and reliability (proposal §2.1). Table `dato_ingresso`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct DatoDiIngresso: Hashable, Sendable {
    public let id: Identificativo<DatoDiIngresso>

    public init(id: Identificativo<DatoDiIngresso>) {
        self.id = id
    }
}

/// Ipotesi: a choice made for lack of a datum (proposal §2.1). Table `ipotesi`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Ipotesi: Hashable, Sendable {
    public let id: Identificativo<Ipotesi>

    public init(id: Identificativo<Ipotesi>) {
        self.id = id
    }
}

/// Soluzione: a complete technical configuration (proposal §2.1). Table `soluzione`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Soluzione: Hashable, Sendable {
    public let id: Identificativo<Soluzione>

    public init(id: Identificativo<Soluzione>) {
        self.id = id
    }
}

/// Candidato: a product evaluated for the Pratica, with its outcome (proposal §2.1). Table `candidato`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Candidato: Hashable, Sendable {
    public let id: Identificativo<Candidato>

    public init(id: Identificativo<Candidato>) {
        self.id = id
    }
}

/// Calcolo: one run of a calculation tool, with input files and results (proposal §2.1). Table `calcolo`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Calcolo: Hashable, Sendable {
    public let id: Identificativo<Calcolo>

    public init(id: Identificativo<Calcolo>) {
        self.id = id
    }
}

/// Sessione AI: an archived conversation with an assistant (proposal §2.1). Table `sessione_ai`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct SessioneAI: Hashable, Sendable {
    public let id: Identificativo<SessioneAI>

    public init(id: Identificativo<SessioneAI>) {
        self.id = id
    }
}

/// Documento di prodotto: datasheet, curve, drawing or catalogue page of a product, with versions (proposal §2.1). Tables `doc_prodotto` and `doc_versione`, proposal §12.5.
///
/// Placeholder: fields arrive with the step of its phase.
public struct DocumentoDiProdotto: Hashable, Sendable {
    public let id: Identificativo<DocumentoDiProdotto>

    public init(id: Identificativo<DocumentoDiProdotto>) {
        self.id = id
    }
}

/// Registrazione: audio file of a phone call or a voice note, with transcription (proposal §2.1). Table `registrazione`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Registrazione: Hashable, Sendable {
    public let id: Identificativo<Registrazione>

    public init(id: Identificativo<Registrazione>) {
        self.id = id
    }
}

/// Misura: a campaign of vibration measurements (proposal §2.1). Table `misura`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Misura: Hashable, Sendable {
    public let id: Identificativo<Misura>

    public init(id: Identificativo<Misura>) {
        self.id = id
    }
}

/// Relazione: the technical report, with its version (proposal §2.1). Table `relazione`, proposal §12.4.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Relazione: Hashable, Sendable {
    public let id: Identificativo<Relazione>

    public init(id: Identificativo<Relazione>) {
        self.id = id
    }
}

/// Rettifica: a new Evento that points to the wrong one and states the correction; the original stays visible, struck through (v1 §0.3, proposal §2.3 rule 1). Stored as an `evento` row with `rettifica_di_id`, proposal §12.2.
///
/// Placeholder: fields arrive with the step of its phase.
public struct Rettifica: Hashable, Sendable {
    public let id: Identificativo<Rettifica>

    public init(id: Identificativo<Rettifica>) {
        self.id = id
    }
}

/// Valore dichiarato: a number communicated to the customer, with unit, natura and ipotesi
/// (proposal §2.1). Table `valore_dichiarato`, proposal §12.3.
///
/// Placeholder with one rule already enforced: a Valore dichiarato always has a Natura
/// (proposal §2.3 rule 4). Other fields arrive with the step of its phase.
public struct ValoreDichiarato: Hashable, Sendable {
    public let id: Identificativo<ValoreDichiarato>
    public let natura: Natura

    public init(id: Identificativo<ValoreDichiarato>, natura: Natura) {
        self.id = id
        self.natura = natura
    }

    /// Builds a Valore dichiarato from a natura that may be missing, as read from outside.
    /// Fails with `ErroreDominio.naturaMancante` when it is missing.
    public static func convalidato(id: Identificativo<ValoreDichiarato>, natura: Natura?) throws(ErroreDominio) -> ValoreDichiarato {
        guard let natura else { throw .naturaMancante }
        return ValoreDichiarato(id: id, natura: natura)
    }
}
