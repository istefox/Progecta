import SwiftUI

// A2 Tipografia: development preview of the eight styles, Mac and iPad variants. Not an app page.

struct AnteprimaTipografia: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spaziatura.space24.valore) {
                ForEach(StileTesto.allCases, id: \.self) { stile in
                    VStack(alignment: .leading, spacing: Spaziatura.space8.valore) {
                        Text(stile.uso).stileTesto(.didascalia).foregroundStyle(.gettone(.testoSecondario))
                        ForEach(Piattaforma.allCases, id: \.self) { piattaforma in
                            RigaStile(stile: stile, piattaforma: piattaforma)
                        }
                    }
                }
            }
            .padding(Spaziatura.space16.valore)
        }
        .background(.gettone(.sfondoContenuto))
    }
}

private struct RigaStile: View {
    let stile: StileTesto
    let piattaforma: Piattaforma

    var body: some View {
        let m = stile.metrica(piattaforma)
        HStack(alignment: .firstTextBaseline, spacing: Spaziatura.space16.valore) {
            VStack(alignment: .leading, spacing: Spaziatura.space4.valore) {
                Text(stile.nomeGettone(piattaforma)).stileTesto(.mono)
                Text(descrizione(m)).stileTesto(.didascalia)
            }
            .foregroundStyle(.gettone(.testoSecondario))
            .frame(width: Misura.impostazioniElenco.valore, alignment: .leading)
            Text(stile.esempio)
                .stileTesto(stile, piattaforma: piattaforma)
                .foregroundStyle(.gettone(.testoPrimario))
        }
    }

    private func descrizione(_ m: MetricaTesto) -> String {
        let peso = switch m.peso {
        case .regolare: "regolare"
        case .medio: "medio"
        case .semigrassetto: "semigrassetto"
        case .grassetto: "grassetto"
        }
        let famiglia = m.famiglia == .mono ? "SF Mono" : "SF Pro"
        return "\(Int(m.corpo)) / \(Int(m.interlinea)), \(peso), \(famiglia)"
    }
}

#Preview("A2 Tipografia") { AnteprimaTipografia() }

#Preview("A2 Tipografia, scuro") { AnteprimaTipografia().preferredColorScheme(.dark) }
