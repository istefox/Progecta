import CryptoKit
import Foundation
import SQLiteData
import Testing
@testable import Archivio

/// Synthetic fixtures of `Test/Fixture/sintetiche/`, reached from this file's path.
enum FixtureSintetiche {
    static let cartella = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // ArchivioTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // Archivio
        .deletingLastPathComponent() // Pacchetti
        .deletingLastPathComponent() // repository root
        .appendingPathComponent("Test/Fixture/sintetiche", isDirectory: true)

    /// Proposal §18 scenario B: same name, different content.
    static let omonimoA = cartella.appendingPathComponent("omonimi/prima/Proposta S2.pdf")
    static let omonimoB = cartella.appendingPathComponent("omonimi/seconda/Proposta S2.pdf")
    /// `shasum -a 256` of the two files, computed outside the app.
    static let improntaA = "3934948c5af71fc89ff4bfa43f7fa1d65e36ed8c130871aad44334ed5f849ec6"
    static let improntaB = "484405fcb096c8f58160a4ebb99555d74b515d3c8fe3ce5814239b79cfafd245"
}

/// A store on a fresh temporary root, removed at the end of the test.
private final class DepositoDiProva {
    let radice: URL
    let archivio: ArchivioLocale
    let deposito: DepositoAllegati

    init() throws {
        radice = FileManager.default.temporaryDirectory
            .appendingPathComponent("deposito-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: radice, withIntermediateDirectories: true)
        archivio = try ArchivioLocale(percorso: nil, dispositivo: "Mac")
        deposito = DepositoAllegati(radice: radice, archivio: archivio)
    }

    deinit { try? FileManager.default.removeItem(at: radice) }

    /// Every regular file under `Allegati/`, as paths relative to the root.
    func fileSalvati() throws -> [String] {
        let elenco = FileManager.default.enumerator(
            at: deposito.cartellaAllegati, includingPropertiesForKeys: [.isRegularFileKey])
        var percorsi: [String] = []
        while let url = elenco?.nextObject() as? URL {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
            percorsi.append(String(url.standardizedFileURL.path.dropFirst(radice.standardizedFileURL.path.count + 1)))
        }
        return percorsi.sorted()
    }

    func righeAllegato() throws -> [RigaAllegato] {
        try archivio.leggi { db in try RigaAllegato.all.fetchAll(db) }
    }
}

@Suite("File store by fingerprint")
struct DepositoAllegatiTests {
    @Test("The fixtures are where the tests expect them")
    func fixturePresenti() {
        #expect(FileManager.default.fileExists(atPath: FixtureSintetiche.omonimoA.path))
        #expect(FileManager.default.fileExists(atPath: FixtureSintetiche.omonimoB.path))
    }

    @Test("Path on disk is Allegati/ab/cdef…, the id is derived from the fingerprint, the file reads back the same")
    func percorsoEImpronta() throws {
        let prova = try DepositoDiProva()
        let esito = try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, origine: "posta", adesso: Esempi.data)
        let impronta = FixtureSintetiche.improntaA
        #expect(esito.allegato.sha256 == impronta)
        #expect(esito.allegato.id == IdentificativiDerivati.allegato(sha256: impronta))
        #expect(esito.allegato.nomeOriginale == "Proposta S2.pdf")
        #expect(esito.allegato.creatoIl == Esempi.data)
        #expect(esito.allegato.dimensione == (try Data(contentsOf: FixtureSintetiche.omonimoA)).count)
        #expect(esito.nuovo && esito.fileScritto && esito.avviso == nil)
        #expect(try prova.fileSalvati() == ["Allegati/39/" + String(impronta.dropFirst(2))])
        let salvato = prova.deposito.percorso(sha256: impronta)
        #expect(try DepositoAllegati.impronta(di: salvato) == impronta)
        #expect(try Data(contentsOf: salvato) == Data(contentsOf: FixtureSintetiche.omonimoA))
    }

    @Test("The same content three times: one file, one row, three uses")
    func stessoContenutoTreVolte() throws {
        let prova = try DepositoDiProva()
        let pratica = RigaPratica(
            id: Esempi.pratica, clienteId: nil, oggetto: "Griglione vibrante, isolamento", tipo: nil, origine: nil,
            responsabileId: nil, fase: .richiesta, giro: nil, esito: .aperta, motivoEsito: nil, palla: .io,
            pallaAId: nil, pallaDal: Esempi.data, scadenza: nil, creataIl: Esempi.data, archiviata: false)
        try prova.archivio.inserisci(pratica)

        var esiti: [EsitoDeposito] = []
        for numero in 1...3 {
            let evento = RigaEvento(
                id: UUID(), praticaId: pratica.id, tipo: "posta", dataEvento: Esempi.data, creatoIl: Esempi.data,
                dispositivo: "Mac", titolo: "Mail \(numero) di Marco Bianchi", testo: nil, direzione: "ricevuto",
                canale: "posta", rettificaDiId: nil)
            try prova.archivio.inserisci(evento)
            let esito = try prova.deposito.deposita(
                file: FixtureSintetiche.omonimoA, origine: "posta", adesso: Esempi.data.addingTimeInterval(Double(numero)))
            try prova.archivio.inserisci(RigaEventoAllegato(
                id: UUID(), eventoId: evento.id, allegatoId: esito.allegato.id, ruolo: "allegato", inLinea: false))
            esiti.append(esito)
        }
        #expect(esiti.map(\.nuovo) == [true, false, false])
        #expect(esiti.map(\.fileScritto) == [true, false, false])
        #expect(Set(esiti.map(\.allegato)).count == 1)
        #expect(esiti.allSatisfy { $0.avviso == nil })
        #expect(try prova.righeAllegato().count == 1)
        #expect(try prova.fileSalvati().count == 1)
        let usi = try prova.archivio.leggi { db in try RigaEventoAllegato.all.fetchAll(db) }
        #expect(usi.count == 3)
        #expect(Set(usi.map(\.allegatoId)) == [esiti[0].allegato.id])
    }

