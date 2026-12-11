import SwiftUI

// A1 Colori: development preview of every colour token of prompt §4.1 … §4.4, with name,
// value and usage, light and dark side by side. Not an app page.

/// Family of a colour token, as the tables of prompt §4.1 … §4.4 group them.
enum FamigliaGettone: String, CaseIterable {
    case neutri = "Neutri"
    case accento = "Accento"
    case attori = "Attori e livelli"
    case testoSuiPieni = "Testo sui pieni"
    case fasi = "Scala delle fasi"

    static func di(_ gettone: Gettone) -> FamigliaGettone {
        let nome = gettone.rawValue
        if nome.hasPrefix("fase-") { return .fasi }
        if nome.hasPrefix("su-pieno") { return .testoSuiPieni }
        if nome.hasPrefix("accento") || nome == "su-accento" { return .accento }
        if FamigliaColore.allCases.contains(where: { nome.hasPrefix($0.rawValue + "-") }) { return .attori }
        return .neutri
    }

    var gettoni: [Gettone] { Gettone.allCases.filter { FamigliaGettone.di($0) == self } }
}

/// Hex value of a token as the catalog resolves it in `schema`: `#RRGGBB`, plus alpha if not opaque.
func valoreRisolto(_ gettone: Gettone, schema: ColorScheme) -> String {
    var ambiente = EnvironmentValues()
    ambiente.colorScheme = schema
    let r = gettone.colore.resolve(in: ambiente)
    func byte(_ v: Float) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
    let rgb = String(format: "#%02X%02X%02X", byte(r.red), byte(r.green), byte(r.blue))
    return r.opacity < 1 ? rgb + String(format: " · %.0f %%", r.opacity * 100) : rgb
}

struct AnteprimaColori: View {
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spaziatura.space24.valore) {
                ForEach(FamigliaGettone.allCases, id: \.self) { famiglia in
                    VStack(alignment: .leading, spacing: Spaziatura.space8.valore) {
                        Text("\(famiglia.rawValue) (\(famiglia.gettoni.count))")
                            .stileTesto(.titoloSezione)
                            .foregroundStyle(.gettone(.testoPrimario))
                        ForEach(famiglia.gettoni, id: \.self) { RigaColore(gettone: $0) }
                    }
                }
            }
            .padding(Spaziatura.space16.valore)
        }
        .background(.gettone(.sfondoContenuto))
    }
}

private struct RigaColore: View {
    let gettone: Gettone

    var body: some View {
        HStack(alignment: .top, spacing: Spaziatura.space12.valore) {
            VStack(alignment: .leading, spacing: Spaziatura.space4.valore) {
                Text(gettone.rawValue).stileTesto(.mono).foregroundStyle(.gettone(.testoPrimario))
                // Usage notes wrap and grow the row; the swatches stay side by side.
                Text(gettone.uso)
                    .stileTesto(.didascalia)
                    .foregroundStyle(.gettone(.testoSecondario))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Campione(gettone: gettone, schema: .light)
            Campione(gettone: gettone, schema: .dark)
        }
        .padding(.vertical, Spaziatura.space4.valore)
    }
}

/// Swatch of one theme, drawn on that theme's content background, with the resolved value.
private struct Campione: View {
    let gettone: Gettone
    let schema: ColorScheme

    var body: some View {
        VStack(spacing: Spaziatura.space4.valore) {
            RoundedRectangle(cornerRadius: Raggio.radius6.valore)
                .fill(.gettone(gettone))
                .overlay(
                    RoundedRectangle(cornerRadius: Raggio.radius6.valore)
                        .strokeBorder(.gettone(.bordoTenue))
                )
                .frame(width: Misura.colonnaBacheca.valore / 2, height: Misura.controllo.valore)
            Text(valoreRisolto(gettone, schema: schema))
                .stileTesto(.mono)
                .foregroundStyle(.gettone(.testoSecondario))
        }
        .padding(Spaziatura.space8.valore)
        .background(.gettone(.sfondoContenuto))
        .environment(\.colorScheme, schema)
    }
}

#Preview("A1 Colori") { AnteprimaColori() }

#Preview("A1 Colori, scuro") { AnteprimaColori().preferredColorScheme(.dark) }
