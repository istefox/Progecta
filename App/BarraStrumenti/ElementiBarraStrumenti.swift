import Interfaccia
import SwiftUI

/// One toolbar element drawn as a view, for the system toolbar and for the B3 preview row.
/// No element has an action in Step 0 except the inspector button (ticket 0.9, table point 1).
struct VistaElementoBarra: View {
    let elemento: ElementoBarraStrumenti
    let stato: StatoBarraStrumenti
    let disposizione: DisposizioneFinestra
    /// Page title, or "Cliente · Oggetto" inside a pratica.
    let titolo: LocalizedStringResource
    let mostraONascondiIspettore: @MainActor () -> Void

    var body: some View {
        switch elemento.aspetto {
        case .titolo:
            TitoloBarra(titolo: titolo)
        case .spazioFlessibile:
            Spacer(minLength: 0)
        case .campo:
            if elemento.mostraTesto(disposizione) {
                CampoCerca()
            } else {
                PulsanteIconaBarra(elemento: elemento, azione: {})
            }
        case .primario, .contorno:
            PulsanteTestoBarra(elemento: elemento, conTesto: elemento.mostraTesto(disposizione))
                .disabled(!stato.attivo(elemento))
        case .pulsanteIcona:
            // Only the inspector button acts in Step 0 (ticket 0.8); the microphone has no action yet.
            PulsanteIconaBarra(elemento: elemento) {
                if elemento == .ispettore { mostraONascondiIspettore() }
            }
        case .indicatore:
            IndicatoreBarra(elemento: elemento)
        case .separatore:
            SeparatoreBarra()
        }
    }
}

/// Title in the bar: `titolo-sezione` on Mac (15 semibold), `titolo-riga` on iPad (17
/// semibold), as mockups B3 and B7 draw it (difference R6 of the mockup comparison).
struct TitoloBarra: View {
    let titolo: LocalizedStringResource

    var body: some View {
        Text(titolo)
            .stileTesto(Piattaforma.corrente == .mac ? .titoloSezione : .titoloRiga)
            .foregroundStyle(.gettone(.testoPrimario))
            .lineLimit(1)
            .fixedSize()
            .accessibilityAddTraits(.isHeader)
    }
}

/// Height of a toolbar control: `controllo` on Mac, `controllo-ipad` (44, touch area) on iPad.
private var altezzaControllo: CGFloat {
    Piattaforma.corrente == .mac ? Misura.controllo.valore : Misura.controlloIpad.valore
}

/// Search field, `campo-cerca` wide: icon, "Cerca" placeholder, "Cmd+F" on the right. A tap
/// will open the global search (Step 2); in Step 0 it does nothing and gives no results.
private struct CampoCerca: View {
    var body: some View {
        Button {} label: {
            HStack(spacing: Spaziatura.space8.valore) {
                Image(icona: Icona.BarraStrumenti.cerca)
                    .iconaProgecta()
                    .foregroundStyle(.gettone(.testoSecondario))
                Text(Testi.BarraStrumenti.cerca)
                    .stileTesto(.corpo)
                    .foregroundStyle(.gettone(.testoTerziario))
                Spacer(minLength: 0)
                Text(Testi.BarraStrumenti.scorciatoiaCerca)
                    .font(StileTesto.didascalia.font(.corrente).monospaced())
                    .foregroundStyle(.gettone(.testoSecondario))
            }
            .padding(.horizontal, Spaziatura.space8.valore)
            .frame(width: Misura.campoCerca.valore, height: altezzaControllo)
            .background(.gettone(.sfondoContenuto), in: .rect(cornerRadius: Raggio.radius6.valore))
            .overlay {
                RoundedRectangle(cornerRadius: Raggio.radius6.valore)
                    .strokeBorder(.gettone(.bordoControllo), lineWidth: 1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(Testi.BarraStrumenti.cerca))
        .help(Text(Testi.BarraStrumenti.aiutoCerca))
    }
}

/// "Cattura" (primary) and "Registra invio" (outline), icon and text; icon only in two
/// columns, still `controllo-ipad` wide.
private struct PulsanteTestoBarra: View {
    let elemento: ElementoBarraStrumenti
    let conTesto: Bool

    var body: some View {
        Button {} label: {
            HStack(spacing: Spaziatura.space8.valore) {
                if let icona = elemento.icona {
                    Image(icona: icona).iconaProgecta()
                }
                if conTesto, let nome = elemento.nome {
                    Text(nome)
                }
            }
        }
        .buttonStyle(StilePulsanteBarra(primario: elemento.aspetto == .primario, soloIcona: !conTesto))
        .etichetteBarra(elemento)
    }
}

/// Button look of the bar (design prompt §5, mockup B3): filled `accento` with `su-accento`
/// text, or 1 pt `bordo-controllo` outline with `testo-primario` text (no outline when icon
/// only, mockup B8). `radius-6`, `controllo` high. A disabled button is drawn at
/// `opacita-disattivo`, once.
private struct StilePulsanteBarra: ButtonStyle {
    let primario: Bool
    let soloIcona: Bool
    @Environment(\.isEnabled) private var attivo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .stileTesto(.corpo)
            .fontWeight(.medium)
            .foregroundStyle(.gettone(primario ? .suAccento : .testoPrimario))
            .padding(.horizontal, soloIcona ? 0 : Spaziatura.space12.valore)
            .frame(minWidth: soloIcona ? altezzaControllo : nil)
            .frame(height: altezzaControllo)
            .background {
                let forma = RoundedRectangle(cornerRadius: Raggio.radius6.valore)
                if primario {
                    forma.fill(.gettone(configuration.isPressed ? .accentoPremuto : .accento))
                } else if !soloIcona {
                    // Icon only (two columns): plain icon with no outline, as mockup B8 draws it.
                    forma.strokeBorder(.gettone(.bordoControllo), lineWidth: 1)
                }
            }
            .contentShape(.rect)
            .opacity(attivo ? 1 : Opacita.opacitaDisattivo.valore)
    }
}

/// Borderless icon button, `controllo` square on Mac, 44 × 44 on iPad.
struct PulsanteIconaBarra: View {
    let elemento: ElementoBarraStrumenti
    let azione: @MainActor () -> Void

