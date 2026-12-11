import Foundation
import Testing
import Dominio

/// The 22 concepts of prompt §3 exist as public types with the glossary names (proposal §2.1).
@Test func ventiduConcettiDelGlossario() throws {
    let u = UUID()
    let pratica = try praticaDiProva()
    let evento = Evento(
        id: Identificativo(u), praticaId: pratica.id, tipo: "Nota", dataEvento: pratica.creataIl,
        creatoIl: pratica.creataIl, dispositivo: "Mac", titolo: "Nota", testo: nil,
        direzione: nil, canale: nil, rettificaDiId: nil
    )
    let concetti: [Any] = [
        pratica,
        Riferimento(id: Identificativo(u), praticaId: pratica.id, tipo: "Commessa cliente", valore: "C-100"),
        evento,
        Allegato(
            id: Identificativo(u), sha256: String(repeating: "0", count: 64), nomeOriginale: "scheda.pdf",
            tipoRilevato: nil, dimensione: 1_000, pagine: 1, testoEstratto: nil, origine: nil,
            creatoIl: pratica.creataIl, statoAnteprima: nil
        ),
        Messaggio(
            id: Identificativo(u), idInternet: "abc123@mail.example", idGraph: nil, conversazioneId: nil,
            casella: "posta@example.com", oggetto: "Richiesta", mittente: "cliente@example.com",
            destinatari: [], copie: [], inviatoIl: nil, ricevutoIl: nil, direzione: nil, testoNuovo: nil,
            puntoTaglio: nil, emlAllegatoId: nil, htmlAllegatoId: nil, eventoId: nil, collegamentoWeb: nil
        ),
        Conversazione(id: Identificativo(u), idGraph: nil, praticaId: nil, oggettoNormalizzato: "richiesta", primoIl: nil, ultimoIl: nil),
        Invio(id: Identificativo(u)),
        DocumentoInviato(id: Identificativo(u)),
        ValoreDichiarato(id: Identificativo(u), natura: .teorico),
        Avvertenza(id: Identificativo(u)),
        PuntoAperto(
            id: Identificativo(u), praticaId: pratica.id, direzione: "Chiesto al cliente", testo: "Disegno",
            assegnatoAId: nil, origineEventoId: evento.id, scadenza: nil, stato: "Aperto", chiusoIl: nil,
            chiusoDaEventoId: nil, motivoChiusura: nil
        ),
        DatoDiIngresso(id: Identificativo(u)),
        Ipotesi(id: Identificativo(u)),
        Soluzione(id: Identificativo(u)),
        Candidato(id: Identificativo(u)),
        Calcolo(id: Identificativo(u)),
        SessioneAI(id: Identificativo(u)),
        DocumentoDiProdotto(id: Identificativo(u)),
        Registrazione(id: Identificativo(u)),
        Misura(id: Identificativo(u)),
        Relazione(id: Identificativo(u)),
        Rettifica(id: Identificativo(u)),
    ]
    let nomi = concetti.map { String(describing: type(of: $0)) }
    #expect(nomi == [
        "Pratica", "Riferimento", "Evento", "Allegato", "Messaggio", "Conversazione", "Invio",
        "DocumentoInviato", "ValoreDichiarato", "Avvertenza", "PuntoAperto", "DatoDiIngresso",
        "Ipotesi", "Soluzione", "Candidato", "Calcolo", "SessioneAI", "DocumentoDiProdotto",
        "Registrazione", "Misura", "Relazione", "Rettifica",
    ])
}
