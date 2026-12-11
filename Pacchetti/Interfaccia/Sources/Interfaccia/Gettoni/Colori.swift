import Dominio
import SwiftUI

// Typed access to the colour tokens. Every colour comes from `Colori.xcassets` (light and dark
// variants), never from a literal: views use `.gettone(.testoPrimario)` or `Gettone.colore`.

extension Gettone {
    /// The colour of this token, resolved by SwiftUI for the current light or dark theme.
    public var colore: Color { Color(rawValue, bundle: .module) }
}

extension ShapeStyle where Self == Color {
    /// Colour of a design-system token: `.foregroundStyle(.gettone(.testoPrimario))`.
    public static func gettone(_ gettone: Gettone) -> Color { gettone.colore }
}

/// The three levels of an actor or signal colour (prompt §4.3).
public struct LivelliColore: Hashable, Sendable {
    /// Borders, dots, stripes (`bordo-evento` 3 pt, `striscia-palla` 4 pt).
    public let pieno: Gettone
    /// Text on `tenue` or on the content background.
    public let testo: Gettone
    /// Background of tokens and chips.
    public let tenue: Gettone
    /// Text placed on `pieno` (colour rule 1).
    public let testoSulPieno: Gettone

    /// Levels of the colour that identifies `attore`.
    public static func per(_ attore: Attore) -> LivelliColore { attore.famiglia.livelli }
}

/// The eight meaning colours of prompt §4.3.
///
/// `blu` Io · `viola` Collega · `grigio` Cliente · `marrone` Fornitore · `giallo` Interno ·
/// `verde` nota mia, riuscito, valido · `arancione` oltre soglia, da riconfermare, versione
/// superata inviata · `rosso` oltre il doppio della soglia, sollecito, errore, valore non più
/// attuale, dati interni.
public enum FamigliaColore: String, CaseIterable, Hashable, Sendable {
    case blu, viola, grigio, marrone, giallo, verde, arancione, rosso

    /// Pieno, testo and tenue of this colour, with the text colour for the pieno.
    public var livelli: LivelliColore {
        switch self {
        case .blu: LivelliColore(pieno: .bluPieno, testo: .bluTesto, tenue: .bluTenue, testoSulPieno: testoSulPieno)
        case .viola: LivelliColore(pieno: .violaPieno, testo: .violaTesto, tenue: .violaTenue, testoSulPieno: testoSulPieno)
        case .grigio: LivelliColore(pieno: .grigioPieno, testo: .grigioTesto, tenue: .grigioTenue, testoSulPieno: testoSulPieno)
        case .marrone: LivelliColore(pieno: .marronePieno, testo: .marroneTesto, tenue: .marroneTenue, testoSulPieno: testoSulPieno)
        case .giallo: LivelliColore(pieno: .gialloPieno, testo: .gialloTesto, tenue: .gialloTenue, testoSulPieno: testoSulPieno)
        case .verde: LivelliColore(pieno: .verdePieno, testo: .verdeTesto, tenue: .verdeTenue, testoSulPieno: testoSulPieno)
        case .arancione: LivelliColore(pieno: .arancionePieno, testo: .arancioneTesto, tenue: .arancioneTenue, testoSulPieno: testoSulPieno)
        case .rosso: LivelliColore(pieno: .rossoPieno, testo: .rossoTesto, tenue: .rossoTenue, testoSulPieno: testoSulPieno)
        }
    }

    /// Colour rule 1: text on a pieno is `su-pieno`, except on `giallo-pieno` and
    /// `arancione-pieno`, where it is `su-pieno-caldo`.
    public var testoSulPieno: Gettone {
        switch self {
        case .giallo, .arancione: .suPienoCaldo
        case .blu, .viola, .grigio, .marrone, .verde, .rosso: .suPieno
        }
    }
}

/// Who acted or holds the Palla, as the interface colours it (prompt §4.3).
///
/// Interface concept: `Dominio` has no type with these five values (`TipoPalla` has Nessuno and
/// no Interno), so it lives here.
public enum Attore: String, CaseIterable, Hashable, Sendable {
    case io = "Io"
    case collega = "Collega"
    case cliente = "Cliente"
    case fornitore = "Fornitore"
    /// Vibrofer people only.
    case interno = "Interno"

    /// The colour of this actor.
    public var famiglia: FamigliaColore {
        switch self {
        case .io: .blu
        case .collega: .viola
        case .cliente: .grigio
        case .fornitore: .marrone
        case .interno: .giallo
        }
    }

    /// Pieno, testo and tenue of this actor.
    public var livelli: LivelliColore { famiglia.livelli }

    /// The actor holding a Palla of type `tipo`; `nil` for Nessuno.
    public init?(_ tipo: TipoPalla) {
        switch tipo {
        case .io: self = .io
        case .collega: self = .collega
        case .cliente: self = .cliente
        case .fornitore: self = .fornitore
        case .nessuno: return nil
        }
    }
}

/// Background, text and inner border of a Fase (prompt §4.4). Always shown with number and name.
public struct ColoriFase: Hashable, Sendable {
    public let fondo: Gettone
    public let testo: Gettone
    /// Inner 1 pt border, already at 40 % opacity.
    public let bordo: Gettone

    /// Colours of `fase` on the petrol scale.
    public static func per(_ fase: Fase) -> ColoriFase {
        switch fase {
        case .richiesta: ColoriFase(fondo: .fase1Fondo, testo: .fase1Testo, bordo: .faseBordo)
        case .raccoltaDati: ColoriFase(fondo: .fase2Fondo, testo: .fase2Testo, bordo: .faseBordo)
        case .analisi: ColoriFase(fondo: .fase3Fondo, testo: .fase3Testo, bordo: .faseBordo)
        case .propostaTecnica: ColoriFase(fondo: .fase4Fondo, testo: .fase4Testo, bordo: .faseBordo)
        case .affinamento: ColoriFase(fondo: .fase5Fondo, testo: .fase5Testo, bordo: .faseBordo)
        case .offerta: ColoriFase(fondo: .fase6Fondo, testo: .fase6Testo, bordo: .faseBordo)
        case .ordine: ColoriFase(fondo: .fase7Fondo, testo: .fase7Testo, bordo: .faseBordo)
        case .produzioneEFornitura: ColoriFase(fondo: .fase8Fondo, testo: .fase8Testo, bordo: .faseBordo)
        case .collaudoERelazione: ColoriFase(fondo: .fase9Fondo, testo: .fase9Testo, bordo: .faseBordo)
        case .conclusa: ColoriFase(fondo: .fase10Fondo, testo: .fase10Testo, bordo: .faseBordo)
        }
    }
}
