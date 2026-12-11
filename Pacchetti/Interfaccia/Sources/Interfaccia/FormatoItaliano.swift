import Foundation

/// The single place where numbers, dates, times, units, euro amounts and waiting days become
/// text (prompt §2 rule 8, design prompt §9 rules 1 and 2).
///
/// Every function is pure and always returns Italian format, whatever the language and region
/// of the device: digits, separators and padding are built by hand, never through
/// `NumberFormatter`, `FormatStyle` or `Locale.current`. Dates arrive in UTC (prompt §7.1
/// rule 9) and are shown in the time zone passed as parameter; "now" is a parameter too, so
/// there is no hidden clock.
///
/// Rounding: half away from zero on the decimal value (`97,45` at one decimal is `97,5`,
/// `-97,45` is `-97,5`). A `Double` is first turned into its shortest decimal form (`97.45`),
/// so binary noise does not move the result. A value that rounds to zero has no sign (`0,0`,
/// never `-0,0`).
public enum FormatoItaliano {
    /// Space between a value and its unit or the euro sign: non-breaking, U+00A0.
    public static let spazioUnita = "\u{00A0}"

    /// Minus sign for negative numbers: hyphen-minus, as in Italian CLDR.
    static let meno = "-"

    // MARK: - Numbers

    /// Most digits after the comma: the significant digits a `Decimal` holds. A smaller
    /// `decimali` is used as given, a negative one as 0, a larger one as this value.
    public static let decimaliMassimi = 38

