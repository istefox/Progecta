// Generates the design tokens of the `Interfaccia` package from `tokens.json`.
//
// Usage, from the repository root:
//
//     swift Strumenti/genera-gettoni.swift [path/to/tokens.json]
//
// Default input: `Pacchetti/Interfaccia/Tests/InterfacciaTests/Risorse/tokens.json`, the copy of
// `docs/Progecta_Mockup/Lotto_A_Sistema_di_design/tokens.json` kept in the repository.
//
// Output (both overwritten on every run, never edit them by hand):
// - `Pacchetti/Interfaccia/Sources/Interfaccia/Risorse/Colori.xcassets`: one colour set per colour
//   token, light and dark variants.
// - `Pacchetti/Interfaccia/Sources/Interfaccia/Gettoni/GettoniGenerati.swift`: token names,
//   usage notes, typography metrics, spacing, radii, measures and opacities.
//
// Token names keep the hyphen form of the design system (`sfondo-finestra`); the design prompt
// writes the same names with a dot (`sfondo.finestra`), one to one. Swift identifiers are the
// lowerCamelCase form (`sfondoFinestra`).

import Foundation

let radice = URL(filePath: FileManager.default.currentDirectoryPath)
let percorsoIngresso = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "Pacchetti/Interfaccia/Tests/InterfacciaTests/Risorse/tokens.json"
let sorgenti = radice.appending(path: "Pacchetti/Interfaccia/Sources/Interfaccia")
let catalogo = sorgenti.appending(path: "Risorse/Colori.xcassets")
let fileSwift = sorgenti.appending(path: "Gettoni/GettoniGenerati.swift")

func fallisci(_ messaggio: String) -> Never {
    FileHandle.standardError.write(Data("genera-gettoni: \(messaggio)\n".utf8))
    exit(1)
}

guard FileManager.default.fileExists(atPath: radice.appending(path: "Pacchetti/Interfaccia").path) else {
    fallisci("run from the repository root")
}
guard let dati = FileManager.default.contents(atPath: percorsoIngresso),
      let json = try? JSONSerialization.jsonObject(with: dati) as? [String: Any]
else { fallisci("cannot read \(percorsoIngresso)") }

// MARK: - Helpers

func identificatore(_ nome: String) -> String {
    let parti = nome.split(separator: "-").map(String.init)
    guard let prima = parti.first else { fallisci("empty token name") }
    return prima + parti.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
}

func letterale(_ testo: String) -> String {
    "\"" + testo.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
}

func numero(_ valore: String, unita: String) -> String {
    guard valore.hasSuffix(unita), Double(valore.dropLast(unita.count)) != nil else {
        fallisci("unexpected value \(valore)")
    }
    return String(valore.dropLast(unita.count))
}

func gettoni(_ chiave: String) -> [[String: Any]] {
    guard let gruppo = json[chiave] as? [String: Any], let elenco = gruppo["tokens"] as? [[String: Any]] else {
        fallisci("missing group \(chiave)")
    }
    return elenco
}

func stringa(_ dizionario: [String: Any], _ chiave: String) -> String {
    guard let valore = dizionario[chiave] as? String else { fallisci("missing \(chiave) in \(dizionario)") }
    return valore
}

/// `#rrggbb` or `#rrggbbaa` to the components of an asset catalog colour.
func componenti(_ esadecimale: String) -> [String: String] {
    let cifre = esadecimale.dropFirst()
    guard esadecimale.hasPrefix("#"), cifre.count == 6 || cifre.count == 8,
          cifre.allSatisfy(\.isHexDigit) else { fallisci("invalid colour \(esadecimale)") }
    let coppie = stride(from: 0, to: cifre.count, by: 2).map { i -> String in
        let inizio = cifre.index(cifre.startIndex, offsetBy: i)
        return String(cifre[inizio..<cifre.index(inizio, offsetBy: 2)]).uppercased()
    }
    let alfa = coppie.count == 4 ? Double(Int(coppie[3], radix: 16)!) / 255 : 1
    return [
        "red": "0x" + coppie[0], "green": "0x" + coppie[1], "blue": "0x" + coppie[2],
        "alpha": String(format: "%.3f", alfa),
    ]
}

