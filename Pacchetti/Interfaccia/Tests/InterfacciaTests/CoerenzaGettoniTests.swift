import SwiftUI
import Testing
@testable import Interfaccia

/// Every token of `tokens.json` exists in the package with the same value, and nothing else does.
@Suite("Coherence with tokens.json")
struct CoerenzaGettoniTests {
    @Test func conteggiDellaFonte() {
        #expect(Fonte.colori.count == 64)
        #expect(Fonte.stili.count == 16)
        #expect(Fonte.gettoni("spacing").count == 6)
        #expect(Fonte.gettoni("radius").count == 6)
        #expect(Fonte.gettoni("misure").count == 41)
        #expect(Fonte.gettoni("opacita").count == 2)
    }

    @Test func nomiDeiColori() {
        let fonte = Set(Fonte.colori.compactMap { $0["name"] as? String })
        #expect(fonte.count == 64)
        #expect(Set(Gettone.allCases.map(\.rawValue)) == fonte)
        #expect(Gettone.allCases.count == 64)
    }

    /// The colour resolved from the compiled catalog, all four channels, both themes.
    @Test(arguments: Fonte.nomiColori)
    func valoreDelColore(_ nome: String) throws {
        let gettone = try #require(Gettone(rawValue: nome), "\(nome) missing in the package")
        let valore = try #require(Fonte.valore(nome))
        let chiaro = try #require(valore["light"].flatMap(RGBA.init(esadecimale:)))
        let scuro = try #require(valore["dark"].flatMap(RGBA.init(esadecimale:)))
        #expect(RGBA(gettone, .light) == chiaro, "\(nome) light")
        #expect(RGBA(gettone, .dark) == scuro, "\(nome) dark")
    }

    @Test func stiliTipografici() throws {
        var nomi: Set<String> = []
        for voce in Fonte.stili {
            let nome = try #require(voce["name"] as? String)
            nomi.insert(nome)
            let piattaforma: Piattaforma = nome.hasPrefix("mac-") ? .mac : .ipad
            let base = String(nome.dropFirst(piattaforma.rawValue.count + 1))
            let stile = try #require(StileTesto(rawValue: base), "\(nome) missing in the package")
            let m = stile.metrica(piattaforma)
            #expect(Double(m.corpo) == Fonte.numero(voce["fontSize"]), "\(nome) size")
            #expect(Double(m.interlinea) == Fonte.numero(voce["lineHeight"]), "\(nome) line height")
            #expect(m.peso.rawValue == voce["fontWeight"] as? Int, "\(nome) weight")
            #expect(m.famiglia == ((voce["family"] as? String) == "mono" ? .mono : .sans), "\(nome) family")
        }
        let pacchetto = Set(StileTesto.allCases.flatMap { s in Piattaforma.allCases.map { s.nomeGettone($0) } })
        #expect(pacchetto == nomi)
        #expect(pacchetto.count == 16)
    }

    @Test func spaziature() {
        confronta("spacing", Spaziatura.allCases.map { ($0.rawValue, $0.valore) }, atteso: 6)
    }

    @Test func raggi() {
        confronta("radius", Raggio.allCases.map { ($0.rawValue, $0.valore) }, atteso: 6)
        // 9999 is the CSS way to say "capsule": views draw it with `Capsule()`.
        #expect(Raggio.radiusCapsula.valore == 9999)
    }

    @Test func misure() {
        confronta("misure", Misura.allCases.map { ($0.rawValue, $0.valore) }, atteso: 41)
    }

    @Test func opacita() {
        confronta("opacita", Opacita.allCases.map { ($0.rawValue, $0.valore) }, atteso: 2)
    }

    private func confronta(_ gruppo: String, _ pacchetto: [(String, CGFloat)], atteso: Int) {
        var fonte: [String: Double] = [:]
        for voce in Fonte.gettoni(gruppo) {
            if let nome = voce["name"] as? String { fonte[nome] = Fonte.numero(voce["value"]) }
        }
        #expect(fonte.count == atteso, "\(gruppo) in tokens.json")
        #expect(pacchetto.count == atteso, "\(gruppo) in the package")
        #expect(Set(pacchetto.map(\.0)) == Set(fonte.keys), "\(gruppo) names")
        for (nome, valore) in pacchetto {
            #expect(fonte[nome] == Double(valore), "\(nome)")
        }
    }
}
