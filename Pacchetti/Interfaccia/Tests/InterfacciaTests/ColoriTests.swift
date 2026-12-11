import Dominio
import Testing
@testable import Interfaccia

@Suite("Typed colours")
struct ColoriTests {
    @Test func attori() {
        #expect(LivelliColore.per(.io) == FamigliaColore.blu.livelli)
        #expect(LivelliColore.per(.collega) == FamigliaColore.viola.livelli)
        #expect(LivelliColore.per(.cliente) == FamigliaColore.grigio.livelli)
        #expect(LivelliColore.per(.fornitore) == FamigliaColore.marrone.livelli)
        #expect(LivelliColore.per(.interno) == FamigliaColore.giallo.livelli)
        #expect(LivelliColore.per(.io).pieno == .bluPieno)
        #expect(LivelliColore.per(.io).testo == .bluTesto)
        #expect(LivelliColore.per(.io).tenue == .bluTenue)
    }

    /// Each family uses its own three tokens, named `<colore>-pieno|testo|tenue`.
    @Test(arguments: FamigliaColore.allCases)
    func livelliConIlProprioNome(_ famiglia: FamigliaColore) {
        let l = famiglia.livelli
        #expect(l.pieno.rawValue == "\(famiglia.rawValue)-pieno")
        #expect(l.testo.rawValue == "\(famiglia.rawValue)-testo")
        #expect(l.tenue.rawValue == "\(famiglia.rawValue)-tenue")
    }

    @Test func regola1() {
        for famiglia in FamigliaColore.allCases {
            let atteso: Gettone = famiglia == .giallo || famiglia == .arancione ? .suPienoCaldo : .suPieno
            #expect(famiglia.testoSulPieno == atteso)
            #expect(famiglia.livelli.testoSulPieno == atteso)
        }
    }

    @Test func attoreDaPalla() {
        #expect(Attore(TipoPalla.io) == .io)
        #expect(Attore(TipoPalla.collega) == .collega)
        #expect(Attore(TipoPalla.cliente) == .cliente)
        #expect(Attore(TipoPalla.fornitore) == .fornitore)
        #expect(Attore(TipoPalla.nessuno) == nil)
    }

    @Test(arguments: Fase.allCases)
    func fasi(_ fase: Fase) {
        let colori = ColoriFase.per(fase)
        #expect(colori.fondo.rawValue == "fase-\(fase.numero)-fondo")
        #expect(colori.testo.rawValue == "fase-\(fase.numero)-testo")
        #expect(colori.bordo == .faseBordo)
    }

    @Test func iconaDellaNatura() {
        for natura in Natura.allCases {
            #expect(Icona.NaturaValore.per(natura).voce == natura.rawValue)
        }
    }
}
