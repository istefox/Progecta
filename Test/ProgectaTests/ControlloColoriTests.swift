import Foundation
import Testing

/// "No hand-written colour" rule (ticket 0.6, prompt §4): views take every colour from the
/// tokens of the `Interfaccia` package. The check reports hex values, colours built from
/// components (`Color(red:`, `Color(.sRGB`, `NSColor`/`UIColor`/`CGColor` with components)
/// also through an explicit `.init`, `#colorLiteral`, and named system colours (`.red`,
/// `Color.blue`, `.systemOrange`).
///
/// Comments are ignored, string literals are not: `Color(hex: "#A1B2C3")` is a violation.
/// Files that legitimately hold such text are listed in `Strumenti/eccezioni-colori.txt`,
/// the only place for exceptions.
enum ControlloColori {
    /// A forbidden form: a name for the report and an ICU pattern (`NSRegularExpression`,
    /// which supports the lookbehind Swift `Regex` lacks).
    struct Regola: Sendable {
        let nome: String
        let modello: String
    }

    private static let nomiDiSistema =
        "red|orange|yellow|green|mint|teal|cyan|blue|indigo|purple|pink|brown|gray|grey|black|white"

    static let regole: [Regola] = [
        Regola(nome: "hex value", modello:
            #"(?<![A-Za-z0-9_])#(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{3})(?![A-Za-z0-9_])"#
        ),
        Regola(nome: "hex integer colour", modello:
            #"(?<![A-Za-z0-9_])0x(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6})(?![A-Za-z0-9_])"#
        ),
        Regola(nome: "Color from components", modello:
            #"\bColor(?:\s*\.\s*init)?\s*\(\s*(?:red|white|hue)\s*:|\bColor(?:\s*\.\s*init)?\s*\(\s*\.(?:sRGB|sRGBLinear|displayP3)\b"#
        ),
        Regola(nome: "platform colour from components", modello:
            #"\b(?:NS|UI|CG)Color(?:\s*\.\s*init)?\s*\(\s*(?:red|white|hue|srgbRed|displayP3Red|calibratedRed|calibratedWhite|calibratedHue|deviceRed|deviceWhite|deviceHue|deviceCyan|genericGrayGamma2_2Gray|gray|colorSpace)\s*:"#
        ),
        Regola(nome: "colour literal", modello:
            #"#colorLiteral\s*\("#
        ),
        // An implicit member (`.red`) or a member of a colour type (`Color.red`), not a property
        // of a value (`resolved.red`, a component of `Color.Resolved`).
        Regola(nome: "named system colour", modello:
            #"(?:(?<![A-Za-z0-9_)\]])|(?<=Color))\.(?:\#(nomiDiSistema)|system(?:Red|Orange|Yellow|Green|Mint|Teal|Cyan|Blue|Indigo|Purple|Pink|Brown|Gray|Grey))(?![A-Za-z0-9_])"#
        ),
    ]

    /// Violations of a Swift source, one per match, with its 1-based line.
    static func violazioni(_ sorgente: String, file: String) -> [Violazione] {
        let codice = codiceSenzaCommenti(sorgente)
        var risultato: [Violazione] = []
        let testo = codice as NSString
        for regola in regole {
            guard let espressione = try? NSRegularExpression(pattern: regola.modello) else {
                risultato.append(Violazione(file: file, messaggio: "invalid pattern for \(regola.nome)"))
                continue
            }
            for corrispondenza in espressione.matches(in: codice, range: NSRange(location: 0, length: testo.length)) {
                let prima = testo.substring(to: corrispondenza.range.location)
                let riga = prima.count { $0 == "\n" } + 1
                risultato.append(Violazione(
                    file: "\(file):\(riga)",
                    messaggio: "\(regola.nome) `\(testo.substring(with: corrispondenza.range))`: use a token of Interfaccia"
                ))
            }
        }
        return risultato.sorted { $0.file < $1.file }
    }

