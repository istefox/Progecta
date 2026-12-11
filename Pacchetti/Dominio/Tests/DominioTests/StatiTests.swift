import Foundation
import Testing
import Dominio

@Suite struct FaseTests {
    @Test func dieciFasiConNumeroENomeEsatti() {
        let attese: [(Int, String)] = [
            (1, "Richiesta"),
            (2, "Raccolta dati"),
            (3, "Analisi"),
            (4, "Proposta tecnica"),
            (5, "Affinamento"),
            (6, "Offerta"),
            (7, "Ordine"),
            (8, "Produzione e fornitura"),
            (9, "Collaudo e relazione"),
            (10, "Conclusa"),
        ]
        #expect(Fase.allCases.count == 10)
        for (fase, (numero, nome)) in zip(Fase.allCases, attese) {
            #expect(fase.numero == numero)
            #expect(fase.nome == nome)
            #expect(Fase(rawValue: numero) == fase)
        }
    }

    @Test func soloQuattroECinqueSiRipetono() {
        #expect(Fase.allCases.filter(\.siRipete) == [.propostaTecnica, .affinamento])
    }

    @Test func testoDescrittivoConGiro() throws {
        #expect(try PosizioneFase(fase: .analisi).testo == "3 Analisi")
        #expect(try PosizioneFase(fase: .affinamento, giro: 2).testo == "5 Affinamento · giro 2")
        #expect(try PosizioneFase(fase: .propostaTecnica, giro: 3).testo == "4 Proposta tecnica · giro 3")
        #expect(try PosizioneFase(fase: .propostaTecnica).testo == "4 Proposta tecnica")
        #expect(try PosizioneFase(fase: .conclusa).testo == "10 Conclusa")
    }

    @Test func giroNonValido() {
        #expect(throws: ErroreDominio.giroNonValido(0)) { try PosizioneFase(fase: .affinamento, giro: 0) }
        #expect(throws: ErroreDominio.giroNonValido(-1)) { try PosizioneFase(fase: .propostaTecnica, giro: -1) }
    }

    @Test func giroSoloPerQuattroECinque() throws {
        #expect(try PosizioneFase(fase: .propostaTecnica).giro == 1)
        #expect(try PosizioneFase(fase: .affinamento).giro == 1)
        #expect(try PosizioneFase(fase: .affinamento, giro: 3).giro == 3)
        for fase in Fase.allCases where !fase.siRipete {
            #expect(try PosizioneFase(fase: fase).giro == nil)
            #expect(throws: ErroreDominio.giroNonAmmesso(fase: fase, giro: 1)) { try PosizioneFase(fase: fase, giro: 1) }
            #expect(throws: ErroreDominio.giroNonAmmesso(fase: fase, giro: 2)) { try PosizioneFase(fase: fase, giro: 2) }
        }
    }

    @Test func laFasePuoTornareIndietro() throws {
        var pratica = try praticaDiProva()
        pratica.fase = try PosizioneFase(fase: .affinamento, giro: 2)
        pratica.fase = try PosizioneFase(fase: .raccoltaDati)
        #expect(pratica.fase.fase == .raccoltaDati)
    }
}

@Suite struct EsitoTests {
    @Test func cinqueValori() {
        #expect(TipoEsito.allCases.map(\.nome) == ["Aperta", "Sospesa", "Vinta", "Persa", "Annullata"])
        #expect(TipoEsito.allCases.filter(\.richiedeMotivo) == [.persa, .annullata])
    }

    @Test(arguments: [TipoEsito.persa, .annullata])
    func motivoObbligatorio(tipo: TipoEsito) throws {
        #expect(throws: ErroreDominio.motivoMancante(tipo)) { try Esito.convalidato(tipo, motivo: nil) }
        #expect(throws: ErroreDominio.motivoMancante(tipo)) { try Esito.convalidato(tipo, motivo: "") }
        #expect(throws: ErroreDominio.motivoMancante(tipo)) { try Esito.convalidato(tipo, motivo: "  \n\t ") }
        let esito = try Esito.convalidato(tipo, motivo: "  Prezzo fuori budget ")
        #expect(esito.tipo == tipo)
        #expect(esito.motivo?.testo == "Prezzo fuori budget")
    }

    @Test(arguments: [TipoEsito.aperta, .sospesa, .vinta])
    func senzaMotivo(tipo: TipoEsito) throws {
        let esito = try Esito.convalidato(tipo, motivo: nil)
        #expect(esito.tipo == tipo)
        #expect(esito.motivo == nil)
    }

