import Foundation
import Testing

/// Prompt §11 constraints 1 and 2: the app never asks Microsoft Graph for the permissions that
/// send or change mail. This test fails if the name of either permission appears in a file of
/// the repository outside `docs/` and this file.
///
/// The two names are assembled at run time, so this file never contains them literally and
/// `git grep` on the repository finds nothing.
///
/// The files are the ones git knows: tracked files plus new files not ignored
/// (`git ls-files --cached --others --exclude-standard`). Ignored local files (real fixtures,
/// the names list, local secrets, build products) are never opened. Runs on macOS, where
/// `swift test --package-path Pacchetti/Posta` runs it.
enum PermessiVietati {
    static let nomi: [String] = ["Send", "ReadWrite"].map { ["Mail", $0].joined(separator: ".") }

    /// Reserved local paths, never opened even if git lists them.
    static let percorsiRiservati = [
        "docs/", "Test/Fixture/reali/", ".nomi-vietati.txt", "Config/Segreti.xcconfig",
    ]

    static func riservato(_ percorso: String) -> Bool {
        percorsiRiservati.contains { percorso == $0 || ($0.hasSuffix("/") && percorso.hasPrefix($0)) }
    }

    /// Line numbers (from 1) of `testo` that contain a forbidden permission name.
    static func righe(in testo: String) -> [Int] {
        testo.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .filter { _, riga in nomi.contains { riga.contains($0) } }
            .map { $0.offset + 1 }
    }
}

/// Repository root, from this file's location:
/// `<root>/Pacchetti/Posta/Tests/PostaTests/<this file>`.
private let questoFile = URL(filePath: #filePath).standardizedFileURL
private let radice = questoFile
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func relativo(_ url: URL) -> String {
    String(url.standardizedFileURL.path.dropFirst(radice.standardizedFileURL.path.count + 1))
}

struct ErroreGit: Error, CustomStringConvertible {
    let description: String
}

/// Repository-relative paths git knows: tracked plus new not ignored, NUL-delimited.
private func fileDiGit() throws -> [String] {
    #if os(macOS)
    let processo = Process()
    processo.executableURL = URL(filePath: "/usr/bin/git")
    processo.arguments = [
        "-C", radice.path, "ls-files", "-z", "--cached", "--others", "--exclude-standard",
    ]
    let uscita = Pipe()
    processo.standardOutput = uscita
    try processo.run()
    let dati = uscita.fileHandleForReading.readDataToEndOfFile()
    processo.waitUntilExit()
    guard processo.terminationStatus == 0 else {
        throw ErroreGit(description: "git ls-files exited with \(processo.terminationStatus)")
    }
    return dati.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
    #else
    throw ErroreGit(description: "the check runs on macOS only")
    #endif
}

/// Files to check: the ones git knows, minus reserved paths and this file. Deleted files are skipped.
private func fileDaControllare() throws -> [URL] {
    try Set(fileDiGit())
        .filter { !PermessiVietati.riservato($0) }
        .map { radice.appending(path: $0) }
        .filter { $0.standardizedFileURL.path != questoFile.path }
        .filter { FileManager.default.fileExists(atPath: $0.path) }
        .sorted { $0.path < $1.path }
}

@Suite("Forbidden mail permissions (prompt §11)")
struct PermessiPostaTests {
    @Test("The repository root is found")
    func radiceTrovata() {
        #expect(FileManager.default.fileExists(atPath: radice.appending(path: "Progecta.xcodeproj").path))
    }

    @Test("No source outside docs names a forbidden mail permission")
    func nessunPermessoVietato() throws {
        let file = try fileDaControllare()
        #expect(file.count > 10, "Too few files scanned under \(radice.path)")
        #expect(file.contains { relativo($0) == "App/ProgectaApp.swift" })
        #expect(!file.contains { PermessiVietati.riservato(relativo($0)) })
        var trovati: [String] = []
        for url in file {
            // Binary files (images, archives) are not UTF-8 text and are skipped.
            guard let testo = try? String(contentsOf: url, encoding: .utf8) else { continue }
            trovati += PermessiVietati.righe(in: testo).map { "\(relativo(url)):\($0)" }
        }
        #expect(trovati.isEmpty, "Forbidden mail permission named in:\n\(trovati.joined(separator: "\n"))")
    }

    @Test("Reserved local paths are recognised")
    func percorsiRiservati() {
        #expect(PermessiVietati.riservato("docs/prompt.md"))
        #expect(PermessiVietati.riservato("Test/Fixture/reali/a.eml"))
        #expect(PermessiVietati.riservato("Config/Segreti.xcconfig"))
        #expect(PermessiVietati.riservato(".nomi-vietati.txt"))
        #expect(!PermessiVietati.riservato("Prototipi/P4/Posta.swift"))
        #expect(!PermessiVietati.riservato("Config/Segreti.esempio.xcconfig"))
        #expect(!PermessiVietati.riservato("docsx/a.md"))
    }

    @Test("The check finds both permission names")
    func autoverifica() {
        let testo = [
            "let ambiti = [\"User.Read\"]",
            "let a = \"" + PermessiVietati.nomi[0] + "\"",
            "// " + PermessiVietati.nomi[1],
            "Mail.Read is allowed",
        ].joined(separator: "\n")
        #expect(PermessiVietati.righe(in: testo) == [2, 3])
        #expect(PermessiVietati.nomi.count == 2)
    }
}
