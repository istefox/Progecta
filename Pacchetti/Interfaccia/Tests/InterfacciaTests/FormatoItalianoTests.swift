import Foundation
import Testing
import Dominio
@testable import Interfaccia

/// Non-breaking space, written as an escape so the expected texts are readable character by
/// character.
private let nbsp = "\u{00A0}"
private let roma = TimeZone(identifier: "Europe/Rome")!
private let utc = TimeZone(identifier: "UTC")!

/// An instant given in UTC, as stored (prompt §7.1 rule 9).
private func istanteUTC(_ anno: Int, _ mese: Int, _ giorno: Int, _ ora: Int = 0, _ minuto: Int = 0) -> Date {
    var calendario = Calendar(identifier: .gregorian)
    calendario.timeZone = utc
    return calendario.date(from: DateComponents(year: anno, month: mese, day: giorno, hour: ora, minute: minuto))!
}

private func decimale(_ testo: String) -> Decimal {
    Decimal(string: testo, locale: Locale(identifier: "en_US_POSIX"))!
}

@Suite("Examples of the ticket 0.7 table, character by character")
struct EsempiDellaTabellaTests {
    @Test("Decimal number", arguments: [
        ("3.14", 2, "3,14"), ("97.4", 1, "97,4"), ("0.5", 1, "0,5"),
    ])
    func numeroDecimale(valore: String, decimali: Int, atteso: String) {
        #expect(FormatoItaliano.numero(decimale(valore), decimali: decimali) == atteso)
        #expect(FormatoItaliano.numero(Double(valore)!, decimali: decimali) == atteso)
    }

    @Test("Integer and thousands", arguments: [(1250, "1.250"), (3000, "3.000"), (12, "12")])
    func intero(valore: Int, atteso: String) {
        #expect(FormatoItaliano.intero(valore) == atteso)
    }

    @Test("Date, short date, time, date and time in Europe/Rome")
    func date() {
        // 10/12/2026 13:15 in Rome (CET, UTC+1) is 12:15 UTC.
        let istante = istanteUTC(2026, 12, 10, 12, 15)
        #expect(FormatoItaliano.data(istante, fuso: roma) == "10/12/2026")
        #expect(FormatoItaliano.data(istanteUTC(2026, 12, 1, 9), fuso: roma) == "01/12/2026")
        #expect(FormatoItaliano.dataBreve(istanteUTC(2026, 12, 2, 9), fuso: roma) == "02/12")
        #expect(FormatoItaliano.ora(istante, fuso: roma) == "13:15")
        #expect(FormatoItaliano.ora(istanteUTC(2026, 12, 10, 8, 5), fuso: roma) == "09:05")
        #expect(FormatoItaliano.dataOra(istante, fuso: roma) == "10/12/2026 13:15")
    }

    @Test("Units, with a non-breaking space")
    func unita() {
        #expect(FormatoItaliano.unita(50, unita: "Hz") == "50\(nbsp)Hz")
        #expect(FormatoItaliano.unita(97.4, decimali: 1, unita: "%") == "97,4\(nbsp)%")
        #expect(FormatoItaliano.unita(3000, unita: "giri/min") == "3.000\(nbsp)giri/min")
        #expect(FormatoItaliano.unita(375, unita: "kg") == "375\(nbsp)kg")
        #expect(FormatoItaliano.unita(3.68, decimali: 2, unita: "kN") == "3,68\(nbsp)kN")
        #expect(FormatoItaliano.unita(4.7, decimali: 1, unita: "mm") == "4,7\(nbsp)mm")
        #expect(FormatoItaliano.unita(780, unita: "N/mm") == "780\(nbsp)N/mm")
        #expect(FormatoItaliano.unita(decimale("3.68"), decimali: 2, unita: "kN") == "3,68\(nbsp)kN")
    }

    @Test("Euro from integer cents", arguments: [(1000, "10,00"), (1250, "12,50"), (125_000, "1.250,00")])
    func euro(centesimi: Int, atteso: String) {
        #expect(FormatoItaliano.euro(centesimi: centesimi) == atteso + nbsp + "€")
    }

    @Test("Waiting days", arguments: [(3, "da 3 g"), (1, "da 1 g")])
    func giorniDiAttesa(giorni: Int, atteso: String) {
        #expect(FormatoItaliano.giorniDiAttesa(giorni) == atteso)
    }

    @Test("Waiting days from dates, now as parameter")
    func giorniDiAttesaDaDate() {
        let dal = istanteUTC(2026, 12, 7, 9)
        let adesso = istanteUTC(2026, 12, 10, 8)
        #expect(FormatoItaliano.giorniDiAttesa(dal: dal, adesso: adesso, fuso: roma) == "da 3 g")
    }

