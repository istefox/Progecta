import Foundation
import Testing

/// Dependency rule of `docs/prompt-sviluppo-app.md` §6: a module may depend only on the
/// modules listed here (dependencies point downward only).
///
/// The table is hard-coded on purpose: it is the specification, never derived from the
/// `Package.swift` files it checks.
enum RegolaDipendenze {
    /// Internal modules each local package may depend on.
    static let interne: [String: Set<String>] = [
        "Dominio": [],
        "Archivio": ["Dominio"],
        "Sincronizzazione": ["Dominio", "Archivio"],
        "Importazione": ["Dominio", "Archivio"],
        "Posta": ["Dominio", "Archivio", "Importazione"],
        "Voce": ["Dominio", "Archivio"],
        "Assistente": ["Dominio", "Archivio"],
        "Esportazioni": ["Dominio", "Archivio"],
        "Interfaccia": ["Dominio"],
    ]

    /// Modules the Share extension may import.
    static let estensioneCondividi: Set<String> = ["Dominio", "Archivio", "Importazione"]

    /// External packages (by repository URL) each local package may declare.
    static let esterne: [String: Set<String>] = [
        "Archivio": ["https://github.com/pointfreeco/sqlite-data"],
    ]

    /// Modules that come from the SQLiteData package graph: only `Archivio` may import them.
    static let moduliEsterni: Set<String> = [
        "SQLiteData", "GRDB", "StructuredQueries", "StructuredQueriesCore",
        "StructuredQueriesSQLite", "StructuredQueriesSQLiteCore", "Dependencies", "Sharing",
        "Perception", "IssueReporting", "Clocks", "ConcurrencyExtras", "OrderedCollections",
        "CustomDump", "Tagged", "SQLiteDataTestSupport", "IdentifiedCollections",
        "CombineSchedulers", "SnapshotTesting", "InlineSnapshotTesting", "SwiftSyntax",
    ]

    static var pacchetti: Set<String> { Set(interne.keys) }
}

/// A broken rule, described in a way a developer can act on.
struct Violazione: CustomStringConvertible, Equatable {
    let file: String
    let messaggio: String
    var description: String { "\(file): \(messaggio)" }
}

/// Pure checks over manifest and source text. File access lives in the tests below.
enum ControlloDipendenze {
    /// Module names imported by a Swift source, including `@testable`, `@_spi(…)`, access-level
    /// and scoped imports (`import struct GRDB.Database`), several statements on one line
    /// (`import Foundation; import Archivio`) and comments inside the declaration
    /// (`import /* note */ Archivio`).
    static func moduliImportati(_ sorgente: String) -> [String] {
        let codice = codiceSenzaCommentiNeStringhe(sorgente)
        // An import declaration starts a line or follows a `;`. `\s` also matches line breaks,
        // so attributes and the module name may sit on following lines.
        let modello = #/(?:^|;)\s*(?:@[A-Za-z_]+(?:\([^)]*\))?\s*)*(?:(?:public|package|internal|fileprivate|private)\s+)?import\s+(?:(?:struct|class|enum|protocol|typealias|func|let|var|actor)\s+)?`?([A-Za-z_][A-Za-z0-9_]*)/#
            .anchorsMatchLineEndings()
        return codice.matches(of: modello).map { String($0.output.1) }
    }

