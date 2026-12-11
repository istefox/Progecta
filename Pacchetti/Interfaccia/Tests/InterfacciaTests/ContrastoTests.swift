import Dominio
import SwiftUI
import Testing
@testable import Interfaccia

/// WCAG 2.1 contrast of the colours the catalog resolves, opaque colours only.
///
/// Thresholds: README of the design system, decision of 10/12/2026 on `testo-terziario`
/// (`docs/risposte-domande-aperte.md` #37) and decision D1 on `bordo-controllo`
/// (`docs/confronto-mockup-passo-0.md`).
@Suite("Contrast")
struct ContrastoTests {
    static let sfondi: [Gettone] = [
        .sfondoFinestra, .sfondoLaterale, .sfondoContenuto, .sfondoIspettore, .sfondoRialzato, .sfondoAlternato,
    ]
    static let temi: [ColorScheme] = [.light, .dark]

    private func verifica(_ testo: Gettone, su sfondo: Gettone, _ schema: ColorScheme, almeno soglia: Double) {
        let a = RGBA(testo, schema)
        let b = RGBA(sfondo, schema)
        #expect(a.a == 255 && b.a == 255, "\(testo.rawValue) and \(sfondo.rawValue) must be opaque")
        let rapporto = a.contrasto(b)
        #expect(
            rapporto >= soglia,
            "\(testo.rawValue) on \(sfondo.rawValue) (\(schema)): \(String(format: "%.2f", rapporto)) < \(soglia)"
        )
    }

    @Test(arguments: temi)
    func testoPrimarioESecondario(_ schema: ColorScheme) {
        for sfondo in Self.sfondi {
            verifica(.testoPrimario, su: sfondo, schema, almeno: 5.4)
            verifica(.testoSecondario, su: sfondo, schema, almeno: 5.4)
        }
    }

    /// Placeholders and empty-state icons: 4,5:1 on every background except the light sidebar,
    /// where `testo-terziario` is never used.
    @Test(arguments: temi)
    func testoTerziario(_ schema: ColorScheme) {
        let sfondi = schema == .light ? Self.sfondi.filter { $0 != .sfondoLaterale } : Self.sfondi
        for sfondo in sfondi {
            verifica(.testoTerziario, su: sfondo, schema, almeno: 4.5)
        }
    }

    /// The values decided on 10/12/2026.
    @Test func valoriDecisiDiTestoTerziario() {
        #expect(RGBA(.testoTerziario, .light) == RGBA(esadecimale: "#6e6e73"))
        #expect(RGBA(.testoTerziario, .dark) == RGBA(esadecimale: "#97979e"))
    }

    @Test(arguments: temi)
    func testoDeiColoriSulTenue(_ schema: ColorScheme) {
        for famiglia in FamigliaColore.allCases {
            verifica(famiglia.livelli.testo, su: famiglia.livelli.tenue, schema, almeno: 4.6)
        }
    }

    @Test(arguments: temi)
    func etichetteDelleFasi(_ schema: ColorScheme) {
        for fase in Fase.allCases {
            let colori = ColoriFase.per(fase)
            verifica(colori.testo, su: colori.fondo, schema, almeno: 5.1)
        }
    }

    /// Decision D1: 3:1 on all six backgrounds (WCAG 2.1, criterion 1.4.11).
    @Test(arguments: temi)
    func bordoControllo(_ schema: ColorScheme) {
        for sfondo in Self.sfondi {
            verifica(.bordoControllo, su: sfondo, schema, almeno: 3)
        }
    }

    /// Colour rule 1, checked at 4,5:1 (prompt §9.3 rule 7).
    @Test(arguments: temi)
    func testoSuiPieni(_ schema: ColorScheme) {
        for famiglia in FamigliaColore.allCases {
            verifica(famiglia.testoSulPieno, su: famiglia.livelli.pieno, schema, almeno: 4.5)
        }
    }
}

// Needed by `@Test(arguments:)` to name each case.
extension ColorScheme: @retroactive CustomTestStringConvertible {
    public var testDescription: String { self == .dark ? "scuro" : "chiaro" }
}