    @Test("Giro text from the catalog")
    func giro() {
        #expect(FormatoItaliano.giro(2) == "giro 2")
    }
}

@Suite("Formatter edge cases")
struct CasiLimiteTests {
    @Test("Zero")
    func zero() {
        #expect(FormatoItaliano.numero(0.0, decimali: 1) == "0,0")
        #expect(FormatoItaliano.numero(0.0, decimali: 0) == "0")
        #expect(FormatoItaliano.intero(0) == "0")
        #expect(FormatoItaliano.unita(0, unita: "Hz") == "0\(nbsp)Hz")
    }

    @Test("Negative numbers")
    func negativi() {
        #expect(FormatoItaliano.numero(-3.14, decimali: 2) == "-3,14")
        #expect(FormatoItaliano.intero(-1250) == "-1.250")
        #expect(FormatoItaliano.numero(decimale("-1250.5"), decimali: 1) == "-1.250,5")
        #expect(FormatoItaliano.euro(centesimi: -1250) == "-12,50\(nbsp)€")
    }

    @Test("A negative value that rounds to zero has no sign")
    func menoZero() {
        #expect(FormatoItaliano.numero(-0.04, decimali: 1) == "0,0")
        #expect(FormatoItaliano.numero(-0.4, decimali: 0) == "0")
    }

    @Test("Rounding half away from zero at the requested decimal")
    func arrotondamento() {
        #expect(FormatoItaliano.numero(97.45, decimali: 1) == "97,5")
        #expect(FormatoItaliano.numero(decimale("97.45"), decimali: 1) == "97,5")
        #expect(FormatoItaliano.numero(-97.45, decimali: 1) == "-97,5")
        #expect(FormatoItaliano.numero(97.44, decimali: 1) == "97,4")
        #expect(FormatoItaliano.numero(0.125, decimali: 2) == "0,13")
        #expect(FormatoItaliano.numero(2.5, decimali: 0) == "3")
        #expect(FormatoItaliano.numero(9.99, decimali: 1) == "10,0")
        #expect(FormatoItaliano.numero(999.96, decimali: 1) == "1.000,0")
    }

    @Test("Padding of decimals")
    func decimaliRiempiti() {
        #expect(FormatoItaliano.numero(3.0, decimali: 2) == "3,00")
        #expect(FormatoItaliano.numero(0.05, decimali: 2) == "0,05")
        #expect(FormatoItaliano.numero(0.5, decimali: 3) == "0,500")
    }

    @Test("Large numbers")
    func numeriGrandi() {
        #expect(FormatoItaliano.intero(1_250_000) == "1.250.000")
        #expect(FormatoItaliano.numero(1_250_000.0, decimali: 0) == "1.250.000")
        #expect(FormatoItaliano.numero(1_250_000.5, decimali: 1) == "1.250.000,5")
        #expect(FormatoItaliano.euro(centesimi: 125_000_000) == "1.250.000,00\(nbsp)€")
        #expect(FormatoItaliano.intero(100) == "100")
        #expect(FormatoItaliano.intero(1000) == "1.000")
        #expect(FormatoItaliano.intero(100_000) == "100.000")
    }

    @Test("Doubles that Swift writes in exponent form")
    func formaEsponenziale() {
        #expect(FormatoItaliano.numero(0.00005, decimali: 5) == "0,00005")
        #expect(FormatoItaliano.numero(0.00005, decimali: 4) == "0,0001")
        #expect(FormatoItaliano.numero(1e16, decimali: 0) == "10.000.000.000.000.000")
        #expect(FormatoItaliano.numero(1.5e20, decimali: 1) == "150.000.000.000.000.000.000,0")
    }

    @Test("Non-finite doubles give no text, never an invented number")
    func nonFiniti() {
        #expect(FormatoItaliano.numero(Double.nan, decimali: 1) == "")
        #expect(FormatoItaliano.numero(Double.infinity, decimali: 0) == "")
        #expect(FormatoItaliano.unita(-Double.infinity, decimali: 1, unita: "Hz") == "")
    }

    @Test("0,5")
    func zeroVirgolaCinque() {
        #expect(FormatoItaliano.numero(0.5, decimali: 1) == "0,5")
    }

    @Test("Cents 0 and 5")
    func centesimi() {
        #expect(FormatoItaliano.euro(centesimi: 0) == "0,00\(nbsp)€")
        #expect(FormatoItaliano.euro(centesimi: 5) == "0,05\(nbsp)€")
        #expect(FormatoItaliano.euro(centesimi: 50) == "0,50\(nbsp)€")
    }