    /// The source with every comment replaced by a space and every string literal by `""`,
    /// so that only code is left. Handles nested block comments, `"""` strings and raw
    /// strings (`#"…"#`). Line breaks inside comments are kept, so line starts stay line starts.
    static func codiceSenzaCommentiNeStringhe(_ sorgente: String) -> String {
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
                let multilinea = inizia("\"\"\"", a: j)
                let chiusura = (multilinea ? "\"\"\"" : "\"") + String(repeating: "#", count: cancelletti)
                j += multilinea ? 3 : 1
                var chiusa = false
                while j < c.count {
                    if inizia(chiusura, a: j) { chiusa = true; break }
                    if cancelletti == 0, c[j] == "\\" { j += 2; continue }
                    if !multilinea, c[j] == "\n" { break }
                    j += 1
                }
                // An unterminated single-line string stops at the line break, which is kept.
                i = chiusa ? j + chiusura.unicodeScalars.count : min(j, c.count)
                risultato.append(contentsOf: "\"\"".unicodeScalars)
            } else {
                risultato.append(c[i]); i += 1
            }
        }
        return String(risultato)
    }

    /// Violations in a package manifest: local path dependencies outside the table,
    /// external URLs outside the allow-list, and `.package(` forms the check cannot read.
    static func violazioniManifest(pacchetto: String, manifest: String, file: String) -> [Violazione] {
        var risultato: [Violazione] = []
        let ammesse = RegolaDipendenze.interne[pacchetto] ?? []
        let esterneAmmesse = RegolaDipendenze.esterne[pacchetto] ?? []

        let percorsi = manifest.matches(of: #/\.package\(\s*(?:name:\s*"[^"]*",\s*)?path:\s*"\.\./([A-Za-z0-9_]+)"/#)
            .map { String($0.output.1) }
        let indirizzi = manifest.matches(of: #/\.package\(\s*(?:name:\s*"[^"]*",\s*)?url:\s*"([^"]+)"/#)
            .map { String($0.output.1) }
        let dichiarazioni = manifest.matches(of: #/\.package\(/#).count

        if percorsi.count + indirizzi.count != dichiarazioni {
            risultato.append(Violazione(
                file: file,
                messaggio: "\(dichiarazioni) .package( declarations but only \(percorsi.count + indirizzi.count) readable as path: or url:"))
        }
        for dipendenza in percorsi where !ammesse.contains(dipendenza) {
            risultato.append(Violazione(
                file: file,
                messaggio: "\(pacchetto) may not depend on \(dipendenza) (allowed: \(ammesse.sorted()))"))
        }
        for indirizzo in indirizzi {
            let normalizzato = indirizzo.hasSuffix(".git") ? String(indirizzo.dropLast(4)) : indirizzo
            if !esterneAmmesse.contains(normalizzato) {
                risultato.append(Violazione(
                    file: file,
                    messaggio: "\(pacchetto) may not declare the external package \(indirizzo)"))
            }
        }
        return risultato
    }

    /// Violations in one source file of module `modulo`, given the modules it may import.
    static func violazioniSorgente(
        modulo: String, ammessi: Set<String>, esterniAmmessi: Bool, sorgente: String, file: String
    ) -> [Violazione] {
        moduliImportati(sorgente).compactMap { importato in
            if importato == modulo { return nil }
            if RegolaDipendenze.pacchetti.contains(importato), !ammessi.contains(importato) {
                return Violazione(
                    file: file,
                    messaggio: "\(modulo) may not import \(importato) (allowed: \(ammessi.sorted()))")
            }
            if RegolaDipendenze.moduliEsterni.contains(importato), !esterniAmmessi {
                return Violazione(
                    file: file,
                    messaggio: "\(modulo) may not import the external module \(importato)")
            }
            return nil
        }
    }
}

// MARK: - Checks on the repository

/// Repository root, from this file's location: `<root>/Test/ProgectaTests/<this file>`.
private let radice = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func fileSwift(in cartella: URL) -> [URL] {
    guard let elenco = FileManager.default.enumerator(at: cartella, includingPropertiesForKeys: nil) else {
        return []
    }
    return elenco.compactMap { $0 as? URL }
        .filter { $0.pathExtension == "swift" && !$0.path.contains("/.build/") }
}

private func relativo(_ url: URL) -> String {
    String(url.path.dropFirst(radice.path.count + 1))
}

@Suite("Dependency rule of §6")
struct ControlloDipendenzeTests {
    @Test("The nine packages exist and no other package does")
    func pacchettiPresenti() throws {
        let cartella = radice.appending(path: "Pacchetti")
        let presenti = try FileManager.default.contentsOfDirectory(atPath: cartella.path)
            .filter { FileManager.default.fileExists(atPath: cartella.appending(path: "\($0)/Package.swift").path) }
        #expect(Set(presenti) == RegolaDipendenze.pacchetti)
    }

    @Test("Package manifests declare only allowed dependencies", arguments: RegolaDipendenze.pacchetti.sorted())
    func manifest(pacchetto: String) throws {
        let url = radice.appending(path: "Pacchetti/\(pacchetto)/Package.swift")
        let testo = try String(contentsOf: url, encoding: .utf8)
        let violazioni = ControlloDipendenze.violazioniManifest(
            pacchetto: pacchetto, manifest: testo, file: relativo(url))
        #expect(violazioni.isEmpty, "\(violazioni.map(\.description).joined(separator: "\n"))")
    }

    @Test("Package sources import only allowed modules", arguments: RegolaDipendenze.pacchetti.sorted())
    func sorgenti(pacchetto: String) throws {
        let base = radice.appending(path: "Pacchetti/\(pacchetto)")
        let file = fileSwift(in: base.appending(path: "Sources")) + fileSwift(in: base.appending(path: "Tests"))
        #expect(!file.isEmpty, "No Swift sources found in \(relativo(base))")
        let ammessi = RegolaDipendenze.interne[pacchetto] ?? []
        let violazioni = try file.flatMap { url in
            ControlloDipendenze.violazioniSorgente(
                modulo: pacchetto,
                ammessi: ammessi,
                esterniAmmessi: pacchetto == "Archivio",
                sorgente: try String(contentsOf: url, encoding: .utf8),
                file: relativo(url))
        }
        #expect(violazioni.isEmpty, "\(violazioni.map(\.description).joined(separator: "\n"))")
    }

    @Test("Share extension sources import only Dominio, Archivio, Importazione")
    func estensioneCondividi() throws {
        let violazioni = try fileSwift(in: radice.appending(path: "Estensioni/Condividi")).flatMap { url in
            ControlloDipendenze.violazioniSorgente(
                modulo: "Condividi",
                ammessi: RegolaDipendenze.estensioneCondividi,
                esterniAmmessi: false,
                sorgente: try String(contentsOf: url, encoding: .utf8),
                file: relativo(url))
        }
        #expect(violazioni.isEmpty, "\(violazioni.map(\.description).joined(separator: "\n"))")
    }
}

// MARK: - The check itself catches forbidden dependencies

@Suite("Dependency check catches violations")
struct ControlloDipendenzeAutoverificaTests {
    @Test("Import forms are recognised")
    func formeDiImport() {
        let sorgente = """
            import Foundation
            @testable import Archivio
            public import Dominio
            import struct GRDB.Database
              @_exported import Sharing
            @_spi(Internals) import Posta
            // import Posta
            """
        #expect(ControlloDipendenze.moduliImportati(sorgente) == ["Foundation", "Archivio", "Dominio", "GRDB", "Sharing", "Posta"])
    }

    @Test("Several imports on one line, separated by ;")
    func importSullaStessaRiga() {
        #expect(ControlloDipendenze.moduliImportati("import Foundation; import Archivio\n") == ["Foundation", "Archivio"])
        #expect(ControlloDipendenze.moduliImportati("let x = 1; import Archivio") == ["Archivio"])
    }

    @Test("Comments inside an import declaration")
    func commentiNellImport() {
        #expect(ControlloDipendenze.moduliImportati("import /* commento */ Archivio") == ["Archivio"])
        #expect(ControlloDipendenze.moduliImportati("import /*\n riga\n */ Archivio") == ["Archivio"])
        #expect(ControlloDipendenze.moduliImportati("@testable /* x */ import Archivio") == ["Archivio"])
        #expect(ControlloDipendenze.moduliImportati("/* a */ import Archivio // b") == ["Archivio"])
    }

    @Test("Module names written between backticks")
    func nomiTraBacktick() {
        #expect(ControlloDipendenze.moduliImportati("import `SQLiteData`") == ["SQLiteData"])
        #expect(ControlloDipendenze.moduliImportati("import struct `GRDB`.Database") == ["GRDB"])
        #expect(ControlloDipendenze.moduliImportati("import Foundation; import /* c */ `Archivio`") == ["Foundation", "Archivio"])
    }

    @Test("Imports inside comments and strings are not imports")
    func importNonVeri() {
        let sorgente = #"""
            // import Posta
            /* import Posta */
            /* esterno /* interno */ import Posta */
            let a = "import Posta"
            let b = "x; import Posta"
            let c = #"import Posta "# + "\"; import Posta"
            let d = """
            import Posta
            """
            import Dominio
            """#
        #expect(ControlloDipendenze.moduliImportati(sorgente) == ["Dominio"])
    }

    @Test("Dominio with `import Foundation; import Archivio` is a violation")
    func dominioImportaArchivioSullaStessaRiga() {
        let violazioni = ControlloDipendenze.violazioniSorgente(
            modulo: "Dominio", ammessi: [], esterniAmmessi: false,
            sorgente: "import Foundation; import Archivio\nimport /* c */ Posta\n", file: "x.swift")
        #expect(violazioni.count == 2)
    }

    @Test("Dominio importing Archivio is a violation")
    func dominioImportaArchivio() {
        let violazioni = ControlloDipendenze.violazioniSorgente(
            modulo: "Dominio", ammessi: [], esterniAmmessi: false,
            sorgente: "import Archivio\n", file: "x.swift")
        #expect(violazioni.count == 1)
    }

    @Test("Interfaccia importing Archivio or SQLiteData is a violation")
    func interfacciaImportaArchivio() {
        let violazioni = ControlloDipendenze.violazioniSorgente(
            modulo: "Interfaccia", ammessi: ["Dominio"], esterniAmmessi: false,
            sorgente: "import Dominio\nimport Archivio\nimport SQLiteData\n", file: "x.swift")
        #expect(violazioni.count == 2)
    }

    @Test("A forbidden path or URL dependency in a manifest is a violation")
    func manifestVietato() {
        let manifest = """
            dependencies: [
                .package(path: "../Archivio"),
                .package(url: "https://github.com/pointfreeco/sqlite-data", from: "1.12.0"),
            ],
            """
        let violazioni = ControlloDipendenze.violazioniManifest(
            pacchetto: "Dominio", manifest: manifest, file: "Package.swift")
        #expect(violazioni.count == 2)
    }
}
