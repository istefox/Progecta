import Foundation

/// A number read from Italian-formatted text, with its unit when one follows it.
public struct NumeroLetto: Hashable, Sendable {
    /// The value, exact: no binary rounding.
    public let valore: Decimal
    /// The unit written after the number (`%`, `Hz`, `giri/min`), `nil` when there is none.
    public let unita: String?

    public init(valore: Decimal, unita: String? = nil) {
        self.valore = valore
        self.unita = unita
    }
}

/// Reverse reading of numbers written in Italian format: from text to number (prompt §2 rule 8).
///
/// It lives in `Dominio`, not in `Interfaccia` with the display formatters, because the rule of
/// candidate values (prompt §8) is a pure `Dominio` rule and `Dominio` may not import
/// `Interfaccia` (prompt §6: dependencies point downward only). Decision of 2026-12-11 (team
/// run, ticket 0.7).
///
/// Accepted form, and nothing else:
///
/// - optional sign `-` (hyphen-minus) or `−` (U+2212);
/// - integer part: either plain digits (`1250`), or groups of three digits separated by `.`
///   whose first group has one to three digits and does not start with `0` (`1.250`,
///   `1.250.000`);
/// - optional decimal part: `,` followed by at least one digit (`3,14`, `1.250,5`);
/// - optional unit, after zero or more spaces (normal space, non-breaking space U+00A0, narrow
///   non-breaking space U+202F): letters and the signs `%`, `°`, `/`, `²`, `³`, `·`, `€`
///   (`97,4 %`, `3.000 giri/min`, `50 Hz`, `780 N/mm`).
///
/// Choice for the ambiguous `1.250`: in Italian format the dot only ever separates thousands,
/// so `1.250` is 1250, never 1,25. Any dot that does not sit before exactly three digits makes
/// the text ambiguous (`12.50`, `1.25`, `1,250.5`) and nothing is returned. A first group
/// starting with `0` (`0.500`, `01.250`) reads like an English decimal and is also rejected.
///
/// Text that is not a number, or is ambiguous, returns `nil`: never an invented number. The
/// same holds for a number `Decimal` cannot hold exactly (more than 38 significant digits).
public enum NumeroItaliano {
    /// Spaces accepted between the value and the unit.
    static let spazi: Set<Character> = [" ", "\u{00A0}", "\u{202F}"]

    /// Signs accepted in a unit, besides letters.
    static let segniUnita: Set<Character> = ["%", "°", "/", "²", "³", "·", "€"]

    /// Reads `testo`, trimmed of surrounding whitespace. Returns `nil` for text that is not an
    /// Italian-format number optionally followed by a unit.
    public static func leggi(_ testo: String) -> NumeroLetto? {
        let pulito = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        var resto = Substring(pulito)

        var negativo = false
        if let primo = resto.first, primo == "-" || primo == "\u{2212}" {
            negativo = true
            resto = resto.dropFirst()
        }

        let parteNumerica = resto.prefix { $0.isASCII && ($0.isNumber || $0 == "." || $0 == ",") }
        resto = resto.dropFirst(parteNumerica.count)

        guard let cifre = cifreNormalizzate(parteNumerica) else { return nil }

        let dopoSpazi = resto.drop { spazi.contains($0) }
        var unita: String?
        if !dopoSpazi.isEmpty {
            guard dopoSpazi.allSatisfy({ $0.isLetter || segniUnita.contains($0) }) else { return nil }
            unita = String(dopoSpazi)
        } else if !resto.isEmpty {
            // Trailing spaces only: trimmed above, so this cannot happen; kept for safety.
            return nil
        }

        guard let assoluto = decimaleEsatto(cifre) else { return nil }
        return NumeroLetto(valore: negativo ? -assoluto : assoluto, unita: unita)
    }

    /// `cifre` (`1250.5`, no sign) as a `Decimal`, or `nil` when `Decimal` cannot hold it
    /// exactly. `Decimal(string:)` silently drops digits past its 38 significant ones
    /// (`99999999999999999999999999999999999999.5` becomes `…99`): the value is written back
    /// and compared with the canonical form of the input, so a lost digit is never a number.
    static func decimaleEsatto(_ cifre: String) -> Decimal? {
        guard let valore = Decimal(string: cifre, locale: Locale(identifier: "en_US_POSIX")),
              !valore.isNaN,
              valore.description == formaCanonica(cifre) else { return nil }
        return valore
    }

    /// `cifre` without leading zeros in the integer part and trailing zeros in the decimal
    /// part, as `Decimal.description` writes it: `007.50` → `7.5`, `0.0` → `0`.
    static func formaCanonica(_ cifre: String) -> String {
        let pezzi = cifre.split(separator: ".", omittingEmptySubsequences: false)
        let intera = pezzi[0].drop { $0 == "0" }
        var frazione = pezzi.count == 2 ? Substring(pezzi[1]) : ""
        while frazione.last == "0" { frazione = frazione.dropLast() }
        let testoIntero = intera.isEmpty ? "0" : String(intera)
        return frazione.isEmpty ? testoIntero : testoIntero + "." + frazione
    }

    /// The number part rewritten as `1250.5` (no grouping, `.` as decimal point), or `nil`
    /// when it does not follow the accepted form.
    static func cifreNormalizzate(_ parte: Substring) -> String? {
        let pezzi = parte.split(separator: ",", omittingEmptySubsequences: false)
        guard pezzi.count == 1 || pezzi.count == 2 else { return nil }

        let intera = pezzi[0]
        guard let interaSenzaPunti = parteIntera(intera) else { return nil }

        if pezzi.count == 2 {
            let decimale = pezzi[1]
            guard !decimale.isEmpty, decimale.allSatisfy(\.isNumber) else { return nil }
            return interaSenzaPunti + "." + decimale
        }
        return interaSenzaPunti
    }

    /// Integer part without thousand separators, or `nil` when it is empty or ambiguous.
    static func parteIntera(_ intera: Substring) -> String? {
        guard !intera.isEmpty else { return nil }
        let gruppi = intera.split(separator: ".", omittingEmptySubsequences: false)
        guard gruppi.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }) else { return nil }
        if gruppi.count == 1 { return String(intera) }

        let primo = gruppi[0]
        guard primo.count <= 3, primo.first != "0" else { return nil }
        guard gruppi.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        return gruppi.joined()
    }
}
