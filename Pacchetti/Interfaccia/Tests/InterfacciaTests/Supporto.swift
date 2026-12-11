import Foundation
import SwiftUI
@testable import Interfaccia

/// The repository copy of `tokens.json`, read as a test resource.
enum Fonte {
    nonisolated(unsafe) static let json: [String: Any] = {
        guard let url = Bundle.module.url(forResource: "tokens", withExtension: "json"),
              let dati = try? Data(contentsOf: url),
              let oggetto = try? JSONSerialization.jsonObject(with: dati) as? [String: Any]
        else { return [:] }
        return oggetto
    }()

    static func gettoni(_ gruppo: String) -> [[String: Any]] {
        ((json[gruppo] as? [String: Any])?["tokens"] as? [[String: Any]]) ?? []
    }

    static var colori: [[String: Any]] { gettoni("color") }

    /// Names of the colour tokens, in source order.
    static var nomiColori: [String] { colori.compactMap { $0["name"] as? String } }

    /// Light and dark value of a colour token.
    static func valore(_ nome: String) -> [String: String]? {
        colori.first { $0["name"] as? String == nome }?["value"] as? [String: String]
    }

    static var stili: [[String: Any]] {
        let gruppi = (json["type"] as? [String: Any])?["groups"] as? [[String: Any]] ?? []
        return gruppi.flatMap { $0["styles"] as? [[String: Any]] ?? [] }
    }

    /// `"22px"` → 22, `"0.4"` → 0.4.
    static func numero(_ valore: Any?) -> Double? {
        guard let testo = valore as? String else { return nil }
        return Double(testo.hasSuffix("px") ? String(testo.dropLast(2)) : testo)
    }
}

/// An 8-bit sRGB colour with alpha.
struct RGBA: Equatable, CustomStringConvertible {
    let r, g, b, a: Int

    /// From `#rrggbb` or `#rrggbbaa`.
    init?(esadecimale: String) {
        let cifre = Array(esadecimale.dropFirst())
        guard esadecimale.hasPrefix("#"), cifre.count == 6 || cifre.count == 8 else { return nil }
        let valori = stride(from: 0, to: cifre.count, by: 2).compactMap { Int(String(cifre[$0...$0 + 1]), radix: 16) }
        guard valori.count == cifre.count / 2 else { return nil }
        (r, g, b, a) = (valori[0], valori[1], valori[2], valori.count == 4 ? valori[3] : 255)
    }

    /// As the asset catalog resolves `gettone` in `schema`.
    init(_ gettone: Gettone, _ schema: ColorScheme) {
        var ambiente = EnvironmentValues()
        ambiente.colorScheme = schema
        let c = gettone.colore.resolve(in: ambiente)
        func byte(_ v: Float) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        (r, g, b, a) = (byte(c.red), byte(c.green), byte(c.blue), byte(c.opacity))
    }

    var description: String { String(format: "#%02x%02x%02x%02x", r, g, b, a) }

    /// WCAG 2.1 relative luminance.
    var luminanza: Double {
        func lineare(_ v: Int) -> Double {
            let c = Double(v) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lineare(r) + 0.7152 * lineare(g) + 0.0722 * lineare(b)
    }

    /// WCAG 2.1 contrast ratio, for opaque colours.
    func contrasto(_ altro: RGBA) -> Double {
        let (l1, l2) = (max(luminanza, altro.luminanza), min(luminanza, altro.luminanza))
        return (l1 + 0.05) / (l2 + 0.05)
    }
}
