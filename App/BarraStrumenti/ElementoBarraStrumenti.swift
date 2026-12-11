import Interfaccia
import SwiftUI

/// How a toolbar element looks (design prompt §5, mockup B3).
enum AspettoElementoBarra: Hashable, Sendable {
    /// Borderless icon button.
    case pulsanteIcona
    /// Page title, or "Cliente · Oggetto" inside a pratica.
    case titolo
    case spazioFlessibile
    /// Search field, `campo-cerca` wide on Mac.
    case campo
    /// Filled `accento` button, icon and text. The only one in the bar.
    case primario
    /// Outline button, icon and text.
    case contorno
    /// Status icon with no frame.
    case indicatore
    /// Thin vertical line.
    case separatore
}

/// The twelve toolbar elements of ticket 0.9 (design prompt §6 row 2, proposal §3.3), in bar
/// order from left to right. The bar is built from `allCases`, so the order lives here only.
enum ElementoBarraStrumenti: CaseIterable, Hashable, Sendable {
    case barraLaterale
    case titolo
    case spazioFlessibile
    case cerca
    case cattura
    case registraInvio
    case telefonata
    case separatoreIndicatori
    case posta
    case icloud
    case separatoreIspettore
    case ispettore

    var aspetto: AspettoElementoBarra {
        switch self {
        case .barraLaterale, .telefonata, .ispettore: .pulsanteIcona
        case .titolo: .titolo
        case .spazioFlessibile: .spazioFlessibile
        case .cerca: .campo
        case .cattura: .primario
        case .registraInvio: .contorno
        case .posta, .icloud: .indicatore
        case .separatoreIndicatori, .separatoreIspettore: .separatore
        }
    }

    /// Design-system icon, `nil` for the system sidebar button and the layout elements. The
    /// iCloud indicator shows its Step 0 state (decision D2).
    var icona: Icona? {
        switch self {
        case .cerca: Icona.BarraStrumenti.cerca
        case .cattura: Icona.BarraStrumenti.cattura
        case .registraInvio: Icona.BarraStrumenti.registraInvio
        case .telefonata: Icona.BarraStrumenti.telefonata
        case .posta: Icona.BarraStrumenti.posta
        case .icloud: Icona.BarraStrumenti.icloudNonAttivo
        case .ispettore: Icona.BarraStrumenti.ispettore
        case .barraLaterale, .titolo, .spazioFlessibile, .separatoreIndicatori, .separatoreIspettore: nil
        }
    }

    /// Exact name for the tooltip and VoiceOver. `nil` for the system sidebar button (named by
    /// the system), the title (its own text) and the layout elements.
    var nome: LocalizedStringResource? {
        switch self {
        case .cerca: Testi.BarraStrumenti.cerca
        case .cattura: Testi.BarraStrumenti.cattura
        case .registraInvio: Testi.BarraStrumenti.registraInvio
        case .telefonata: Testi.BarraStrumenti.telefonata
        case .posta: Testi.BarraStrumenti.posta
        case .icloud: Testi.BarraStrumenti.icloud
        case .ispettore: Testi.Comandi.ispettore
        case .barraLaterale, .titolo, .spazioFlessibile, .separatoreIndicatori, .separatoreIspettore: nil
        }
    }

    /// Tooltip with the shortcut of proposal §3.3 (mockup B3). The two indicators have no
    /// shortcut: their tooltip is the name.
    var aiuto: LocalizedStringResource? {
        switch self {
        case .cerca: Testi.BarraStrumenti.aiutoCerca
        case .cattura: Testi.BarraStrumenti.aiutoCattura
        case .registraInvio: Testi.BarraStrumenti.aiutoRegistraInvio
        case .telefonata: Testi.BarraStrumenti.aiutoTelefonata
        case .ispettore: Testi.BarraStrumenti.aiutoIspettore
        case .posta, .icloud: nome
        case .barraLaterale, .titolo, .spazioFlessibile, .separatoreIndicatori, .separatoreIspettore: nil
        }
    }

    /// VoiceOver state of the two indicators, so colour is never the only signal (Step 0:
    /// decision D2).
    var statoAccessibile: LocalizedStringResource? {
        switch self {
        case .posta: Testi.BarraStrumenti.postaNonCollegata
        case .icloud: Testi.BarraStrumenti.icloudNonAttivo
        default: nil
        }
    }

    /// Whether the element keeps its text in the given window layout. In two columns (iPad
    /// portrait or side by side) only icons remain (design §6 row 2, mockup B8).
    func mostraTesto(_ disposizione: DisposizioneFinestra) -> Bool {
        switch aspetto {
        case .primario, .contorno, .campo: disposizione == .treColonne
        case .titolo: true
        default: false
        }
    }
}

/// State the toolbar reads from the navigation model. Kept apart from the views so the rule
/// "Registra invio only inside a pratica" is tested without an interface.
struct StatoBarraStrumenti: Equatable, Sendable {
    /// True when a pratica is open (Step 2). Comes from `ModelloNavigazione.dentroUnaPratica`.
    var dentroUnaPratica: Bool

    /// Whether the element can be used. Only "Registra invio" depends on the state; the other
    /// controls are active to the eye, with no action in this step.
    func attivo(_ elemento: ElementoBarraStrumenti) -> Bool {
        switch elemento {
        case .registraInvio: dentroUnaPratica
        default: true
        }
    }
}
