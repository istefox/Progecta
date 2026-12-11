import Interfaccia
import SwiftUI

/// What the sidebar shows besides its fixed items. The app passes `.vuoti` in Step 0 (counters
/// at zero, no saved filter, no recent pratica); the B2 preview passes sample data.
struct DatiBarraLaterale {
    var contatori: [Destinazione: Int] = [:]
    /// Oggi counter in `rosso-tenue` (at least one red row: rule of Step 2).
    var oggiRosso = false
    var filtriSalvati: [FiltroSalvato] = []
    /// The last 5 pratiche opened.
    var recenti: [PraticaRecente] = []
    /// Red dot and "Posta non collegata" next to Impostazioni.
    var postaNonCollegata = false

    static let vuoti = DatiBarraLaterale()

    /// Counter of an item: `nil` when the item has none (proposal §3.2), zero by default.
    func contatore(_ destinazione: Destinazione) -> Int? {
        destinazione.haContatore ? contatori[destinazione] ?? 0 : nil
    }
}

/// A saved filter under Pratiche. Its name is user data, not an interface text.
struct FiltroSalvato: Identifiable, Hashable {
    let id: String
    let nome: String
}

/// A recently opened pratica under "Recenti": "Cliente · Oggetto".
struct PraticaRecente: Identifiable, Hashable {
    let id: String
    let titolo: String
}

/// Sidebar (proposal §3.2, design prompt §6 row 3, mockup B2): three groups in a native list,
/// Impostazioni fixed at the bottom outside the scrolling list.
struct BarraLaterale: View {
    @Binding var selezione: Destinazione?
    let dati: DatiBarraLaterale
    let apriImpostazioni: @MainActor () -> Void