    @Test("A date across midnight between UTC and Europe/Rome")
    func mezzanotte() {
        // 23:30 UTC on 09/12 is 00:30 on 10/12 in Rome.
        let istante = istanteUTC(2026, 12, 9, 23, 30)
        #expect(FormatoItaliano.dataOra(istante, fuso: utc) == "09/12/2026 23:30")
        #expect(FormatoItaliano.dataOra(istante, fuso: roma) == "10/12/2026 00:30")
        #expect(FormatoItaliano.dataBreve(istante, fuso: roma) == "10/12")
        // 31/12 23:30 UTC is already the next year in Rome.
        #expect(FormatoItaliano.data(istanteUTC(2026, 12, 31, 23, 30), fuso: roma) == "01/01/2027")
    }

    @Test("Daylight saving time changes in Europe/Rome")
    func oraLegale() {
        // 29/03/2026: at 01:00 UTC Rome goes from UTC+1 to UTC+2.
        #expect(FormatoItaliano.dataOra(istanteUTC(2026, 3, 29, 0, 30), fuso: roma) == "29/03/2026 01:30")
        #expect(FormatoItaliano.dataOra(istanteUTC(2026, 3, 29, 1, 30), fuso: roma) == "29/03/2026 03:30")
        // 25/10/2026: at 01:00 UTC Rome goes back from UTC+2 to UTC+1, 02:30 happens twice.
        #expect(FormatoItaliano.ora(istanteUTC(2026, 10, 25, 0, 30), fuso: roma) == "02:30")
        #expect(FormatoItaliano.ora(istanteUTC(2026, 10, 25, 1, 30), fuso: roma) == "02:30")
        // Summer time: 13:15 in Rome is 11:15 UTC.
        #expect(FormatoItaliano.ora(istanteUTC(2026, 7, 10, 11, 15), fuso: roma) == "13:15")
    }

    @Test("Waiting days count calendar days in the time zone, across DST changes")
    func giorniConOraLegale() {
        // Midnight 29/03 to midnight 30/03 in Rome: 23 hours, one day.
        let dal = istanteUTC(2026, 3, 28, 23)
        let adesso = istanteUTC(2026, 3, 29, 22)
        #expect(FormatoItaliano.giorniTrascorsi(dal: dal, adesso: adesso, fuso: roma) == 1)
        // Midnight 25/10 to midnight 26/10 in Rome: 25 hours, one day.
        #expect(FormatoItaliano.giorniTrascorsi(
            dal: istanteUTC(2026, 10, 24, 22), adesso: istanteUTC(2026, 10, 25, 23), fuso: roma) == 1)
        // 28/03 12:00 to 30/03 08:00 in Rome: two calendar days.
        #expect(FormatoItaliano.giorniDiAttesa(
            dal: istanteUTC(2026, 3, 28, 11), adesso: istanteUTC(2026, 3, 30, 6), fuso: roma) == "da 2 g")
    }

    @Test("Waiting days across midnight depend on the time zone")
    func giorniEFuso() {
        // 09/12 22:00 UTC to 09/12 23:30 UTC: same day in UTC, next day in Rome.
        let dal = istanteUTC(2026, 12, 9, 22)
        let adesso = istanteUTC(2026, 12, 9, 23, 30)
        #expect(FormatoItaliano.giorniTrascorsi(dal: dal, adesso: adesso, fuso: utc) == 0)
        #expect(FormatoItaliano.giorniTrascorsi(dal: dal, adesso: adesso, fuso: roma) == 1)
    }

    @Test("Waiting days at zero, and a dal later than now")
    func giorniAZero() {
        let adesso = istanteUTC(2026, 12, 10, 12)
        #expect(FormatoItaliano.giorniDiAttesa(0) == "da 0 g")
        #expect(FormatoItaliano.giorniDiAttesa(dal: istanteUTC(2026, 12, 10, 8), adesso: adesso, fuso: roma) == "da 0 g")
        #expect(FormatoItaliano.giorniDiAttesa(dal: istanteUTC(2026, 12, 12, 8), adesso: adesso, fuso: roma) == "da 0 g")
    }
}