    /// The source with comments replaced by spaces and string literals kept. Line breaks are
    /// kept, so line numbers stay right. Comment markers inside strings are not comments.
    static func codiceSenzaCommenti(_ sorgente: String) -> String {
        let c = Array(sorgente.unicodeScalars)
        var risultato = String.UnicodeScalarView()
        var i = 0
        func inizia(_ testo: String, a posizione: Int) -> Bool {
            let s = Array(testo.unicodeScalars)
            guard posizione + s.count <= c.count else { return false }
            return Array(c[posizione..<posizione + s.count]) == s
        }
        while i < c.count {
            if inizia("//", a: i) {
                while i < c.count, c[i] != "\n" { i += 1 }
                risultato.append(" ")
            } else if inizia("/*", a: i) {
                var profondita = 0
                repeat {
                    if inizia("/*", a: i) { profondita += 1; i += 2 }
                    else if inizia("*/", a: i) { profondita -= 1; i += 2 }
                    else { if c[i] == "\n" { risultato.append("\n") }; i += 1 }
                } while profondita > 0 && i < c.count
                risultato.append(" ")
            } else if c[i] == "#" || c[i] == "\"" {
                var cancelletti = 0
                var j = i
                while j < c.count, c[j] == "#" { cancelletti += 1; j += 1 }
                guard j < c.count, c[j] == "\"" else {
                    risultato.append(c[i]); i += 1; continue
                }
                // A string literal: copy it unchanged up to its end.
                let multilinea = inizia("\"\"\"", a: j)
                let chiusura = (multilinea ? "\"\"\"" : "\"") + String(repeating: "#", count: cancelletti)
                j += multilinea ? 3 : 1
                while j < c.count {
                    if inizia(chiusura, a: j) { j += chiusura.unicodeScalars.count; break }
                    if cancelletti == 0, c[j] == "\\" { j += 2; continue }
                    if !multilinea, c[j] == "\n" { break }
                    j += 1
                }
                let fine = min(j, c.count)
                risultato.append(contentsOf: c[i..<fine])
                i = fine
            } else {
                risultato.append(c[i]); i += 1
            }
        }
        return String(risultato)
    }

    /// Paths of `Strumenti/eccezioni-colori.txt`: one repository-relative path per line,
    /// `#` starts a comment.
    static func eccezioni(_ testo: String) -> Set<String> {
        Set(testo.split(separator: "\n").compactMap { riga in
            let percorso = riga.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0]
                .trimmingCharacters(in: .whitespaces)
            return percorso.isEmpty ? nil : percorso
        })
    }
}

// MARK: - Checks on the repository

/// Repository root, from this file's location: `<root>/Test/ProgectaTests/<this file>`.
private let radiceColori = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

/// Folders holding Swift source.
private let cartelleSorgenti = ["App", "Pacchetti", "Estensioni", "Prototipi", "Test", "Strumenti"]

/// Repository-relative paths of the Swift sources under `radice`. Root and enumerated files
/// are both resolved through symbolic links first: under a linked root (`/tmp` is
/// `/private/tmp`) the enumerator can return the resolved form, and the prefixes must match.
private func sorgentiSwift(in radice: URL = radiceColori) -> [String] {
    let radiceRisolta = radice.resolvingSymlinksInPath()
    return cartelleSorgenti.flatMap { cartella -> [String] in
        let url = radice.appending(path: cartella)
        guard let elenco = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil) else {
            return []
        }
        return elenco.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" && !$0.path.contains("/.build/") }
            .map { String($0.resolvingSymlinksInPath().path.dropFirst(radiceRisolta.path.count + 1)) }
    }
    .sorted()
}

private func leggi(_ percorso: String) throws -> String {
    try String(contentsOf: radiceColori.appending(path: percorso), encoding: .utf8)
}

@Suite("No hand-written colour")
struct ControlloColoriTests {
    @Test("Swift sources take every colour from the tokens")
    func nessunColoreScrittoAMano() throws {
        let eccezioni = ControlloColori.eccezioni(try leggi("Strumenti/eccezioni-colori.txt"))
        let file = sorgentiSwift()
        #expect(file.contains("Pacchetti/Interfaccia/Sources/Interfaccia/Gettoni/Colori.swift"))
        let violazioni = try file.filter { !eccezioni.contains($0) }.flatMap { percorso in
            ControlloColori.violazioni(try leggi(percorso), file: percorso)
        }
        #expect(violazioni.isEmpty, "\(violazioni.map(\.description).joined(separator: "\n"))")
    }