func scrivi(_ testo: String, in url: URL) {
    do {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(testo.utf8).write(to: url)
    } catch { fallisci("cannot write \(url.path): \(error)") }
}

func jsonOrdinato(_ oggetto: Any) -> String {
    guard let dati = try? JSONSerialization.data(withJSONObject: oggetto, options: [.prettyPrinted, .sortedKeys]) else {
        fallisci("cannot encode JSON")
    }
    return String(decoding: dati, as: UTF8.self) + "\n"
}

// MARK: - Colours: asset catalog

guard let colore = json["color"] as? [String: Any], let colori = colore["tokens"] as? [[String: Any]] else {
    fallisci("missing color tokens")
}
if FileManager.default.fileExists(atPath: catalogo.path) {
    do { try FileManager.default.removeItem(at: catalogo) } catch { fallisci("cannot replace \(catalogo.path)") }
}
let info: [String: Any] = ["author": "xcode", "version": 1]
scrivi(jsonOrdinato(["info": info]), in: catalogo.appending(path: "Contents.json"))
for gettone in colori {
    let nome = stringa(gettone, "name")
    guard let valore = gettone["value"] as? [String: String], let chiaro = valore["light"], let scuro = valore["dark"] else {
        fallisci("colour \(nome) without light and dark")
    }
    let contenuto: [String: Any] = [
        "colors": [
            ["color": ["color-space": "srgb", "components": componenti(chiaro)], "idiom": "universal"],
            [
                "appearances": [["appearance": "luminosity", "value": "dark"]],
                "color": ["color-space": "srgb", "components": componenti(scuro)],
                "idiom": "universal",
            ],
        ],
        "info": info,
    ]
    scrivi(jsonOrdinato(contenuto), in: catalogo.appending(path: "\(nome).colorset/Contents.json"))
}

// MARK: - Swift

var s = """
// Generated by Strumenti/genera-gettoni.swift from tokens.json. Do not edit by hand:
// change tokens.json, run `swift Strumenti/genera-gettoni.swift`, and the coherence tests.
//
// Raw values are the token names of the design system, hyphen form (`sfondo-finestra`).
// The design prompt writes them with a dot (`sfondo.finestra`): the mapping is one to one.

import CoreGraphics


"""

s += "/// The \(colori.count) colour tokens. Each one is a colour set, light and dark, in `Colori.xcassets`.\n"
s += "public enum Gettone: String, CaseIterable, Sendable {\n"
for g in colori { s += "    case \(identificatore(stringa(g, "name"))) = \(letterale(stringa(g, "name")))\n" }
s += "\n    /// Usage note of the design system.\n    public var uso: String {\n        switch self {\n"
for g in colori { s += "        case .\(identificatore(stringa(g, "name"))): \(letterale(stringa(g, "usage")))\n" }
s += "        }\n    }\n}\n\n"

