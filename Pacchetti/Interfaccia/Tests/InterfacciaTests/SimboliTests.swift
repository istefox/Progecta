import Testing
@testable import Interfaccia
#if canImport(AppKit)
import AppKit
#else
import UIKit
#endif

/// Every SF Symbol of prompt §4.8 exists in the system library of the platform the test runs on
/// (run on macOS and on the iPadOS 26 simulator).
@Suite("SF Symbols")
struct SimboliTests {
    /// The icon table of ticket 0.6 (prompt §4.8, Natura §4.5, proposta §5), written out from the
    /// source, label and symbol per group.
    static let tabella: [GruppoIcone: [String]] = [
        .barraLaterale: [
            "Oggi sun.max", "Pratiche folder", "In arrivo tray.and.arrow.down", "Avanzamento chart.bar.xaxis",
            "Registro invii paperplane", "Da riconfermare arrow.triangle.2.circlepath",
            "Carta non allineata exclamationmark.triangle", "Catalogo shippingbox", "Anagrafiche person.2",
            "Cestino trash", "Impostazioni gearshape",
        ],
        .barraStrumenti: [
            "Cerca magnifyingglass", "Cattura plus", "Registra invio paperplane", "Telefonata mic", "Posta envelope",
            "iCloud attivo checkmark.icloud", "iCloud non attivo icloud.slash",
            "iCloud in corso arrow.triangle.2.circlepath.icloud", "iCloud errore exclamationmark.icloud",
            "Ispettore sidebar.right",
        ],
        .tipiEvento: [
            "Posta envelope", "Invio paperplane.fill", "Telefonata phone", "Nota note.text", "Calcolo function",
            "Sessione AI sparkles", "Offerta eurosign.circle", "Disegno pencil.and.ruler", "Misura waveform.path.ecg",
            "Relazione doc.text", "Foto photo", "Questionario list.bullet.clipboard", "Dato number",
            "Rettifica arrow.uturn.backward",
        ],
        .stati: ["Disponibile offline icloud.fill", "Non scaricata icloud", "Immutabile lock"],
        .natura: [
            "Misurato ruler", "Da prova testtube.2", "Da catalogo book.closed", "Da offerta eurosign",
            "Teorico function", "Stimato questionmark",
        ],
        .propostaAutomatica: ["Proposta automatica wand.and.stars", "Proposta dell'assistente sparkles"],
    ]

    @Test(arguments: GruppoIcone.allCases)
    func tabellaDelPrompt(_ gruppo: GruppoIcone) {
        let codice = Icona.tutte.filter { $0.gruppo == gruppo }.map { "\($0.voce) \($0.simbolo)" }
        #expect(codice == Self.tabella[gruppo])
    }

    @Test func conteggio() {
        #expect(Icona.tutte.count == 46)
        #expect(Set(Icona.tutte.map(\.simbolo)).count == 42)
        #expect(PuntoStato.tutti.map(\.colore) == [.rossoPieno, .arancionePieno])
    }

    @Test(arguments: Icona.tutte.map(\.simbolo))
    func esiste(_ simbolo: String) {
        #if canImport(AppKit)
        #expect(NSImage(systemSymbolName: simbolo, accessibilityDescription: nil) != nil, "\(simbolo)")
        #else
        #expect(UIImage(systemName: simbolo) != nil, "\(simbolo)")
        #endif
    }

    @Test func dimensioni() {
        #expect(Icona.dimensione(.mac) == 16)
        #expect(Icona.dimensione(.ipad) == 20)
        #expect(PuntoStato.diametro == 8)
    }
}