    /// Decimal number with `decimali` digits after the comma and `.` between thousands:
    /// `3,14`, `97,4`, `0,5`, `1.250,00`.
    ///
    /// `decimali` is clamped to `0...decimaliMassimi`. A NaN value, or a rounding that
    /// overflows, gives an empty string: never an invented or malformed number.
    public static func numero(_ valore: Decimal, decimali: Int) -> String {
        guard !valore.isNaN else { return "" }
        let cifreDecimali = min(max(0, decimali), decimaliMassimi)
        var origine = valore
        var arrotondato = Decimal()
        NSDecimalRound(&arrotondato, &origine, cifreDecimali, .plain)
        guard !arrotondato.isNaN else { return "" }

        let negativo = arrotondato < 0
        let assoluto = negativo ? -arrotondato : arrotondato
        // `Decimal` writes itself with plain digits and `.`, never in exponent form. After the
        // rounding above it has at most `cifreDecimali` digits after the point.
        let parti = assoluto.description.split(separator: ".", omittingEmptySubsequences: false)
        guard parti.count <= 2,
              let intera = parti.first, !intera.isEmpty,
              parti.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }) else { return "" }
        let frazione = parti.count == 2 ? parti[1] : ""
        guard frazione.count <= cifreDecimali else { return "" }

        var testo = conPuntiMigliaia(String(intera))
        if cifreDecimali > 0 {
            testo += "," + frazione + String(repeating: "0", count: cifreDecimali - frazione.count)
        }
        return (negativo && assoluto != 0 ? meno : "") + testo
    }

    /// Decimal number from a `Double`, read through its shortest decimal form.
    /// A non-finite value (NaN, infinity) or one outside the range of `Decimal` (`1e300`)
    /// gives an empty string: never an invented number.
    public static func numero(_ valore: Double, decimali: Int) -> String {
        guard let decimale = decimale(valore) else { return "" }
        return numero(decimale, decimali: decimali)
    }

    /// Integer with `.` between thousands, always, four digits included: `12`, `1.250`,
    /// `3.000`, `1.250.000`.
    public static func intero(_ valore: Int) -> String {
        let cifre = String(valore.magnitude)
        return (valore < 0 ? meno : "") + conPuntiMigliaia(cifre)
    }

    // MARK: - Units and euro

    /// Value, non-breaking space, unit: `50 Hz`, `97,4 %`, `3,68 kN`. A value `numero` cannot
    /// write gives an empty string, without the unit.
    public static func unita(_ valore: Decimal, decimali: Int, unita simbolo: String) -> String {
        let testo = numero(valore, decimali: decimali)
        return testo.isEmpty ? "" : testo + spazioUnita + simbolo
    }

    /// Value from a `Double`, non-breaking space, unit. A value `numero` cannot write gives
    /// an empty string, without the unit.
    public static func unita(_ valore: Double, decimali: Int, unita simbolo: String) -> String {
        let testo = numero(valore, decimali: decimali)
        return testo.isEmpty ? "" : testo + spazioUnita + simbolo
    }

    /// Integer value, non-breaking space, unit: `3.000 giri/min`, `375 kg`.
    public static func unita(_ valore: Int, unita simbolo: String) -> String {
        intero(valore) + spazioUnita + simbolo
    }

    /// Euro amount from integer cents (prompt §7.1 rule 8), two decimals, non-breaking space,
    /// sign after: `10,00 €`, `0,05 €`, `1.250,00 €`.
    public static func euro(centesimi: Int) -> String {
        let assoluto = centesimi.magnitude
        let euro = conPuntiMigliaia(String(assoluto / 100))
        let resto = assoluto % 100
        let centesimiTesto = resto < 10 ? "0\(resto)" : "\(resto)"
        return (centesimi < 0 ? meno : "") + euro + "," + centesimiTesto + spazioUnita + "€"
    }

    // MARK: - Dates and times

    /// Day/month/year in `fuso`: `10/12/2026`, `01/12/2026`.
    public static func data(_ istante: Date, fuso: TimeZone) -> String {
        let c = componenti(istante, fuso: fuso)
        return "\(dueCifre(c.day))/\(dueCifre(c.month))/\(quattroCifre(c.year))"
    }

    /// Day/month without year in `fuso`, as in "dal 02/12": `02/12`.
    public static func dataBreve(_ istante: Date, fuso: TimeZone) -> String {
        let c = componenti(istante, fuso: fuso)
        return "\(dueCifre(c.day))/\(dueCifre(c.month))"
    }

    /// 24-hour time in `fuso`: `13:15`, `09:05`.
    public static func ora(_ istante: Date, fuso: TimeZone) -> String {
        let c = componenti(istante, fuso: fuso)
        return "\(dueCifre(c.hour)):\(dueCifre(c.minute))"
    }

    /// Date, space, time in `fuso`: `10/12/2026 13:15`.
    public static func dataOra(_ istante: Date, fuso: TimeZone) -> String {
        data(istante, fuso: fuso) + " " + ora(istante, fuso: fuso)
    }

    // MARK: - Waiting days

    /// Calendar days from `dal` to `adesso`, counted as midnights crossed in `fuso` (never
    /// seconds divided by 86400, so a daylight saving change does not lose or add a day).
    /// A `dal` later than `adesso` counts as 0. Working days are out of scope (Step 2).
    public static func giorniTrascorsi(dal: Date, adesso: Date, fuso: TimeZone) -> Int {
        let calendario = calendario(fuso)
        let inizio = calendario.startOfDay(for: dal)
        let fine = calendario.startOfDay(for: adesso)
        let giorni = calendario.dateComponents([.day], from: inizio, to: fine).day ?? 0
        return max(0, giorni)
    }

    /// Waiting days, abbreviated, from the string catalog: `da 3 g`, `da 1 g`, `da 0 g`.
    /// Always `g`, singular and plural alike (decision of 2026-12-11, ticket 0.7).
    public static func giorniDiAttesa(_ giorni: Int) -> String {
        Testi.risolvi(Testi.Formattatori.giorniDiAttesa(giorni))
    }

    /// Waiting days from `dal` to `adesso` in `fuso`: `da 3 g`.
    public static func giorniDiAttesa(dal: Date, adesso: Date, fuso: TimeZone) -> String {
        giorniDiAttesa(giorniTrascorsi(dal: dal, adesso: adesso, fuso: fuso))
    }

    /// Giro of phases 4 and 5, from the string catalog: `giro 2`.
    public static func giro(_ numero: Int) -> String {
        Testi.risolvi(Testi.Formattatori.giro(numero))
    }

    // MARK: - Helpers

    /// Shortest decimal form of a `Double` (`97.45`, not `97.4500000000000028…`), or `nil`
    /// when the value is not finite or outside the range of `Decimal`. Swift writes very small
    /// and very large values in exponent form (`5e-05`, `1e+16`), which `Decimal(string:)`
    /// reads exactly.
    static func decimale(_ valore: Double) -> Decimal? {
        guard valore.isFinite,
              let risultato = Decimal(string: "\(valore)", locale: Locale(identifier: "en_US_POSIX")),
              !risultato.isNaN else { return nil }
        return risultato
    }

    /// `1250000` → `1.250.000`. Input: ASCII digits only.
    static func conPuntiMigliaia(_ cifre: String) -> String {
        var risultato = ""
        for (indice, cifra) in cifre.enumerated() {
            if indice > 0, (cifre.count - indice) % 3 == 0 { risultato += "." }
            risultato.append(cifra)
        }
        return risultato.isEmpty ? "0" : risultato
    }

    static func calendario(_ fuso: TimeZone) -> Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = fuso
        calendario.locale = Locale(identifier: "it_IT")
        return calendario
    }

    static func componenti(_ istante: Date, fuso: TimeZone) -> DateComponents {
        calendario(fuso).dateComponents([.year, .month, .day, .hour, .minute], from: istante)
    }

    static func dueCifre(_ valore: Int?) -> String {
        let v = valore ?? 0
        return v < 10 ? "0\(v)" : "\(v)"
    }

    static func quattroCifre(_ valore: Int?) -> String {
        let testo = "\(valore ?? 0)"
        return String(repeating: "0", count: max(0, 4 - testo.count)) + testo
    }
}
