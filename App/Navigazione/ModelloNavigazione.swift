import Foundation
import Observation
import SwiftUI

/// Navigation state of a window: sidebar selection and inspector visibility. It lives in the App
/// and talks to no network (prompt §6, architecture rule 2).
@MainActor
@Observable
final class ModelloNavigazione {
    /// Preference key of the inspector state, kept between launches.
    nonisolated static let chiaveIspettore = "finestra.ispettoreAperto"

    /// Selected sidebar item. At launch: Oggi.
    var selezione: Destinazione? = .oggi

    /// Whether the third column is shown. Saved at every change.
    var ispettoreAperto: Bool {
        didSet { preferenze.set(ispettoreAperto, forKey: Self.chiaveIspettore) }
    }

    @ObservationIgnored private let preferenze: UserDefaults

    init(preferenze: UserDefaults = .standard) {
        self.preferenze = preferenze
        ispettoreAperto = preferenze.object(forKey: Self.chiaveIspettore) as? Bool ?? true
    }

    /// Whether a pratica is open in the content column. Step 2 sets it when a pratica opens;
    /// in Step 0 no pratica exists, so it stays false. The toolbar reads it for "Registra invio".
    var dentroUnaPratica = false

    /// What the toolbar needs from navigation.
    var statoBarraStrumenti: StatoBarraStrumenti { StatoBarraStrumenti(dentroUnaPratica: dentroUnaPratica) }

    /// Page shown in the content column.
    var paginaCorrente: Destinazione { selezione ?? .oggi }

    /// Cmd+0.
    func vaiAOggi() { selezione = .oggi }

    /// Cmd+I.
    func mostraONascondiIspettore() { ispettoreAperto.toggle() }
}

extension FocusedValues {
    /// Navigation model of the active window, read by the menu commands.
    @Entry var navigazione: ModelloNavigazione?
}