    var body: some View {
        Button { azione() } label: {
            if let icona = elemento.icona {
                Image(icona: icona)
                    .iconaProgecta()
                    .foregroundStyle(.gettone(.testoPrimario))
                    .frame(width: altezzaControllo, height: altezzaControllo)
                    .contentShape(.rect)
            }
        }
        .buttonStyle(.plain)
        .etichetteBarra(elemento)
    }
}

/// Mail and iCloud indicators in their fixed Step 0 state (decision D2): envelope and
/// `icloud.slash` in `testo-secondario`, no time, no popover. The mail indicator keeps the
/// room for the time of the last sync that mockup B3 draws ("10:42"), empty here.
private struct IndicatoreBarra: View {
    let elemento: ElementoBarraStrumenti
    /// Time of the last mail sync, already formatted. Always `nil` in Step 0.
    var ora: String?

    var body: some View {
        HStack(spacing: Spaziatura.space4.valore) {
            if let icona = elemento.icona {
                Image(icona: icona).iconaProgecta()
            }
            if let ora {
                Text(verbatim: ora).stileTesto(.secondario).fontWeight(.medium)
            }
        }
        .foregroundStyle(.gettone(.testoSecondario))
        .frame(minWidth: altezzaControllo, minHeight: altezzaControllo)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .etichetteBarra(elemento)
    }
}

/// Vertical line between groups, 1 × 20 as in mockup B3 (no measure token: difference D5).
private struct SeparatoreBarra: View {
    var body: some View {
        Rectangle()
            .fill(.gettone(.separatore))
            .frame(width: 1, height: Spaziatura.space24.valore - Spaziatura.space4.valore)
            .accessibilityHidden(true)
    }
}

extension View {
    /// VoiceOver name, VoiceOver state of the indicators and tooltip of a toolbar element, from
    /// the string catalog.
    fileprivate func etichetteBarra(_ elemento: ElementoBarraStrumenti) -> some View {
        modifier(EtichetteElementoBarra(elemento: elemento))
    }
}

private struct EtichetteElementoBarra: ViewModifier {
    let elemento: ElementoBarraStrumenti

    func body(content: Content) -> some View {
        if let nome = elemento.nome, let aiuto = elemento.aiuto {
            if let stato = elemento.statoAccessibile {
                content
                    .accessibilityLabel(Text(nome))
                    .accessibilityValue(Text(stato))
                    .help(Text(aiuto))
            } else {
                content
                    .accessibilityLabel(Text(nome))
                    .help(Text(aiuto))
            }
        } else {
            content
        }
    }
}
