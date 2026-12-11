import SwiftUI
struct V: View {
    var body: some View {
        Text("Oggi")
        Text(verbatim: "Pratiche")
        Label("Cestino", systemImage: "trash")
        Button("Cerca") {}
        Toggle( "Attivo", isOn: .constant(true))
        Text(#"Raw"#)
        List {}.navigationTitle("Catalogo")
        // Text("commento")
        MyText("non una vista SwiftUI")
    }
}