    @Test func costruzioneDirettaRichiedeUnMotivoValido() throws {
        #expect(throws: ErroreDominio.testoVuoto) { try Esito.persa(motivo: TestoNonVuoto(" ")) }
        let esito = Esito.annullata(motivo: try TestoNonVuoto("Progetto sospeso dal cliente"))
        #expect(esito.motivo?.testo == "Progetto sospeso dal cliente")
    }
}

@Suite struct PallaTests {
    private let dal = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func cinqueValori() {
        #expect(TipoPalla.allCases.map(\.nome) == ["Io", "Collega", "Cliente", "Fornitore", "Nessuno"])
        #expect(TipoPalla.allCases.filter(\.richiedeNome) == [.collega, .fornitore])
    }

    @Test func collegaEFornitoreConNome() throws {
        let collega = try Palla.convalidata(.collega, nome: "Marco Bianchi", dal: dal)
        #expect(collega == Palla(destinatario: .collega(nome: try TestoNonVuoto("Marco Bianchi")), dal: dal))
        #expect(collega.nome?.testo == "Marco Bianchi")
        let fornitore = try Palla.convalidata(.fornitore, nome: "Officine Esempio Srl", dal: dal)
        #expect(fornitore.tipo == .fornitore)
        #expect(fornitore.nome?.testo == "Officine Esempio Srl")
    }

    @Test(arguments: [TipoPalla.collega, .fornitore])
    func nomeObbligatorio(tipo: TipoPalla) {
        #expect(throws: ErroreDominio.nomeMancante(tipo)) { try Palla.convalidata(tipo, nome: nil, dal: dal) }
        #expect(throws: ErroreDominio.nomeMancante(tipo)) { try Palla.convalidata(tipo, nome: "   ", dal: dal) }
        #expect(throws: ErroreDominio.nomeMancante(tipo)) { try DestinatarioPalla.convalidato(tipo, nome: "") }
    }

    @Test(arguments: [TipoPalla.io, .cliente, .nessuno])
    func senzaNome(tipo: TipoPalla) throws {
        let palla = try Palla.convalidata(tipo, nome: nil, dal: dal)
        #expect(palla.tipo == tipo)
        #expect(palla.nome == nil)
    }

    /// Every one of the five values, Nessuno included, carries its "dal" date.
    @Test(arguments: TipoPalla.allCases)
    func sempreConLaDataDal(tipo: TipoPalla) throws {
        let palla = try Palla.convalidata(tipo, nome: "Marco Bianchi", dal: dal)
        #expect(palla.tipo == tipo)
        #expect(palla.dal == dal)
    }
}

@Suite struct NaturaTests {
    @Test func seiNature() {
        #expect(Natura.allCases.map(\.nome) == ["Teorico", "Da prova", "Da catalogo", "Misurato", "Stimato", "Da offerta"])
    }

    @Test func valoreDichiaratoSenzaNaturaRifiutato() throws {
        let id = Identificativo<ValoreDichiarato>(UUID())
        #expect(throws: ErroreDominio.naturaMancante) { try ValoreDichiarato.convalidato(id: id, natura: nil) }
        #expect(try ValoreDichiarato.convalidato(id: id, natura: .daOfferta).natura == .daOfferta)
        #expect(ValoreDichiarato(id: id, natura: .teorico).natura == .teorico)
    }
}

@Suite struct PropostaTests {
    @Test func propostaSenzaMotivoRifiutata() {
        #expect(throws: ErroreDominio.testoVuoto) { try Proposta(cambio: Fase.analisi, motivo: "") }
        #expect(throws: ErroreDominio.testoVuoto) { try Proposta(cambio: Fase.analisi, motivo: " \n ") }
    }

    @Test func propostaConMotivo() throws {
        let proposta = try Proposta(cambio: TipoPalla.cliente, motivo: "Inviata una domanda al cliente")
        #expect(proposta.cambio == .cliente)
        #expect(proposta.motivo.testo == "Inviata una domanda al cliente")
    }

    @Test func dueRisposte() {
        #expect(RispostaAllaProposta.allCases.map(\.nome) == ["Accetta", "Correggi"])
    }
}

func praticaDiProva() throws -> Pratica {
    let creataIl = Date(timeIntervalSince1970: 1_796_000_000)
    return Pratica(
        id: Identificativo(UUID()),
        clienteId: nil,
        oggetto: "Supporti antivibranti per pressa",
        tipo: nil,
        origine: nil,
        responsabileId: nil,
        fase: try PosizioneFase(fase: .richiesta),
        esito: .aperta,
        palla: Palla(destinatario: .io, dal: creataIl),
        pallaAId: nil,
        scadenza: nil,
        creataIl: creataIl,
        archiviata: false
    )
}
