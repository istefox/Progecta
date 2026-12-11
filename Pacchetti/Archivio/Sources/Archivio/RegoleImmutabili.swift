import Foundation

/// Class of a column of an immutable table (docs/risposte-domande-aperte.md #25).
public enum ClasseColonna: String, Sendable, CaseIterable {
    /// A. Content: fixed when saved. Any change is refused; corrected with a Rettifica.
    case contenuto
    /// B. Closing: written once, from empty to a value, then class A. No history.
    case chiusura
    /// C. State: may change; every change goes to `storico_modifiche`.
    case stato
    /// D. Derived: computed from the content by the import or cleaning chain
    /// (`ArchivioLocale.aggiornaDerivati`), never by the user. No history.
    case derivato
    /// `evento.direzione` (#25: derived "for mail events"): class D when the stored `tipo` is "posta",
    /// class A otherwise. IPOTESI: a mail event is one whose `tipo` is "posta".
    case derivatoPerPosta
    /// `annotazione` only (§12.2, #25 class C): free for 24 hours after `creata_il`, every change recorded
    /// in `storico_modifiche`; then class A.
    case libera24Ore
}

/// Immutable tables of Step 1 and the class of each of their columns.
///
/// `GeneratoreTrigger` builds the triggers of migration 0004 from this table, so the database enforces
/// exactly these classes; the tests fail when a column of the schema has no class here.
public enum RegoleImmutabili {
    public static let classi: [String: [String: ClasseColonna]] = [
        "evento": [
            "id": .contenuto, "pratica_id": .stato, "tipo": .stato, "data_evento": .contenuto,
            "creato_il": .contenuto, "dispositivo": .contenuto, "titolo": .contenuto, "testo": .contenuto,
            "direzione": .derivatoPerPosta, "canale": .contenuto, "rettifica_di_id": .contenuto,
        ],
        "evento_persona": [
            "id": .contenuto, "evento_id": .contenuto, "contatto_id": .contenuto, "ruolo": .contenuto,
        ],
        "allegato": [
            "id": .contenuto, "sha256": .contenuto, "nome_originale": .contenuto, "tipo_rilevato": .derivato,
            "dimensione": .contenuto, "pagine": .derivato, "testo_estratto": .derivato, "origine": .contenuto,
            "creato_il": .contenuto, "stato_anteprima": .derivato,
        ],
        "evento_allegato": [
            "id": .contenuto, "evento_id": .contenuto, "allegato_id": .contenuto, "ruolo": .contenuto,
            "in_linea": .contenuto,
        ],
        "annotazione": [
            // IPOTESI: only the drawing and its page are free for 24 hours.
            "id": .contenuto, "allegato_id": .contenuto, "pagina": .libera24Ore, "dati_penna": .libera24Ore,
            "creata_il": .contenuto,
        ],
        "messaggio": [
            // IPOTESI: `id_graph`, `conversazione_id`, `collegamento_web` are not listed by #25: class A.
            "id": .contenuto, "id_internet": .contenuto, "id_graph": .contenuto, "conversazione_id": .contenuto,
            "casella": .contenuto, "oggetto": .contenuto, "mittente": .contenuto, "destinatari": .contenuto,
            "copie": .contenuto, "inviato_il": .contenuto, "ricevuto_il": .contenuto, "direzione": .derivato,
            "testo_nuovo": .derivato, "punto_taglio": .stato, "eml_allegato_id": .chiusura,
            "html_allegato_id": .chiusura, "evento_id": .chiusura, "collegamento_web": .contenuto,
            "assente_dal": .chiusura,
        ],
        "fase_storia": [
            "id": .contenuto, "pratica_id": .contenuto, "fase": .contenuto, "giro": .contenuto, "dal": .contenuto,
            "al": .chiusura, "nota": .contenuto, "evento_id": .contenuto,
        ],
        "palla_storia": [
            "id": .contenuto, "pratica_id": .contenuto, "palla": .contenuto, "a_id": .contenuto, "dal": .contenuto,
            "al": .chiusura, "motivo": .contenuto, "evento_id": .contenuto,
        ],
        "storico_modifiche": [
            "id": .contenuto, "tabella": .contenuto, "riga_id": .contenuto, "campo": .contenuto,
            "valore_prima": .contenuto, "valore_dopo": .contenuto, "quando": .contenuto, "dispositivo": .contenuto,
        ],
    ]

    /// Names of the immutable tables.
    public static var tabelle: Set<String> { Set(classi.keys) }
}

/// Tables and columns whose every change is written to `storico_modifiche`
/// (proposal §2.3 rule 2, prompt §7.1 rule 4, decision #25 class C).
///
/// `GeneratoreTrigger` builds the `<tabella>_storico` triggers from this table. A table added later (the
/// classification, the transcript text) gets an entry here and its trigger, from the same generator, in
/// its schema migration.
public enum RegoleStorico {
    /// Which columns of a table are recorded.
    public enum Colonne: Sendable, Equatable {
        /// Every column except the primary key `id`.
        case tutte
        case solo(Set<String>)
    }

    public static let tabelle: [String: Colonne] = [
        "pratica": .tutte,
        "punto_aperto": .tutte,
        // IPOTESI: §2.3 rule 2 does not list contacts; v1 §0.3 point 1 does. Ticket 0.5 applies the
        // history to `azienda` and `contatto` too, to report in 0.10.
        "azienda": .tutte,
        "contatto": .tutte,
    ].merging(
        // Class C columns of the immutable tables (#25), the 24 hour annotation columns included.
        RegoleImmutabili.classi.compactMapValues { colonne -> Colonne? in
            let stato = Set(colonne.filter { $0.value == .stato || $0.value == .libera24Ore }.keys)
            return stato.isEmpty ? nil : .solo(stato)
        },
        uniquingKeysWith: { primo, _ in primo }
    )

    /// Whether `campo` of `tabella` is recorded.
    public static func registra(tabella: String, campo: String) -> Bool {
        switch tabelle[tabella] {
        case .tutte: campo != "id"
        case .solo(let colonne): colonne.contains(campo)
        case nil: false
        }
    }
}