    var body: some View {
        List(selection: $selezione) {
            ForEach([GruppoBarraLaterale.principale, .controlli, .archivio], id: \.self) { gruppo in
                Section {
                    ForEach(gruppo.destinazioni) { destinazione in
                        riga(destinazione)
                        if destinazione == .pratiche {
                            SottoelenchiPratiche(filtri: dati.filtriSalvati, recenti: dati.recenti)
                        }
                    }
                } header: {
                    if let titolo = gruppo.titolo {
                        IntestazioneGruppo(titolo: titolo)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .environment(\.sidebarRowSize, .small)
        // Lets the recent rows be `pulsante-riga` high (24, mockup B2); items stay at 28.
        .environment(\.defaultMinListRowHeight, Misura.pulsanteRiga.valore)
        .scrollContentBackground(.hidden)
        .background(.gettone(.sfondoLaterale))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            RigaImpostazioni(postaNonCollegata: dati.postaNonCollegata, azione: apriImpostazioni)
        }
    }

    private func riga(_ destinazione: Destinazione) -> some View {
        RigaDestinazione(
            destinazione: destinazione,
            contatore: dati.contatore(destinazione),
            rosso: destinazione == .oggi && dati.oggiRosso,
            selezionata: selezione == destinazione
        )
        .tag(destinazione)
        .listRowBackground(
            RoundedRectangle(cornerRadius: Raggio.radius6.valore)
                .fill(.gettone(selezione == destinazione ? .accentoTenue : .sfondoLaterale))
                .padding(.horizontal, Spaziatura.space8.valore)
        )
    }
}

/// Width of the icon column, so every title starts at the same x whatever the symbol's width
/// (`person.2` is wider than `sun.max`): 20 pt, `space-16` + `space-4`.
private let larghezzaColonnaIcona = Spaziatura.space16.valore + Spaziatura.space4.valore

/// One selectable item: icon, title, counter. VoiceOver reads "Pratiche, 0".
private struct RigaDestinazione: View {
    let destinazione: Destinazione
    let contatore: Int?
    let rosso: Bool
    let selezionata: Bool

    var body: some View {
        HStack(spacing: Spaziatura.space8.valore) {
            Image(icona: destinazione.icona)
                .iconaProgecta()
                .foregroundStyle(.gettone(selezionata ? .accento : .testoSecondario))
                .frame(width: larghezzaColonnaIcona)
            Text(destinazione.titolo)
                .stileTesto(selezionata ? .titoloRiga : .corpo)
                .foregroundStyle(.gettone(.testoPrimario))
                .lineLimit(1)
            Spacer(minLength: Spaziatura.space4.valore)
            if let contatore {
                Contatore(contatore, variante: rosso ? .rossa : .neutra)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(destinazione.titolo))
        .accessibilityValue(Text(contatore.map(FormatoItaliano.intero) ?? ""))
    }
}

/// Group title ("Controlli", "Archivio", "Recenti"): `testo-secondario`, never `testo-terziario`
/// on the sidebar.
private struct IntestazioneGruppo: View {
    let titolo: LocalizedStringResource

    var body: some View {
        Text(titolo)
            .stileTesto(.etichettaGettone)
            .foregroundStyle(.gettone(.testoSecondario))
            .accessibilityAddTraits(.isHeader)
    }
}

/// Indented under Pratiche: saved filters, then "Recenti" with the last 5 pratiche opened.
/// Empty lists show nothing, not even the "Recenti" title: no fake rows in the app.
private struct SottoelenchiPratiche: View {
    let filtri: [FiltroSalvato]
    let recenti: [PraticaRecente]

    /// Indent under Pratiche: the mockup draws 30, the nearest token is `space-32` (known gap
    /// D5 of the mockup check).
    private var rientro: CGFloat { Spaziatura.space32.valore }

    var body: some View {
        ForEach(filtri) { filtro in
            Text(filtro.nome)
                .stileTesto(.secondario)
                .foregroundStyle(.gettone(.testoPrimario))
                .lineLimit(1)
                .padding(.leading, rientro)
        }
        if !recenti.isEmpty {
            IntestazioneGruppo(titolo: Testi.BarraLaterale.gruppoRecenti)
                .padding(.leading, rientro)
            ForEach(recenti.prefix(5)) { pratica in
                Text(pratica.titolo)
                    .stileTesto(.secondario)
                    .foregroundStyle(.gettone(.testoSecondario))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.leading, rientro)
                    .frame(height: Misura.pulsanteRiga.valore)
            }
        }
    }
}

/// Impostazioni, fixed at the bottom: it does not scroll with the list. With the mail not
/// connected: `rosso-pieno` dot and "Posta non collegata" in `rosso-testo` (mockup B2).
private struct RigaImpostazioni: View {
    let postaNonCollegata: Bool
    let azione: @MainActor () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(.gettone(.separatore))
                .frame(height: 1)
            Button(action: azione) {
                HStack(spacing: Spaziatura.space8.valore) {
                    Image(icona: Destinazione.impostazioni.icona)
                        .iconaProgecta()
                        .foregroundStyle(.gettone(.testoSecondario))
                        .frame(width: larghezzaColonnaIcona)
                    Text(Destinazione.impostazioni.titolo)
                        .stileTesto(.corpo)
                        .foregroundStyle(.gettone(.testoPrimario))
                    Spacer(minLength: Spaziatura.space4.valore)
                    if postaNonCollegata {
                        HStack(spacing: Spaziatura.space4.valore) {
                            Circle()
                                .fill(.gettone(.rossoPieno))
                                .frame(width: PuntoStato.diametro, height: PuntoStato.diametro)
                            Text(Testi.BarraLaterale.postaNonCollegata)
                                .stileTesto(.didascalia)
                                .foregroundStyle(.gettone(.rossoTesto))
                        }
                    }
                }
                .padding(.horizontal, Spaziatura.space16.valore)
                .frame(height: Misura.controllo.valore)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Label and value go on the Button itself: wrapping it in `accessibilityElement(children:
            // .ignore)` dropped the press action, so VoiceOver could not open Settings.
            .accessibilityLabel(Text(Destinazione.impostazioni.titolo))
            .accessibilityValue(postaNonCollegata ? Text(Testi.BarraLaterale.postaNonCollegata) : Text(verbatimVuoto))
            .padding(.vertical, Spaziatura.space8.valore)
        }
        .background(.gettone(.sfondoLaterale))
    }

    private var verbatimVuoto: String { "" }
}