guard let tipo = json["type"] as? [String: Any], let gruppi = tipo["groups"] as? [[String: Any]] else {
    fallisci("missing type groups")
}
var stili: [String: [String: [String: Any]]] = [:]   // base name -> platform -> style
var ordine: [String] = []
for gruppo in gruppi {
    guard let elenco = gruppo["styles"] as? [[String: Any]] else { fallisci("group without styles") }
    for stile in elenco {
        let nome = stringa(stile, "name")
        let piattaforma: String
        if nome.hasPrefix("mac-") { piattaforma = "mac" } else if nome.hasPrefix("ipad-") { piattaforma = "ipad" } else {
            fallisci("style \(nome) without mac- or ipad- prefix")
        }
        let base = String(nome.dropFirst(piattaforma.count + 1))
        if stili[base] == nil { ordine.append(base); stili[base] = [:] }
        stili[base]![piattaforma] = stile
    }
}
let pesi = [400: "regolare", 500: "medio", 600: "semigrassetto", 700: "grassetto"]
s += "/// The \(ordine.count) text styles. Each has a `mac-` and an `ipad-` variant.\n"
s += "public enum StileTesto: String, CaseIterable, Sendable {\n"
for base in ordine { s += "    case \(identificatore(base)) = \(letterale(base))\n" }
s += "\n    /// Size, line height, weight and family of the variant for `piattaforma`.\n"
s += "    public func metrica(_ piattaforma: Piattaforma) -> MetricaTesto {\n        switch (self, piattaforma) {\n"
for base in ordine {
    for piattaforma in ["mac", "ipad"] {
        guard let stile = stili[base]?[piattaforma] else { fallisci("style \(base) without \(piattaforma)") }
        guard let peso = stile["fontWeight"] as? Int, let nomePeso = pesi[peso] else { fallisci("weight of \(base)") }
        let famiglia = (stile["family"] as? String) == "mono" ? "mono" : "sans"
        s += "        case (.\(identificatore(base)), .\(piattaforma)): MetricaTesto(corpo: \(numero(stringa(stile, "fontSize"), unita: "px"))"
        s += ", interlinea: \(numero(stringa(stile, "lineHeight"), unita: "px")), peso: .\(nomePeso), famiglia: .\(famiglia))\n"
    }
}
s += "        }\n    }\n\n    /// Usage note of the design system.\n    public var uso: String {\n        switch self {\n"
for base in ordine { s += "        case .\(identificatore(base)): \(letterale(stringa(stili[base]!["mac"]!, "usage")))\n" }
s += "        }\n    }\n\n    /// Sample text of the design system.\n    public var esempio: String {\n        switch self {\n"
for base in ordine { s += "        case .\(identificatore(base)): \(letterale(stringa(stili[base]!["mac"]!, "sample")))\n" }
s += "        }\n    }\n}\n\n"

func famiglia(_ chiave: String, tipo nomeTipo: String, unita: String, documento: String) {
    let elenco = gettoni(chiave)
    s += "/// \(documento)\n"
    s += "public enum \(nomeTipo): String, CaseIterable, Sendable {\n"
    for g in elenco { s += "    case \(identificatore(stringa(g, "name"))) = \(letterale(stringa(g, "name")))\n" }
    s += "\n    /// Value of the design system\(unita.isEmpty ? "" : ", in points").\n"
    s += "    public var valore: CGFloat {\n        switch self {\n"
    for g in elenco {
        let valore = unita.isEmpty ? stringa(g, "value") : numero(stringa(g, "value"), unita: unita)
        guard Double(valore) != nil else { fallisci("value of \(stringa(g, "name"))") }
        s += "        case .\(identificatore(stringa(g, "name"))): \(valore)\n"
    }
    s += "        }\n    }\n\n    /// Usage note of the design system.\n    public var uso: String {\n        switch self {\n"
    for g in elenco { s += "        case .\(identificatore(stringa(g, "name"))): \(letterale(stringa(g, "usage")))\n" }
    s += "        }\n    }\n}\n\n"
}
famiglia("spacing", tipo: "Spaziatura", unita: "px", documento: "The \(gettoni("spacing").count) spacing tokens, 4 pt grid.")
famiglia("radius", tipo: "Raggio", unita: "px", documento: "The \(gettoni("radius").count) corner radius tokens. `radiusCapsula` (9999) means a capsule: draw it with `Capsule()`.")
famiglia("misure", tipo: "Misura", unita: "px", documento: "The \(gettoni("misure").count) structural measures. No suffix for Mac, `-ipad` suffix for iPad.")
famiglia("opacita", tipo: "Opacita", unita: "", documento: "The \(gettoni("opacita").count) opacity tokens.")

scrivi(String(s.dropLast()), in: fileSwift)
print("genera-gettoni: \(colori.count) colours, \(ordine.count * 2) text styles, \(gettoni("spacing").count) spacings, \(gettoni("radius").count) radii, \(gettoni("misure").count) measures, \(gettoni("opacita").count) opacities")
