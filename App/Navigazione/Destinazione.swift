import Foundation
import Interfaccia

/// Group of the sidebar (design prompt §6 row 3). The first group has no title, Impostazioni
/// sits apart, fixed at the bottom.
enum GruppoBarraLaterale: CaseIterable, Hashable, Sendable {
    case principale
    case controlli
    case archivio
    case fondo

    /// Group title, `nil` for the untitled first group and for the bottom item.
    var titolo: LocalizedStringResource? {
        switch self {
        case .principale, .fondo: nil
        case .controlli: Testi.BarraLaterale.gruppoControlli
        case .archivio: Testi.BarraLaterale.gruppoArchivio
        }
    }

    /// Items of this group, in sidebar order.
    var destinazioni: [Destinazione] { Destinazione.allCases.filter { $0.gruppo == self } }
}

/// The eleven sidebar destinations (proposal §3.2), in sidebar order. The selection of the
/// sidebar is a value of this type, never a string.
enum Destinazione: CaseIterable, Hashable, Identifiable, Sendable {
    case oggi
    case pratiche
    case inArrivo
    case avanzamento
    case registroInvii
    case daRiconfermare
    case cartaNonAllineata
    case catalogo
    case anagrafiche
    case cestino
    case impostazioni

    var id: Self { self }

    /// Item and page title, from the string catalog.
    var titolo: LocalizedStringResource {
        switch self {
        case .oggi: Testi.BarraLaterale.oggi
        case .pratiche: Testi.BarraLaterale.pratiche
        case .inArrivo: Testi.BarraLaterale.inArrivo
        case .avanzamento: Testi.BarraLaterale.avanzamento
        case .registroInvii: Testi.BarraLaterale.registroInvii
        case .daRiconfermare: Testi.BarraLaterale.daRiconfermare
        case .cartaNonAllineata: Testi.BarraLaterale.cartaNonAllineata
        case .catalogo: Testi.BarraLaterale.catalogo
        case .anagrafiche: Testi.BarraLaterale.anagrafiche
        case .cestino: Testi.BarraLaterale.cestino
        case .impostazioni: Testi.BarraLaterale.impostazioni
        }
    }

    /// Sidebar icon (ticket 0.6, prompt §4.8), also used by the empty state of the page.
    var icona: Icona {
        switch self {
        case .oggi: Icona.BarraLaterale.oggi
        case .pratiche: Icona.BarraLaterale.pratiche
        case .inArrivo: Icona.BarraLaterale.inArrivo
        case .avanzamento: Icona.BarraLaterale.avanzamento
        case .registroInvii: Icona.BarraLaterale.registroInvii
        case .daRiconfermare: Icona.BarraLaterale.daRiconfermare
        case .cartaNonAllineata: Icona.BarraLaterale.cartaNonAllineata
        case .catalogo: Icona.BarraLaterale.catalogo
        case .anagrafiche: Icona.BarraLaterale.anagrafiche
        case .cestino: Icona.BarraLaterale.cestino
        case .impostazioni: Icona.BarraLaterale.impostazioni
        }
    }

    var gruppo: GruppoBarraLaterale {
        switch self {
        case .oggi, .pratiche, .inArrivo, .avanzamento, .registroInvii: .principale
        case .daRiconfermare, .cartaNonAllineata: .controlli
        case .catalogo, .anagrafiche, .cestino: .archivio
        case .impostazioni: .fondo
        }
    }

    /// Whether the item shows a counter (proposal §3.2).
    var haContatore: Bool {
        switch self {
        case .oggi, .pratiche, .inArrivo, .daRiconfermare, .cartaNonAllineata: true
        case .avanzamento, .registroInvii, .catalogo, .anagrafiche, .cestino, .impostazioni: false
        }
    }

    /// Destinations that open a page in the content column: all but Impostazioni, which opens
    /// its own container (a window on Mac, a full page on iPad).
    static var pagine: [Destinazione] { allCases.filter { $0 != .impostazioni } }

    /// Empty state of the page in Step 0 (decisions of 10/12/2026: table and D3). `nil` for
    /// Impostazioni, which has no page.
    var statoVuoto: StatoVuotoPagina? {
        switch self {
        case .oggi: StatoVuotoPagina(testo: Testi.StatiVuoti.oggi)
        case .pratiche:
            StatoVuotoPagina(testo: Testi.StatiVuoti.pratiche, pulsante: .init(
                titolo: Testi.Pulsanti.nuovaPratica, primario: true, icona: Icona.BarraStrumenti.cattura, azione: .nessuna))
        case .inArrivo:
            StatoVuotoPagina(testo: Testi.StatiVuoti.inArrivoPostaNonCollegata, pulsante: .init(
                titolo: Testi.Pulsanti.apriImpostazioni, primario: false, icona: nil, azione: .apriImpostazioni),
                icona: Icona.BarraStrumenti.posta)
        case .avanzamento: StatoVuotoPagina(testo: Testi.StatiVuoti.avanzamento)
        case .registroInvii: StatoVuotoPagina(testo: Testi.StatiVuoti.registroInvii)
        case .daRiconfermare: StatoVuotoPagina(testo: Testi.StatiVuoti.daRiconfermare)
        case .cartaNonAllineata: StatoVuotoPagina(testo: Testi.StatiVuoti.cartaNonAllineata)
        case .catalogo:
            StatoVuotoPagina(testo: Testi.StatiVuoti.catalogo, pulsante: .init(
                titolo: Testi.Pulsanti.importaDaVibiso, primario: false, icona: nil, azione: .nessuna))
        case .anagrafiche:
            StatoVuotoPagina(testo: Testi.StatiVuoti.anagraficheClienti, pulsante: .init(
                titolo: Testi.Pulsanti.nuovo, primario: true, icona: Icona.BarraStrumenti.cattura, azione: .nessuna))
        case .cestino: StatoVuotoPagina(testo: Testi.StatiVuoti.cestino)
        case .impostazioni: nil
        }
    }
}

/// What an empty page shows under its header.
struct StatoVuotoPagina: Sendable {
    /// What the button does in Step 0.
    enum Azione: Hashable, Sendable {
        /// Present but without action until the page exists (decision of 10/12/2026).
        case nessuna
        /// Opens the Settings container, which already exists.
        case apriImpostazioni
    }

    struct Pulsante: Sendable {
        let titolo: LocalizedStringResource
        let primario: Bool
        let icona: Icona?
        let azione: Azione
    }

    let testo: LocalizedStringResource
    var pulsante: Pulsante?
    /// Glyph of the state when it is not the page's own sidebar icon (C26: mail not connected
    /// shows the envelope).
    var icona: Icona?
}
