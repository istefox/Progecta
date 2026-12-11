import Foundation
import Dominio

/// Interface texts, read from the Italian string catalog `Localizable.xcstrings` of this
/// package (prompt §2 rule 8). Views take their visible strings from here, never from a literal
/// (checked by `Strumenti/controlla-stringhe.sh`).
///
/// Keys are stable and readable (`barraLaterale.oggi`). The default value of each entry is the
/// same text as the catalog, with the exact words of the proposal: Italian is the development
/// language and the only language.
public enum Testi {
    /// Locale of every lookup: Italian, never `Locale.current`.
    public static let locale = Locale(identifier: "it_IT")

    /// Resource bundle of this package, which holds the compiled catalog.
    static let bundle = Bundle.module

    static func voce(_ chiave: StaticString, _ valore: String.LocalizationValue) -> LocalizedStringResource {
        LocalizedStringResource(chiave, defaultValue: valore, locale: locale, bundle: .atURL(bundle.bundleURL))
    }

    /// Text of an entry, resolved now: for places that need a `String` instead of a
    /// `LocalizedStringResource`.
    public static func risolvi(_ voce: LocalizedStringResource) -> String {
        String(localized: voce)
    }

    /// Sidebar items (proposal §3.2) and group titles (design prompt §6).
    public enum BarraLaterale {
        public static var oggi: LocalizedStringResource { voce("barraLaterale.oggi", "Oggi") }
        public static var pratiche: LocalizedStringResource { voce("barraLaterale.pratiche", "Pratiche") }
        public static var inArrivo: LocalizedStringResource { voce("barraLaterale.inArrivo", "In arrivo") }
        public static var avanzamento: LocalizedStringResource { voce("barraLaterale.avanzamento", "Avanzamento") }
        public static var registroInvii: LocalizedStringResource { voce("barraLaterale.registroInvii", "Registro invii") }
        public static var daRiconfermare: LocalizedStringResource { voce("barraLaterale.daRiconfermare", "Da riconfermare") }
        public static var cartaNonAllineata: LocalizedStringResource { voce("barraLaterale.cartaNonAllineata", "Carta non allineata") }
        public static var catalogo: LocalizedStringResource { voce("barraLaterale.catalogo", "Catalogo") }
        public static var anagrafiche: LocalizedStringResource { voce("barraLaterale.anagrafiche", "Anagrafiche") }
        public static var cestino: LocalizedStringResource { voce("barraLaterale.cestino", "Cestino") }
        public static var impostazioni: LocalizedStringResource { voce("barraLaterale.impostazioni", "Impostazioni") }
        public static var gruppoControlli: LocalizedStringResource { voce("barraLaterale.gruppo.controlli", "Controlli") }
        public static var gruppoArchivio: LocalizedStringResource { voce("barraLaterale.gruppo.archivio", "Archivio") }
        public static var gruppoRecenti: LocalizedStringResource { voce("barraLaterale.gruppo.recenti", "Recenti") }
        /// Next to Impostazioni when the mail is not connected (mockup B2, decision R2).
        public static var postaNonCollegata: LocalizedStringResource { voce("barraLaterale.postaNonCollegata", "Posta non collegata") }
    }

    /// Menu commands (proposal §3.4) and window controls.
    public enum Comandi {
        /// Shows or hides the inspector, Cmd+I.
        public static var ispettore: LocalizedStringResource { voce("comandi.ispettore", "Ispettore") }
        /// Closes the full-page Settings on iPad.
        public static var chiudi: LocalizedStringResource { voce("comandi.chiudi", "Chiudi") }
    }

