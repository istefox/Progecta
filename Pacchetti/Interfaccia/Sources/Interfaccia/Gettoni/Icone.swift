import Dominio
import SwiftUI

/// Where an icon of prompt §4.8 is used.
public enum GruppoIcone: String, CaseIterable, Hashable, Sendable {
    case barraLaterale = "Barra laterale"
    case barraStrumenti = "Barra degli strumenti"
    case tipiEvento = "Tipi di evento"
    case stati = "Stati"
    case natura = "Natura"
    case propostaAutomatica = "Proposta automatica"
}

/// An SF Symbol of the icon table of ticket 0.6 (prompt §4.8, plus Natura §4.5 and proposta §5), regular weight, `icona` (16 pt) on Mac and `icona-ipad` (20 pt)
/// on iPad. Every symbol name is checked against the system library by a test.
public struct Icona: Hashable, Sendable {
    /// Italian label of the entry.
    public let voce: String
    /// SF Symbol name.
    public let simbolo: String
    public let gruppo: GruppoIcone

    /// Icon size of the platform, from the measure tokens.
    public static func dimensione(_ piattaforma: Piattaforma = .corrente) -> CGFloat {
        piattaforma == .mac ? Misura.icona.valore : Misura.iconaIpad.valore
    }

    public enum BarraLaterale {
        public static let oggi = Icona(voce: "Oggi", simbolo: "sun.max", gruppo: .barraLaterale)
        public static let pratiche = Icona(voce: "Pratiche", simbolo: "folder", gruppo: .barraLaterale)
        public static let inArrivo = Icona(voce: "In arrivo", simbolo: "tray.and.arrow.down", gruppo: .barraLaterale)
        public static let avanzamento = Icona(voce: "Avanzamento", simbolo: "chart.bar.xaxis", gruppo: .barraLaterale)
        public static let registroInvii = Icona(voce: "Registro invii", simbolo: "paperplane", gruppo: .barraLaterale)
        public static let daRiconfermare = Icona(voce: "Da riconfermare", simbolo: "arrow.triangle.2.circlepath", gruppo: .barraLaterale)
        public static let cartaNonAllineata = Icona(voce: "Carta non allineata", simbolo: "exclamationmark.triangle", gruppo: .barraLaterale)
        public static let catalogo = Icona(voce: "Catalogo", simbolo: "shippingbox", gruppo: .barraLaterale)
        public static let anagrafiche = Icona(voce: "Anagrafiche", simbolo: "person.2", gruppo: .barraLaterale)
        public static let cestino = Icona(voce: "Cestino", simbolo: "trash", gruppo: .barraLaterale)
        public static let impostazioni = Icona(voce: "Impostazioni", simbolo: "gearshape", gruppo: .barraLaterale)

        public static let tutte = [
            oggi, pratiche, inArrivo, avanzamento, registroInvii, daRiconfermare, cartaNonAllineata,
            catalogo, anagrafiche, cestino, impostazioni,
        ]
    }

    public enum BarraStrumenti {
        public static let cerca = Icona(voce: "Cerca", simbolo: "magnifyingglass", gruppo: .barraStrumenti)
        public static let cattura = Icona(voce: "Cattura", simbolo: "plus", gruppo: .barraStrumenti)
        public static let registraInvio = Icona(voce: "Registra invio", simbolo: "paperplane", gruppo: .barraStrumenti)
        public static let telefonata = Icona(voce: "Telefonata", simbolo: "mic", gruppo: .barraStrumenti)
        public static let posta = Icona(voce: "Posta", simbolo: "envelope", gruppo: .barraStrumenti)
        public static let icloudAttivo = Icona(voce: "iCloud attivo", simbolo: "checkmark.icloud", gruppo: .barraStrumenti)
        public static let icloudNonAttivo = Icona(voce: "iCloud non attivo", simbolo: "icloud.slash", gruppo: .barraStrumenti)
        public static let icloudInCorso = Icona(voce: "iCloud in corso", simbolo: "arrow.triangle.2.circlepath.icloud", gruppo: .barraStrumenti)
        public static let icloudErrore = Icona(voce: "iCloud errore", simbolo: "exclamationmark.icloud", gruppo: .barraStrumenti)
        public static let ispettore = Icona(voce: "Ispettore", simbolo: "sidebar.right", gruppo: .barraStrumenti)

        public static let tutte = [
            cerca, cattura, registraInvio, telefonata, posta, icloudAttivo, icloudNonAttivo, icloudInCorso,
            icloudErrore, ispettore,
        ]
    }

