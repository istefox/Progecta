import SwiftUI

/// Counter capsule of the sidebar (proposal §3.2, mockup B2).
///
/// Neutral: `bordo-tenue` background, `testo-primario` text. Red: `rosso-tenue` background,
/// warning triangle and text in `rosso-testo` (the Oggi counter when at least one row is red,
/// rule of Step 2). Height `gettone-stato` (the mockup draws 18, decision D5 takes the nearest
/// token). The number is part of the row's accessibility value, so the capsule itself is hidden
/// from VoiceOver: the row reads "Pratiche, 0".
public struct Contatore: View {
    public enum Variante: Hashable, Sendable {
        case neutra
        case rossa
    }

    /// Warning triangle of the red variant: the same glyph the mockup draws, from the icon
    /// table of ticket 0.6.
    public static let iconaAvviso = Icona.BarraLaterale.cartaNonAllineata

    let valore: Int
    let variante: Variante
    let piattaforma: Piattaforma

    public init(_ valore: Int, variante: Variante = .neutra, piattaforma: Piattaforma = .corrente) {
        self.valore = valore
        self.variante = variante
        self.piattaforma = piattaforma
    }

    /// Text of the number, with the Italian thousands separator.
    public var testo: String { FormatoItaliano.intero(valore) }

    public var body: some View {
        HStack(spacing: Spaziatura.space4.valore) {
            if variante == .rossa {
                Image(icona: Self.iconaAvviso)
            }
            Text(testo)
        }
        .stileTesto(.etichettaGettone, piattaforma: piattaforma)
        .foregroundStyle(.gettone(variante == .rossa ? .rossoTesto : .testoPrimario))
        .padding(.horizontal, Spaziatura.space8.valore)
        .frame(height: piattaforma == .mac ? Misura.gettoneStato.valore : Misura.gettoneStatoIpad.valore)
        .background(Capsule().fill(.gettone(variante == .rossa ? .rossoTenue : .bordoTenue)))
        .fixedSize()
        .accessibilityHidden(true)
    }
}
