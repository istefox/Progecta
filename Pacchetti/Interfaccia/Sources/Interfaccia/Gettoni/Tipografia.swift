import SwiftUI

/// The two platforms of the design system. Styles and measures have a Mac and an iPad variant.
public enum Piattaforma: String, CaseIterable, Hashable, Sendable {
    case mac
    case ipad

    /// The platform this code runs on.
    public static var corrente: Piattaforma {
        #if os(macOS)
        .mac
        #else
        .ipad
        #endif
    }
}

/// Text weight of a style.
public enum PesoTesto: Int, CaseIterable, Hashable, Sendable {
    case regolare = 400
    case medio = 500
    case semigrassetto = 600
    case grassetto = 700

    public var peso: Font.Weight {
        switch self {
        case .regolare: .regular
        case .medio: .medium
        case .semigrassetto: .semibold
        case .grassetto: .bold
        }
    }
}

/// System typeface of a style: SF Pro, or SF Mono with fixed-width digits.
public enum FamigliaTesto: String, Hashable, Sendable {
    case sans
    case mono
}

/// Size, line height, weight and family of one variant of a style, in points.
public struct MetricaTesto: Hashable, Sendable {
    public let corpo: CGFloat
    public let interlinea: CGFloat
    public let peso: PesoTesto
    public let famiglia: FamigliaTesto
}

extension StileTesto {
    /// Token name of the variant: `mac-corpo`, `ipad-corpo`.
    public func nomeGettone(_ piattaforma: Piattaforma) -> String { "\(piattaforma.rawValue)-\(rawValue)" }

    /// Metrics of the variant for the platform this code runs on.
    public var metrica: MetricaTesto { metrica(.corrente) }

    /// System text style the iPad variant scales with under Dynamic Type (prompt §9.3 rule 7).
    /// At the default size each one matches the iPad metrics of the design system.
    public var stileDiSistema: Font.TextStyle {
        switch self {
        case .titoloPagina: .title
        case .titoloSezione: .title3
        case .titoloRiga: .headline
        case .corpo: .body
        case .secondario: .subheadline
        case .didascalia, .etichettaGettone: .footnote
        case .mono: .subheadline
        }
    }

    /// Font of the variant at its design size, without Dynamic Type. Views use `.stileTesto(_:)`.
    public func font(_ piattaforma: Piattaforma, corpo: CGFloat? = nil) -> Font {
        let m = metrica(piattaforma)
        let font = Font.system(
            size: corpo ?? m.corpo,
            weight: m.peso.peso,
            design: m.famiglia == .mono ? .monospaced : .default
        )
        return m.famiglia == .mono ? font.monospacedDigit() : font
    }
}

extension View {
    /// Applies a text style of the design system: the only access point for typography.
    ///
    /// Picks the `mac-` or `ipad-` variant from the platform. On iPad size and line height follow
    /// Dynamic Type, relative to `StileTesto.stileDiSistema`. `piattaforma` is for the A2 preview.
    public func stileTesto(_ stile: StileTesto, piattaforma: Piattaforma = .corrente) -> some View {
        modifier(ModificatoreStileTesto(stile: stile, piattaforma: piattaforma))
    }
}

private struct ModificatoreStileTesto: ViewModifier {
    let stile: StileTesto
    let piattaforma: Piattaforma
    @ScaledMetric private var corpo: CGFloat
    @ScaledMetric private var interlinea: CGFloat

    init(stile: StileTesto, piattaforma: Piattaforma) {
        self.stile = stile
        self.piattaforma = piattaforma
        let m = stile.metrica(piattaforma)
        _corpo = ScaledMetric(wrappedValue: m.corpo, relativeTo: stile.stileDiSistema)
        _interlinea = ScaledMetric(wrappedValue: m.interlinea, relativeTo: stile.stileDiSistema)
    }

    func body(content: Content) -> some View {
        // Dynamic Type applies to the iPad variant only; the Mac variant keeps its design size.
        let scala = piattaforma == .ipad
        let m = stile.metrica(piattaforma)
        content
            .font(stile.font(piattaforma, corpo: scala ? corpo : m.corpo))
            .lineHeight(.exact(points: scala ? interlinea : m.interlinea))
    }
}
