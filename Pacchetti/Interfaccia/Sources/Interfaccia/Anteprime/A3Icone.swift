import SwiftUI

// A3 Icone: development preview of every entry of prompt §4.8 with its symbol name. Not an app page.

struct AnteprimaIcone: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spaziatura.space24.valore) {
                ForEach(GruppoIcone.allCases, id: \.self) { gruppo in
                    VStack(alignment: .leading, spacing: Spaziatura.space8.valore) {
                        Text(gruppo.rawValue)
                            .stileTesto(.titoloSezione)
                            .foregroundStyle(.gettone(.testoPrimario))
                        ForEach(Icona.tutte.filter { $0.gruppo == gruppo }, id: \.self) { RigaIcona(icona: $0) }
                        if gruppo == .stati {
                            ForEach(PuntoStato.tutti, id: \.self) { RigaPunto(punto: $0) }
                        }
                    }
                }
            }
            .padding(Spaziatura.space16.valore)
        }
        .background(.gettone(.sfondoContenuto))
    }
}

private struct RigaIcona: View {
    let icona: Icona

    var body: some View {
        HStack(spacing: Spaziatura.space12.valore) {
            ForEach(Piattaforma.allCases, id: \.self) { piattaforma in
                Image(icona: icona)
                    .iconaProgecta(piattaforma)
                    .frame(width: Misura.controlloIpad.valore)
            }
            .foregroundStyle(.gettone(.testoPrimario))
            Text(icona.voce).stileTesto(.corpo).foregroundStyle(.gettone(.testoPrimario))
            Spacer()
            Text(icona.simbolo).stileTesto(.mono).foregroundStyle(.gettone(.testoSecondario))
        }
    }
}

private struct RigaPunto: View {
    let punto: PuntoStato

    var body: some View {
        HStack(spacing: Spaziatura.space12.valore) {
            Circle()
                .fill(.gettone(punto.colore))
                .frame(width: PuntoStato.diametro, height: PuntoStato.diametro)
                .frame(width: Misura.controlloIpad.valore * 2 + Spaziatura.space12.valore)
            Text(punto.voce).stileTesto(.corpo).foregroundStyle(.gettone(.testoPrimario))
            Spacer()
            Text("punto \(punto.colore.rawValue) 8 pt").stileTesto(.mono).foregroundStyle(.gettone(.testoSecondario))
        }
    }
}

#Preview("A3 Icone") { AnteprimaIcone() }

#Preview("A3 Icone, scuro") { AnteprimaIcone().preferredColorScheme(.dark) }
