import CoreGraphics
import Interfaccia

/// Width class of the window, as the system reports it on iPad. Own type so the layout rule is
/// tested on Mac too, where SwiftUI has no horizontal size class.
enum ClasseLarghezza: Hashable, Sendable {
    case compatta
    case regolare
}

/// Layout of the main window (proposal §3.1, prompt §9.4, mockups B7 and B8).
enum DisposizioneFinestra: Hashable, Sendable {
    /// Sidebar, content and inspector side by side: Mac, iPad landscape (B7).
    case treColonne
    /// Content with the sidebar sliding over it and the inspector as a half-height sheet: iPad
    /// portrait (B8) and iPad side by side with another app.
    case dueColonne

    /// The layout for a window of `dimensione` points. On Mac always three columns. On iPad
    /// three columns only in a regular width class wider than tall: a compact width (narrow
    /// Split View or Slide Over) or a portrait window gets two.
    ///
    /// A side-by-side app on a 13-inch iPad in landscape (half or two thirds of 1376) is taller
    /// than wide or compact, so it falls in two columns, like portrait (open question of the
    /// ticket, working hypothesis).
    static func per(piattaforma: Piattaforma, classe: ClasseLarghezza?, dimensione: CGSize) -> DisposizioneFinestra {
        guard piattaforma == .ipad else { return .treColonne }
        guard classe != .compatta else { return .dueColonne }
        return dimensione.width > dimensione.height ? .treColonne : .dueColonne
    }

    /// Whether a change the system writes through the inspector column (`.inspector`) is the
    /// user's choice and goes to the navigation model.
    ///
    /// Mac: yes, as before ticket 0.9c. iPad: never. The toolbar button and Cmd+I change the
    /// model directly, not through the column; and when the iPad turns, the column writes
    /// `false` before the window reports its new size, while the layout still reads three
    /// columns (seen on the iPad Pro 13-inch simulator, iOS 27.2): accepting it would close
    /// the inspector at every rotation (ticket 0.9c).
    static func colonnaIspettoreDecide(piattaforma: Piattaforma, disposizione: DisposizioneFinestra) -> Bool {
        piattaforma == .mac && disposizione == .treColonne
    }
}
