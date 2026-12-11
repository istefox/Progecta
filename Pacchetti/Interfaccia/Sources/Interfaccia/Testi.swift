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
    }

    /// Toolbar items (proposal §3.3).
    public enum BarraStrumenti {
        public static var cerca: LocalizedStringResource { voce("barraStrumenti.cerca", "Cerca") }
        public static var cattura: LocalizedStringResource { voce("barraStrumenti.cattura", "+ Cattura") }
        public static var registraInvio: LocalizedStringResource { voce("barraStrumenti.registraInvio", "Registra invio") }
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