@Suite("Extreme precisions and values: no crash, no malformed text")
struct ValoriEstremiTests {
    /// Italian number: optional minus, thousands groups, optional comma and digits.
    static func benFormato(_ testo: String) -> Bool {
        testo.range(of: #"^-?(0|[1-9][0-9]{0,2}(\.[0-9]{3})*)(,[0-9]+)?$"#, options: .regularExpression) != nil
    }

    @Test("decimali above Int16 (32768) and huge are clamped, never a trap",
          arguments: [32_767, 32_768, 100_000, Int.max])
    func decimaliEnormi(decimali: Int) {
        let atteso = "97," + "45" + String(repeating: "0", count: FormatoItaliano.decimaliMassimi - 2)
        #expect(FormatoItaliano.numero(Decimal(string: "97.45")!, decimali: decimali) == atteso)
        #expect(FormatoItaliano.numero(97.45, decimali: decimali) == atteso)
    }

    @Test("Negative decimali, Int.min included, mean 0", arguments: [-1, -32_769, Int.min])
    func decimaliNegativi(decimali: Int) {
        #expect(FormatoItaliano.numero(Decimal(string: "97.45")!, decimali: decimali) == "97")
    }

    @Test("decimaliMassimi is honoured exactly")
    func decimaliAlMassimo() {
        let testo = FormatoItaliano.numero(Decimal(1), decimali: FormatoItaliano.decimaliMassimi)
        #expect(testo == "1," + String(repeating: "0", count: 38))
    }

    @Test("1e127 with 2 decimals: the old scaling overflowed to NaN, now a full number")
    func moltoGrande() {
        let valore = Decimal(string: "1e127")!
        let testo = FormatoItaliano.numero(valore, decimali: 2)
        #expect(Self.benFormato(testo))
        #expect(testo == "10" + String(repeating: ".000", count: 42) + ",00")
        #expect(FormatoItaliano.unita(valore, decimali: 2, unita: "Hz").hasSuffix("\u{00A0}Hz"))
    }

    @Test("Extreme Decimals give well-formed text or nothing, never NaN or exponent", arguments: [
        "1e127", "-1e127", "9.99e127", "1e-127", "-1e-127", "123456789012345678901234567890123456789",
    ])
    func decimaliEstremi(testo: String) {
        let valore = Decimal(string: testo, locale: Locale(identifier: "en_US_POSIX"))!
        for decimali in [0, 1, 2, 10, 38, 32_768] {
            let risultato = FormatoItaliano.numero(valore, decimali: decimali)
            #expect(risultato.isEmpty || Self.benFormato(risultato), "\(testo) @ \(decimali): \(risultato)")
        }
    }

    @Test("Decimal NaN gives an empty string, unit included")
    func decimaleNaN() {
        #expect(FormatoItaliano.numero(Decimal.nan, decimali: 2) == "")
        #expect(FormatoItaliano.unita(Decimal.nan, decimali: 2, unita: "Hz") == "")
    }

    @Test("Finite doubles outside the range of Decimal give an empty string",
          arguments: [1e300, -1e300, Double.greatestFiniteMagnitude, 5e-200, Double.leastNonzeroMagnitude])
    func doubleFuoriIntervallo(valore: Double) {
        #expect(FormatoItaliano.numero(valore, decimali: 2) == "")
        #expect(FormatoItaliano.unita(valore, decimali: 2, unita: "Hz") == "")
    }

    @Test("Int extremes for integers and euro")
    func interiEstremi() {
        #expect(FormatoItaliano.intero(Int.max) == "9.223.372.036.854.775.807")
        #expect(FormatoItaliano.intero(Int.min) == "-9.223.372.036.854.775.808")
        #expect(FormatoItaliano.euro(centesimi: Int.max) == "92.233.720.368.547.758,07\u{00A0}€")
        #expect(FormatoItaliano.euro(centesimi: Int.min) == "-92.233.720.368.547.758,08\u{00A0}€")
    }
}

@Suite("Reverse reading round trip: format, read back, same number")
struct GiroCompletoTests {
    @Test("Decimal numbers", arguments: [
        ("3.14", 2), ("97.4", 1), ("0.5", 1), ("1250.5", 1), ("1250000", 0), ("-3.14", 2),
        ("0", 0), ("0.05", 2), ("12", 0), ("999999.99", 2),
    ])
    func numeri(valore: String, decimali: Int) {
        let numero = decimale(valore)
        let testo = FormatoItaliano.numero(numero, decimali: decimali)
        #expect(NumeroItaliano.leggi(testo)?.valore == numero, "\(testo)")
    }

    @Test("Integers", arguments: [0, 12, 1250, 3000, 1_250_000, -1250])
    func interi(valore: Int) {
        #expect(NumeroItaliano.leggi(FormatoItaliano.intero(valore))?.valore == Decimal(valore))
    }

    @Test("Values with units")
    func conUnita() {
        let testo = FormatoItaliano.unita(3000, unita: "giri/min")
        #expect(NumeroItaliano.leggi(testo) == NumeroLetto(valore: 3000, unita: "giri/min"))
        let percentuale = FormatoItaliano.unita(97.4, decimali: 1, unita: "%")
        #expect(NumeroItaliano.leggi(percentuale) == NumeroLetto(valore: decimale("97.4"), unita: "%"))
    }

    @Test("Euro amounts", arguments: [0, 5, 1000, 1250, 125_000])
    func euro(centesimi: Int) {
        let letto = NumeroItaliano.leggi(FormatoItaliano.euro(centesimi: centesimi))
        #expect(letto?.valore == Decimal(centesimi) / 100)
        #expect(letto?.unita == "€")
    }
}
