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