    @Test("Every exception names an existing file")
    func eccezioniEsistenti() throws {
        let file = Set(sorgentiSwift())
        for percorso in ControlloColori.eccezioni(try leggi("Strumenti/eccezioni-colori.txt")) {
            #expect(file.contains(percorso), "\(percorso) in eccezioni-colori.txt does not exist")
        }
    }

    @Test("Source paths stay repository-relative when the root is reached through a symbolic link")
    func radiceDietroLinkSimbolico() throws {
        let cartella = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: cartella, withIntermediateDirectories: true)
        let link = cartella.appending(path: "radice")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: radiceColori)
        // Never a recursive removal next to a link to the repository: unlink, then rmdir.
        defer {
            unlink(link.path)
            rmdir(cartella.path)
        }
        let file = sorgentiSwift(in: link)
        #expect(file.contains("Pacchetti/Interfaccia/Sources/Interfaccia/Gettoni/Colori.swift"))
        #expect(file == sorgentiSwift())
    }
}

@Suite("Colour check catches violations")
struct ControlloColoriAutoverificaTests {
    /// The check fails on a file that writes its colours by hand: every rule fires.
    @Test("The synthetic fixture is reported")
    func fixture() throws {
        let percorso = "Test/Fixture/sintetiche/colore-scritto-a-mano.swift.txt"
        let violazioni = ControlloColori.violazioni(try leggi(percorso), file: percorso)
        #expect(violazioni.count == 10, "\(violazioni.map(\.description).joined(separator: "\n"))")
        for regola in ControlloColori.regole {
            #expect(violazioni.contains { $0.messaggio.hasPrefix(regola.nome + " ") }, "\(regola.nome)")
        }
    }

    @Test("Hand-written forms are reported", arguments: [
        "let c = \"#a1b2c3\"", "let c = \"#FFF\"", "let c = \"#A1B2C3FF\"", "let c = 0xA1B2C3",
        "Color(red: 1, green: 0, blue: 0)", "Color.init(red: 1, green: 0, blue: 0)",
        "Color .init(.sRGB, red: 1, green: 0, blue: 0)", "UIColor.init(red: 1, green: 0, blue: 0, alpha: 1)",
        "NSColor.init(white: 1, alpha: 1)", "CGColor.init(srgbRed: 1, green: 0, blue: 0, alpha: 1)",
        "let c = #colorLiteral(red: 1, green: 0, blue: 0, alpha: 1)", "Color(white: 0.5)", "Color(hue: 0, saturation: 1, brightness: 1)",
        "Color(.sRGB, red: 1, green: 0, blue: 0)", "Color(.displayP3, white: 1)",
        "NSColor(red: 1, green: 0, blue: 0, alpha: 1)", "UIColor(white: 1, alpha: 1)",
        "NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)", "CGColor(red: 1, green: 0, blue: 0, alpha: 1)",
        ".foregroundStyle(.red)", "Color.blue", ".tint(.gray)", "NSColor.systemRed", "UIColor.systemBlue",
    ])
    func formeVietate(_ codice: String) {
        #expect(!ControlloColori.violazioni(codice, file: "t").isEmpty)
    }

    @Test("Token use and look-alikes are not reported", arguments: [
        ".foregroundStyle(.gettone(.testoPrimario))", "Gettone.rossoPieno.colore", "Color(\"sfondo-finestra\", bundle: .module)",
        "#Preview(\"A1\") { V() }", "#expect(x)", "#if os(macOS)", "let n = 0x1F", "x.reduce(0, +)",
        "CharacterSet.whitespaces", ".redacted(reason: .placeholder)", "String(format: \"#%02X\", r)",
        "Color.clear", "let v = resolved.red", "c.resolve(in: e).blue", "// Color.red in a comment", "/* #A1B2C3 */",
    ])
    func formeAmmesse(_ codice: String) {
        #expect(ControlloColori.violazioni(codice, file: "t").isEmpty)
    }

    @Test("Line numbers ignore comments but count their line breaks")
    func righe() {
        let codice = "/* a\nb */\n// c\nlet x = Color.red"
        #expect(ControlloColori.violazioni(codice, file: "f").map(\.file) == ["f:4"])
    }

    @Test("Exceptions file: one path per line, # starts a comment")
    func formatoEccezioni() {
        let testo = "# header\n\nA/b.swift # why\n  C/d.swift\n"
        #expect(ControlloColori.eccezioni(testo) == ["A/b.swift", "C/d.swift"])
    }
}
