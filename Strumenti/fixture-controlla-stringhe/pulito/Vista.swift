import SwiftUI
import Interfaccia
struct V: View {
    let valore: String
    var body: some View {
        Text(Testi.BarraLaterale.oggi)
        Text(verbatim: valore)
        Label(Testi.BarraLaterale.cestino, systemImage: "trash")
        Button(Testi.BarraStrumenti.cerca) {}
        // Text("commento")
    }
}