    public enum TipiEvento {
        public static let posta = Icona(voce: "Posta", simbolo: "envelope", gruppo: .tipiEvento)
        public static let invio = Icona(voce: "Invio", simbolo: "paperplane.fill", gruppo: .tipiEvento)
        public static let telefonata = Icona(voce: "Telefonata", simbolo: "phone", gruppo: .tipiEvento)
        public static let nota = Icona(voce: "Nota", simbolo: "note.text", gruppo: .tipiEvento)
        public static let calcolo = Icona(voce: "Calcolo", simbolo: "function", gruppo: .tipiEvento)
        public static let sessioneAI = Icona(voce: "Sessione AI", simbolo: "sparkles", gruppo: .tipiEvento)
        public static let offerta = Icona(voce: "Offerta", simbolo: "eurosign.circle", gruppo: .tipiEvento)
        public static let disegno = Icona(voce: "Disegno", simbolo: "pencil.and.ruler", gruppo: .tipiEvento)
        public static let misura = Icona(voce: "Misura", simbolo: "waveform.path.ecg", gruppo: .tipiEvento)
        public static let relazione = Icona(voce: "Relazione", simbolo: "doc.text", gruppo: .tipiEvento)
        public static let foto = Icona(voce: "Foto", simbolo: "photo", gruppo: .tipiEvento)
        public static let questionario = Icona(voce: "Questionario", simbolo: "list.bullet.clipboard", gruppo: .tipiEvento)
        public static let dato = Icona(voce: "Dato", simbolo: "number", gruppo: .tipiEvento)
        public static let rettifica = Icona(voce: "Rettifica", simbolo: "arrow.uturn.backward", gruppo: .tipiEvento)

        public static let tutte = [
            posta, invio, telefonata, nota, calcolo, sessioneAI, offerta, disegno, misura, relazione, foto,
            questionario, dato, rettifica,
        ]
    }

    public enum Stati {
        public static let disponibileOffline = Icona(voce: "Disponibile offline", simbolo: "icloud.fill", gruppo: .stati)
        public static let nonScaricata = Icona(voce: "Non scaricata", simbolo: "icloud", gruppo: .stati)
        public static let immutabile = Icona(voce: "Immutabile", simbolo: "lock", gruppo: .stati)

        public static let tutte = [disponibileOffline, nonScaricata, immutabile]
    }

    public enum NaturaValore {
        public static let misurato = Icona(voce: "Misurato", simbolo: "ruler", gruppo: .natura)
        public static let daProva = Icona(voce: "Da prova", simbolo: "testtube.2", gruppo: .natura)
        public static let daCatalogo = Icona(voce: "Da catalogo", simbolo: "book.closed", gruppo: .natura)
        public static let daOfferta = Icona(voce: "Da offerta", simbolo: "eurosign", gruppo: .natura)
        public static let teorico = Icona(voce: "Teorico", simbolo: "function", gruppo: .natura)
        public static let stimato = Icona(voce: "Stimato", simbolo: "questionmark", gruppo: .natura)

        public static let tutte = [misurato, daProva, daCatalogo, daOfferta, teorico, stimato]

        /// Icon of a Natura of `Dominio`.
        public static func per(_ natura: Natura) -> Icona {
            switch natura {
            case .misurato: misurato
            case .daProva: daProva
            case .daCatalogo: daCatalogo
            case .daOfferta: daOfferta
            case .teorico: teorico
            case .stimato: stimato
            }
        }
    }

    public enum PropostaAutomatica {
        public static let proposta = Icona(voce: "Proposta automatica", simbolo: "wand.and.stars", gruppo: .propostaAutomatica)
        public static let assistente = Icona(voce: "Proposta dell'assistente", simbolo: "sparkles", gruppo: .propostaAutomatica)

        public static let tutte = [proposta, assistente]
    }

    /// Every entry of the icon table, in table order.
    public static let tutte: [Icona] = BarraLaterale.tutte + BarraStrumenti.tutte + TipiEvento.tutte
        + Stati.tutte + NaturaValore.tutte + PropostaAutomatica.tutte
}

/// A solid status dot of prompt §4.8, drawn as a circle, not a symbol.
public struct PuntoStato: Hashable, Sendable {
    public let voce: String
    public let colore: Gettone

    /// Diameter, 8 pt: the `space-8` token, since the 41 measures have no dot size.
    public static let diametro = Spaziatura.space8.valore

    public static let sollecitoRicevuto = PuntoStato(voce: "Sollecito ricevuto", colore: .rossoPieno)
    public static let daRiconfermare = PuntoStato(voce: "Da riconfermare", colore: .arancionePieno)

    public static let tutti = [sollecitoRicevuto, daRiconfermare]
}

extension Image {
    /// Image of a design-system icon. Apply `.iconaProgecta()` for size and weight.
    public init(icona: Icona) { self.init(systemName: icona.simbolo) }
}

extension View {
    /// Regular weight, `icona` (Mac) or `icona-ipad` (iPad) size.
    public func iconaProgecta(_ piattaforma: Piattaforma = .corrente) -> some View {
        font(.system(size: Icona.dimensione(piattaforma), weight: .regular))
    }
}