    /// Empty-state texts (decision of 10/12/2026 on ticket 0.8). `ora` is the time of the last
    /// mail sync, already formatted as hh:mm.
    public enum StatiVuoti {
        public static var oggi: LocalizedStringResource { voce("statoVuoto.oggi", "Niente in sospeso.") }
        public static func oggi(ultimaSincronizzazione ora: String) -> LocalizedStringResource {
            voce("statoVuoto.oggi.sincronizzazione", "Niente in sospeso. Ultima sincronizzazione posta: \(ora).")
        }
        public static var pratiche: LocalizedStringResource {
            voce("statoVuoto.pratiche", "Nessuna pratica. Creane una, oppure trascina qui una mail o un file.")
        }
        public static var praticheFiltro: LocalizedStringResource {
            voce("statoVuoto.pratiche.filtro", "Nessuna pratica corrisponde al filtro.")
        }
        public static func inArrivoPosta(ultimaSincronizzazione ora: String) -> LocalizedStringResource {
            voce("statoVuoto.inArrivo.posta", "Niente da assegnare. Ultima sincronizzazione posta: \(ora).")
        }
        public static var inArrivoPostaNonCollegata: LocalizedStringResource {
            voce("statoVuoto.inArrivo.postaNonCollegata", "La posta non è collegata.")
        }
        public static var inArrivoCatture: LocalizedStringResource {
            voce("statoVuoto.inArrivo.catture", "Nessuna cattura da classificare.")
        }
        public static var inArrivoRegistrazioni: LocalizedStringResource {
            voce("statoVuoto.inArrivo.registrazioni", "Nessuna registrazione da collegare.")
        }
        public static var avanzamento: LocalizedStringResource { voce("statoVuoto.avanzamento", "Nessuna pratica da mostrare.") }
        public static var avanzamentoFiltri: LocalizedStringResource {
            voce("statoVuoto.avanzamento.filtri", "Nessuna pratica corrisponde ai filtri.")
        }
        public static var registroInvii: LocalizedStringResource {
            voce("statoVuoto.registroInvii", "Nessun invio registrato. Gli invii compaiono qui quando li confermi in una pratica.")
        }
        public static var registroInviiFiltri: LocalizedStringResource {
            voce("statoVuoto.registroInvii.filtri", "Nessun invio corrisponde ai filtri.")
        }
        public static var daRiconfermare: LocalizedStringResource { voce("statoVuoto.daRiconfermare", "Niente da riconfermare.") }
        public static var cartaNonAllineata: LocalizedStringResource {
            voce("statoVuoto.cartaNonAllineata", "Tutti i disegni in reparto corrispondono alla revisione approvata.")
        }
        public static var catalogo: LocalizedStringResource {
            voce("statoVuoto.catalogo", "Il catalogo è vuoto. Importa i prodotti da Vibiso o da un CSV, oppure creane uno.")
        }
        public static var anagraficheClienti: LocalizedStringResource { voce("statoVuoto.anagrafiche.clienti", "Nessun cliente.") }
        public static var anagraficheContatti: LocalizedStringResource { voce("statoVuoto.anagrafiche.contatti", "Nessun contatto.") }
        public static var anagraficheColleghi: LocalizedStringResource { voce("statoVuoto.anagrafiche.colleghi", "Nessun collega.") }
        public static var anagraficheFornitori: LocalizedStringResource { voce("statoVuoto.anagrafiche.fornitori", "Nessun fornitore.") }
        public static var cestino: LocalizedStringResource {
            voce("statoVuoto.cestino", "Il cestino è vuoto. Gli elementi eliminati restano qui 30 giorni.")
        }
        public static var ricercaGlobale: LocalizedStringResource { voce("statoVuoto.ricercaGlobale", "Nessun risultato.") }
    }

    /// Buttons of the empty states (decision of 10/12/2026 on ticket 0.8).
    public enum Pulsanti {
        public static var nuovaPratica: LocalizedStringResource { voce("pulsanti.nuovaPratica", "Nuova pratica") }
        public static var mostraTutteLeAperte: LocalizedStringResource { voce("pulsanti.mostraTutteLeAperte", "Mostra tutte le aperte") }
        public static var sincronizzaPostaOra: LocalizedStringResource { voce("pulsanti.sincronizzaPostaOra", "Sincronizza posta ora") }
        public static var apriImpostazioni: LocalizedStringResource { voce("pulsanti.apriImpostazioni", "Apri Impostazioni") }
        public static var azzeraFiltri: LocalizedStringResource { voce("pulsanti.azzeraFiltri", "Azzera filtri") }
        public static var importaDaVibiso: LocalizedStringResource { voce("pulsanti.importaDaVibiso", "Importa da Vibiso") }
        public static var nuovo: LocalizedStringResource { voce("pulsanti.nuovo", "Nuovo") }
    }