    @Test("Same name, different content: two files, two rows, and the warning naming the other row")
    func omonimi() throws {
        let prova = try DepositoDiProva()
        let primo = try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, adesso: Esempi.data)
        let secondo = try prova.deposito.deposita(file: FixtureSintetiche.omonimoB, adesso: Esempi.dataDopo)
        #expect(primo.avviso == nil)
        let avviso = try #require(secondo.avviso)
        #expect(avviso.testo == "stesso nome, contenuto diverso")
        #expect(avviso.altri == [primo.allegato.id])
        #expect(secondo.allegato.sha256 == FixtureSintetiche.improntaB)
        #expect(secondo.allegato.nomeOriginale == primo.allegato.nomeOriginale)
        #expect(secondo.allegato.id != primo.allegato.id)
        #expect(try prova.righeAllegato().count == 2)
        #expect(try prova.fileSalvati().count == 2)
        // Depositing the first again warns about the second.
        #expect(try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, adesso: Esempi.dataDopo).avviso?.altri
            == [secondo.allegato.id])
    }

    @Test("A file already on disk is never rewritten; a missing row is created for it")
    func fileGiaPresente() throws {
        let prova = try DepositoDiProva()
        let destinazione = prova.deposito.percorso(sha256: FixtureSintetiche.improntaA)
        try FileManager.default.createDirectory(
            at: destinazione.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: FixtureSintetiche.omonimoA, to: destinazione)
        let dataFile = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: dataFile], ofItemAtPath: destinazione.path)

        let esito = try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, adesso: Esempi.data)
        #expect(esito.nuovo && !esito.fileScritto)
        let attributi = try FileManager.default.attributesOfItem(atPath: destinazione.path)
        #expect(attributi[.modificationDate] as? Date == dataFile)
        #expect(try prova.fileSalvati().count == 1)
    }

    @Test("The fingerprint is read in blocks and matches the whole-file SHA-256 of a large file")
    func improntaABlocchi() throws {
        let prova = try DepositoDiProva()
        var byte = [UInt8](repeating: 0, count: DepositoAllegati.dimensioneBlocco * 3 + 12_345)
        for indice in byte.indices { byte[indice] = UInt8(truncatingIfNeeded: indice &* 31 &+ 7) }
        let sorgente = prova.radice.appendingPathComponent("Disegno D-1001.step")
        try Data(byte).write(to: sorgente)
        let atteso = SHA256.hash(data: Data(byte)).map { String(format: "%02x", $0) }.joined()

        let esito = try prova.deposito.deposita(file: sorgente, adesso: Esempi.data)
        #expect(esito.allegato.sha256 == atteso)
        #expect(esito.allegato.dimensione == byte.count)
        #expect(try DepositoAllegati.impronta(di: prova.deposito.percorso(sha256: atteso)) == atteso)
    }

    @Test("No temporary file is left behind")
    func nessunTemporaneo() throws {
        let prova = try DepositoDiProva()
        _ = try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, adesso: Esempi.data)
        _ = try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, adesso: Esempi.data)
        let temporanei = try FileManager.default.contentsOfDirectory(
            atPath: prova.deposito.cartellaAllegati.appendingPathComponent(".in-corso").path)
        #expect(temporanei.isEmpty)
    }

    @Test("A stored allegato stays immutable: depositing does not change the first row")
    func rigaInvariata() throws {
        let prova = try DepositoDiProva()
        let primo = try prova.deposito.deposita(file: FixtureSintetiche.omonimoA, origine: "posta", adesso: Esempi.data)
        let copia = prova.radice.appendingPathComponent("Copia con altro nome.pdf")
        try FileManager.default.copyItem(at: FixtureSintetiche.omonimoA, to: copia)
        let secondo = try prova.deposito.deposita(file: copia, origine: "condividi", adesso: Esempi.dataDopo)
        #expect(secondo.allegato == primo.allegato)
        #expect(try prova.righeAllegato() == [primo.allegato])
    }
}
