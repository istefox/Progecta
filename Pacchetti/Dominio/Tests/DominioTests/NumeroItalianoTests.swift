import Foundation
import Testing
@testable import Dominio

private func decimale(_ testo: String) -> Decimal {
    Decimal(string: testo, locale: Locale(identifier: "en_US_POSIX"))!
}

@Suite("Reverse reading of Italian-format numbers")
struct NumeroItalianoTests {
    @Test("Examples of ticket 0.7 point 2, without unit", arguments: [
        ("3,14", "3.14"), ("1.250", "1250"), ("1.250,5", "1250.5"),
    ])
    func senzaUnita(testo: String, atteso: String) {
        #expect(NumeroItaliano.leggi(testo) == NumeroLetto(valore: decimale(atteso), unita: nil))
    }

    @Test("Examples of ticket 0.7 point 2, with unit", arguments: [
        ("97,4 %", "97.4", "%"), ("3.000 giri/min", "3000", "giri/min"), ("50 Hz", "50", "Hz"),
    ])
    func conUnita(testo: String, atteso: String, unita: String) {
        #expect(NumeroItaliano.leggi(testo) == NumeroLetto(valore: decimale(atteso), unita: unita))
    }

    @Test("Normal, non-breaking and narrow non-breaking spaces before the unit")
    func spazi() {
        let attesoHz = NumeroLetto(valore: 50, unita: "Hz")
        #expect(NumeroItaliano.leggi("50 Hz") == attesoHz)
        #expect(NumeroItaliano.leggi("50\u{00A0}Hz") == attesoHz)
        #expect(NumeroItaliano.leggi("50\u{202F}Hz") == attesoHz)
        #expect(NumeroItaliano.leggi("50Hz") == attesoHz)
        #expect(NumeroItaliano.leggi("  97,4\u{00A0}%  ") == NumeroLetto(valore: decimale("97.4"), unita: "%"))
    }

    @Test("Other units of the design examples")
    func altreUnita() {
        #expect(NumeroItaliano.leggi("375 kg") == NumeroLetto(valore: 375, unita: "kg"))
        #expect(NumeroItaliano.leggi("3,68 kN") == NumeroLetto(valore: decimale("3.68"), unita: "kN"))
        #expect(NumeroItaliano.leggi("780 N/mm") == NumeroLetto(valore: 780, unita: "N/mm"))
        #expect(NumeroItaliano.leggi("12,50\u{00A0}€") == NumeroLetto(valore: decimale("12.5"), unita: "€"))
    }

    @Test("Large numbers, zero, negative numbers")
    func valoriParticolari() {
        #expect(NumeroItaliano.leggi("1.250.000")?.valore == 1_250_000)
        #expect(NumeroItaliano.leggi("1250000")?.valore == 1_250_000)
        #expect(NumeroItaliano.leggi("0")?.valore == 0)
        #expect(NumeroItaliano.leggi("0,5")?.valore == decimale("0.5"))
        #expect(NumeroItaliano.leggi("-3,14")?.valore == decimale("-3.14"))
        #expect(NumeroItaliano.leggi("\u{2212}1.250")?.valore == -1250)
    }

    @Test("Text that is not a number gives no value", arguments: [
        "", " ", "abc", "Hz", "%", "-", ",", ".", "tre", "N/D", "circa 50", "50 Hz 3", "5 0",
        "50 Hz!", "3,14,15", "1e3",
    ])
    func nonNumerico(testo: String) {
        #expect(NumeroItaliano.leggi(testo) == nil)
    }

    @Test("Ambiguous text gives no value, never an invented number", arguments: [
        "12.50", "1.25", "1,250.5", "1.2.3", "1.2500", "1234.567", ",5", "5,", "0.500", "01.250",
        "1..250", "1.250.", ".250",
    ])
    func ambiguo(testo: String) {
        #expect(NumeroItaliano.leggi(testo) == nil)
    }

    @Test("More digits than Decimal holds give no value, never a rounded number", arguments: [
        "123456789012345678901234567890123456789012345678901234567890",
        "123.456.789.012.345.678.901.234.567.890.123.456.789.012.345.678.901.234.567.890",
        "99999999999999999999999999999999999999,5",
        "0,999999999999999999999999999999999999999",
        "-123456789012345678901234567890123456789012345678901234567890 Hz",
    ])
    func cifrePerse(testo: String) {
        #expect(NumeroItaliano.leggi(testo) == nil)
    }

    @Test("Long numbers Decimal holds exactly are read in full")
    func numeriLunghiEsatti() {
        let letto = NumeroItaliano.leggi("12345678901234567890123456789012345678")
        #expect(letto?.valore == Decimal(string: "12345678901234567890123456789012345678"))
        #expect(NumeroItaliano.leggi("1" + String(repeating: "0", count: 100))?.valore == Decimal(string: "1e100"))
        #expect(NumeroItaliano.leggi("0,000000000000000000000000000000000000000000000001")?.valore
                == Decimal(string: "1e-48"))
        #expect(NumeroItaliano.leggi("1.250,500 Hz")?.valore == Decimal(string: "1250.5"))
        // 39 digits still fit when the mantissa stays below 2^128 (about 3,4e38).
        #expect(NumeroItaliano.leggi("0,123456789012345678901234567890123456789")?.valore
                == Decimal(string: "0.123456789012345678901234567890123456789"))
        #expect(NumeroItaliano.leggi("0,0")?.valore == 0)
        #expect(NumeroItaliano.leggi("-0")?.valore == 0)
    }
}