    /// Toolbar items (proposal §3.3, mockup B3). Names are also the VoiceOver names; the `aiuto`
    /// texts are the tooltips, with the shortcut the item will have (wired in Step 2).
    public enum BarraStrumenti {
        public static var cerca: LocalizedStringResource { voce("barraStrumenti.cerca", "Cerca") }
        /// Decision D4 of 10/12/2026: "Cattura", the plus is the `plus` icon in front.
        public static var cattura: LocalizedStringResource { voce("barraStrumenti.cattura", "Cattura") }
        public static var registraInvio: LocalizedStringResource { voce("barraStrumenti.registraInvio", "Registra invio") }
        public static var telefonata: LocalizedStringResource { voce("barraStrumenti.telefonata", "Telefonata") }
        public static var posta: LocalizedStringResource { voce("barraStrumenti.posta", "Posta") }
        public static var icloud: LocalizedStringResource { voce("barraStrumenti.icloud", "iCloud") }
        /// VoiceOver state of the mail indicator in Step 0 (decision D2).
        public static var postaNonCollegata: LocalizedStringResource { voce("barraStrumenti.posta.nonCollegata", "Posta non collegata") }
        /// VoiceOver state of the iCloud indicator in Step 0 (decision D2).
        public static var icloudNonAttivo: LocalizedStringResource { voce("barraStrumenti.icloud.nonAttivo", "iCloud non attivo") }
        /// Shortcut written inside the search field.
        public static var scorciatoiaCerca: LocalizedStringResource { voce("barraStrumenti.cerca.scorciatoia", "Cmd+F") }
        public static var aiutoCerca: LocalizedStringResource { voce("barraStrumenti.aiuto.cerca", "Cerca (Cmd+F)") }
        public static var aiutoCattura: LocalizedStringResource { voce("barraStrumenti.aiuto.cattura", "Cattura (Cmd+N)") }
        public static var aiutoRegistraInvio: LocalizedStringResource {
            voce("barraStrumenti.aiuto.registraInvio", "Registra invio (Cmd+Maiusc+I)")
        }
        public static var aiutoTelefonata: LocalizedStringResource { voce("barraStrumenti.aiuto.telefonata", "Telefonata (Cmd+Maiusc+T)") }
        public static var aiutoIspettore: LocalizedStringResource { voce("barraStrumenti.aiuto.ispettore", "Ispettore (Cmd+I)") }
    }

    /// Texts of the formatters in `FormatoItaliano`.
    public enum Formattatori {
        /// `da 3 g`.
        public static func giorniDiAttesa(_ giorni: Int) -> LocalizedStringResource {
            voce("formattatori.giorniDiAttesa", "da \(giorni) g")
        }

        /// `giro 2`.
        public static func giro(_ numero: Int) -> LocalizedStringResource {
            voce("formattatori.giro", "giro \(numero)")
        }
    }

    // MARK: - Names from Dominio

    /// Display name of a Fase (proposal §2.2), through the catalog.
    public static func nome(_ fase: Fase) -> LocalizedStringResource {
        switch fase {
        case .richiesta: voce("fase.richiesta", "Richiesta")
        case .raccoltaDati: voce("fase.raccoltaDati", "Raccolta dati")
        case .analisi: voce("fase.analisi", "Analisi")
        case .propostaTecnica: voce("fase.propostaTecnica", "Proposta tecnica")
        case .affinamento: voce("fase.affinamento", "Affinamento")
        case .offerta: voce("fase.offerta", "Offerta")
        case .ordine: voce("fase.ordine", "Ordine")
        case .produzioneEFornitura: voce("fase.produzioneEFornitura", "Produzione e fornitura")
        case .collaudoERelazione: voce("fase.collaudoERelazione", "Collaudo e relazione")
        case .conclusa: voce("fase.conclusa", "Conclusa")
        }
    }

    /// Display name of an Esito value (proposal §2.2), through the catalog.
    public static func nome(_ esito: TipoEsito) -> LocalizedStringResource {
        switch esito {
        case .aperta: voce("esito.aperta", "Aperta")
        case .sospesa: voce("esito.sospesa", "Sospesa")
        case .vinta: voce("esito.vinta", "Vinta")
        case .persa: voce("esito.persa", "Persa")
        case .annullata: voce("esito.annullata", "Annullata")
        }
    }

    /// Display name of a Palla value (proposal §2.2), through the catalog.
    public static func nome(_ palla: TipoPalla) -> LocalizedStringResource {
        switch palla {
        case .io: voce("palla.io", "Io")
        case .collega: voce("palla.collega", "Collega")
        case .cliente: voce("palla.cliente", "Cliente")
        case .fornitore: voce("palla.fornitore", "Fornitore")
        case .nessuno: voce("palla.nessuno", "Nessuno")
        }
    }

    /// Display name of a Natura (proposal §2.3 rule 4, prompt §3), through the catalog.
    public static func nome(_ natura: Natura) -> LocalizedStringResource {
        switch natura {
        case .teorico: voce("natura.teorico", "Teorico")
        case .daProva: voce("natura.daProva", "Da prova")
        case .daCatalogo: voce("natura.daCatalogo", "Da catalogo")
        case .misurato: voce("natura.misurato", "Misurato")
        case .stimato: voce("natura.stimato", "Stimato")
        case .daOfferta: voce("natura.daOfferta", "Da offerta")
        }
    }
}
