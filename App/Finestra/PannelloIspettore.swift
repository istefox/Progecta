import Interfaccia
import SwiftUI

/// Third column, empty in this step: only its background.
struct Ispettore: View {
    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.gettone(.sfondoIspettore))
    }
}

extension View {
    /// The inspector in two columns (iPad portrait or side by side, mockup B8), half the window
    /// high, bound to the same state as the third column.
    ///
    /// Intended difference from R9 of the mockup comparison (system sheet with a half-height
    /// detent), Stefano's decision of 11/12/2026: a panel drawn by the app. Observed on the iPad
    /// Pro 13-inch simulator: in a regular-width window the system sheet ignores
    /// `.presentationDetents([.medium])` and shows a centered card of about 580 × 360 (full
    /// height with page sizing). Should the system ever honour the detent, only this function
    /// changes: `sheet(isPresented: aperto) { Ispettore().presentationDetents([.medium]) }`.
    func ispettoreInBasso(aperto: Binding<Bool>, altezza: CGFloat) -> some View {
        overlay(alignment: .bottom) {
            if aperto.wrappedValue {
                PannelloIspettore(altezza: altezza) { aperto.wrappedValue = false }
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.default, value: aperto.wrappedValue)
    }
}

/// Bottom panel used by `ispettoreInBasso`: full width, `altezza` high, handle on top, top
/// corners `radius-12`. Closed by dragging down, by the inspector button or by Cmd+I.
struct PannelloIspettore: View {
    let altezza: CGFloat
    let chiudi: @MainActor () -> Void

    @GestureState private var trascinamento: CGFloat = 0

    /// Drag beyond which the panel closes: a quarter of its height.
    private var sogliaChiusura: CGFloat { altezza / 4 }

    var body: some View {
        VStack(spacing: 0) {
            Maniglia()
            Ispettore()
        }
        .frame(maxWidth: .infinity)
        .frame(height: altezza)
        .background(.gettone(.sfondoIspettore))
        .clipShape(forma)
        .overlay { forma.stroke(.gettone(.bordoTenue), lineWidth: 1) }
        // System shadow colour (no token for shadows): it darkens in both themes, as in mockup
        // B8; `separatore` here made a light glow in the dark theme.
        .shadow(radius: Spaziatura.space24.valore)
        .offset(y: trascinamento)
        .gesture(
            DragGesture()
                .updating($trascinamento) { valore, stato, _ in stato = max(0, valore.translation.height) }
                .onEnded { valore in
                    if valore.translation.height > sogliaChiusura { chiudi() }
                }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(Testi.Comandi.ispettore))
        .accessibilityAction(.escape) { chiudi() }
    }

    /// `radius-12` on the two top corners only.
    private var forma: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: Raggio.radius12.valore, topTrailingRadius: Raggio.radius12.valore)
    }
}

/// Handle on top of the panel, 36 × 5 like the system one; colour `testo-terziario`. The 44 pt
/// high strip around it is the touch area (`controllo-ipad`).
private struct Maniglia: View {
    var body: some View {
        Capsule()
            .fill(.gettone(.testoTerziario))
            .frame(width: Spaziatura.space32.valore + Spaziatura.space4.valore, height: Spaziatura.space4.valore + 1)
            .frame(maxWidth: .infinity)
            .frame(height: Misura.controlloIpad.valore / 2)
            .contentShape(.rect)
            .accessibilityHidden(true)
    }
}
