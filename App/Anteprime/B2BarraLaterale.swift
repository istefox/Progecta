import Interfaccia
import SwiftUI

/// Sample data of mockup B2. Preview only: the app never shows fake rows. Company names are
/// invented placeholders (Srl/Spa suffixes, no real client).
enum DatiAnteprimaB2 {
    static let filtri = [
        FiltroSalvato(id: "palla-a-me", nome: "Palla a me"),
        FiltroSalvato(id: "attesa-cliente", nome: "Attesa cliente"),
        FiltroSalvato(id: "con-sollecito", nome: "Con sollecito"),
    ]

    static let recenti = [
        PraticaRecente(id: "1", titolo: "Officine Esempio Srl · Griglione vibrante, isolamento"),
        PraticaRecente(id: "2", titolo: "Meccanica Campione Spa · Supporti per compressore"),
        PraticaRecente(id: "3", titolo: "Impianti Modello Srl · Basamento pompa"),
        PraticaRecente(id: "4", titolo: "Carpenteria Prova Srl · Tampone stampato"),
        PraticaRecente(id: "5", titolo: "Alimentare Demo Spa · Vaglio vibrante"),
    ]

    static func dati(postaNonCollegata: Bool = false) -> DatiBarraLaterale {
        DatiBarraLaterale(
            contatori: [.oggi: 7, .pratiche: 12, .inArrivo: 5, .daRiconfermare: 1, .cartaNonAllineata: 1],
            oggiRosso: true,
            filtriSalvati: filtri,
            recenti: recenti,
            postaNonCollegata: postaNonCollegata
        )
    }
}

private struct AnteprimaB2: View {
    let postaNonCollegata: Bool
    @State private var selezione: Destinazione? = .oggi

    var body: some View {
        BarraLaterale(
            selezione: $selezione,
            dati: DatiAnteprimaB2.dati(postaNonCollegata: postaNonCollegata),
            apriImpostazioni: {}
        )
        .frame(width: Misura.barraLaterale.valore, height: 720)
    }
}

#Preview("B2 Barra laterale") {
    AnteprimaB2(postaNonCollegata: false)
}

#Preview("B2 Posta non collegata") {
    AnteprimaB2(postaNonCollegata: true)
}

#Preview("B2 Finestra") {
    FinestraPrincipale(dati: DatiAnteprimaB2.dati())
        .frame(width: 1280, height: 800)
}
