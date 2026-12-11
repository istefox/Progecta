import SwiftUI

/// Minimal empty state (ticket 0.8, decision D3 of 10/12/2026, mockup C26): 48 pt icon in
/// `testo-terziario`, one sentence in `corpo` at most 460 pt wide, at most one button below,
/// 12 pt apart. The full `StatoVuoto` component arrives with ticket #35.
public struct StatoVuoto: View {
    /// The one button of an empty state.
    public struct Pulsante {
        public let titolo: LocalizedStringResource
        /// Filled `accento` button (creation actions) instead of the bordered one.
        public let primario: Bool
        public let icona: Icona?
        public let azione: @MainActor () -> Void

        public init(
            _ titolo: LocalizedStringResource,
            primario: Bool = false,
            icona: Icona? = nil,
            azione: @escaping @MainActor () -> Void
        ) {
            self.titolo = titolo
            self.primario = primario
            self.icona = icona
            self.azione = azione
        }
    }

    /// Icon size, 48 pt: the size the ticket and mockup C26 give (no measure token has it).
    public static let dimensioneIcona: CGFloat = 48
    /// Widest text line, 460 pt: decision D3 of 10/12/2026 (no measure token has it).
    public static let larghezzaTesto: CGFloat = 460

    let icona: Icona
    let testo: LocalizedStringResource
    let pulsante: Pulsante?

    public init(icona: Icona, testo: LocalizedStringResource, pulsante: Pulsante? = nil) {
        self.icona = icona
        self.testo = testo
        self.pulsante = pulsante
    }

    public var body: some View {
        VStack(spacing: Spaziatura.space12.valore) {
            Image(icona: icona)
                .font(.system(size: Self.dimensioneIcona, weight: .regular))
                .foregroundStyle(.gettone(.testoTerziario))
                .accessibilityHidden(true)
            Text(testo)
                .stileTesto(.corpo)
                .foregroundStyle(.gettone(.testoPrimario))
                .multilineTextAlignment(.center)
                .frame(maxWidth: Self.larghezzaTesto)
            if let pulsante {
                PulsanteStatoVuoto(pulsante: pulsante)
            }
        }
        .padding(Spaziatura.space24.valore)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct PulsanteStatoVuoto: View {
    let pulsante: StatoVuoto.Pulsante

    var body: some View {
        if pulsante.primario {
            // Text and icon on a filled `accento` button use `su-accento`, not the system white:
            // in the dark theme `accento` is light and white would fall below 4.5:1.
            Button(action: pulsante.azione) {
                EtichettaPulsante(pulsante: pulsante)
                    .foregroundStyle(.gettone(.suAccento))
            }
            .buttonStyle(.borderedProminent)
            .tint(.gettone(.accento))
        } else {
            // Outline buttons use `testo-primario` (design §5), not the system tint: the iPad
            // default blue on grey falls below 4.5:1.
            Button(action: pulsante.azione) {
                EtichettaPulsante(pulsante: pulsante)
                    .foregroundStyle(.gettone(.testoPrimario))
            }
            .buttonStyle(.bordered)
        }
    }
}

private struct EtichettaPulsante: View {
    let pulsante: StatoVuoto.Pulsante

    var body: some View {
        if let icona = pulsante.icona {
            Label {
                Text(pulsante.titolo)
            } icon: {
                Image(icona: icona)
            }
        } else {
            Text(pulsante.titolo)
        }
    }
}
