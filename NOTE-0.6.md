# Note for ticket 0.6: Interfaccia, colour tokens, typography, measures, icons

Written 2026-12-11. Input for ticket 0.10 (end of Step 0 report).

## Source of the tokens

| Item | Value |
| --- | --- |
| Source | `docs/Progecta_Mockup/Lotto_A_Sistema_di_design/tokens.json` (main checkout, read only) |
| Copy in the repository | `Pacchetti/Interfaccia/Tests/InterfacciaTests/Risorse/tokens.json` |
| SHA-256 of both | `237c98f60948b22d7562362db93a4d389283d4c3cf7e79d84c4902abb74d96d5` (identical on 2026-12-11) |
| Generator | `swift Strumenti/genera-gettoni.swift` (repository root), writes `Sources/Interfaccia/Risorse/Colori.xcassets` and `Sources/Interfaccia/Gettoni/GettoniGenerati.swift`. Running it twice gives the same output |
| Counts | 64 colours (light and dark), 16 text styles (8 `mac-`, 8 `ipad-`), 6 spacings, 6 radii, 41 measures, 2 opacities. No token added |

Names keep the hyphen form of the design system (`sfondo-finestra`). The prompt writes the same
names with a dot (`sfondo.finestra`): the mapping is one to one, stated in the generator header and
in the header of `GettoniGenerati.swift`. Swift identifiers are lowerCamelCase (`Gettone.sfondoFinestra`).

`fase-bordo` is the only translucent colour: alpha 0.40 (102/255) in both themes, as in the source.
`radius-capsula` is 9999 as in the source (the CSS way to say capsule); views draw it with `Capsule()`.

## Decisions applied

- `testo-terziario` #6E6E73 light, #97979E dark (decision of 10/12/2026). The test checks 4.5:1 on
  finestra, contenuto, ispettore, rialzato, alternato in light and on all six backgrounds in dark.
  Never on the light sidebar (4.30:1, the colour is not used there). No 4.27 exception.
- `bordo-controllo` at least 3:1 on all six backgrounds, both themes (decision D1).
- No Vibrofer colour or font in the package: every colour comes from `tokens.json`, every font is
  SF Pro or SF Mono through `Font.system`.

## Contrast measured (WCAG 2.1, from the colours the compiled catalog resolves)

| Pair | Threshold | Lowest light | Lowest dark |
| --- | --- | --- | --- |
| testo-primario on the 6 backgrounds | 5.4 | 14.28 (laterale) | 13.14 (rialzato) |
| testo-secondario on the 6 backgrounds | 5.4 | 5.47 (laterale) | 6.13 |
| testo-terziario on the 5 backgrounds (6 in dark) | 4.5 | 4.66 (finestra) | 4.93 (rialzato) |
| `<colore>-testo` on `<colore>-tenue` | 4.6 | 4.62 (giallo) | 4.61 (marrone) |
| `fase-N-testo` on `fase-N-fondo` | 5.1 | 5.15 (fase 7) | 5.14 (fase 6) |
| bordo-controllo on the 6 backgrounds | 3.0 | 3.07 (laterale) | 3.22 (rialzato) |
| su-pieno / su-pieno-caldo on the 8 pieni (rule 1) | 4.5 | 4.55 (grigio) | 6.80 (rosso) |

Rule 1: `su-pieno-caldo` on `giallo-pieno` and `arancione-pieno`, `su-pieno` on the other six.

## SF Symbols (prompt §4.8)

46 symbol entries in six groups, as the ticket table lists them: barra laterale 11, barra degli
strumenti 10, tipi di evento 14, stati 3 (prompt §4.8), natura 6 (§4.5), proposta automatica 2 (§5).
42 distinct names (`paperplane`, `envelope`, `function`, `sparkles` appear twice), plus the two
state dots. All regular weight, 16 pt on Mac (`icona`) and 20 pt on iPad (`icona-ipad`). No
substitution. `SimboliTests.tabellaDelPrompt` holds the table written out from the ticket and
compares it with `Icona.tutte`, label and symbol. `Icona.NaturaValore.per(_:)` maps every `Natura`
of `Dominio` to its icon (the Natura shapes themselves are out of scope).

- Every name is in the host symbol library: `/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist`
  on macOS 27.2. All were introduced in 2023 or earlier (latest: `arrow.triangle.2.circlepath.icloud`,
  2023, macOS 14 / iOS 17; `pencil.and.ruler`, `list.bullet.clipboard`, `eurosign` 2022), so they
  exist on macOS 26 and iPadOS 26. macOS 26 itself is inferred from the plist: the host runs 27.2.
- `SimboliTests` loads every name at runtime: on macOS 27.2 (`NSImage(systemSymbolName:)`) and on
  the iPadOS 26.5 simulator (`UIImage(systemName:)`).
- The two state dots (sollecito ricevuto `rosso-pieno`, da riconfermare `arancione-pieno`) are
  circles, not symbols. Diameter 8 pt, from `space-8`: the 41 measures have no dot size and no
  token was added.

## Choices to know

- `Attore` (Io, Collega, Cliente, Fornitore, Interno) is defined in `Interfaccia`: `Dominio` has
  `TipoPalla`, which has no Interno. `Attore(TipoPalla)` maps the four shared cases, `nessuno` gives nil.
  Colours: Io blu, Collega viola, Cliente grigio, Fornitore marrone, Interno giallo.
- Typography has one access point, `.stileTesto(_:)`. It picks the `mac-` or `ipad-` variant from
  the platform. On iPad size and line height scale with Dynamic Type (`@ScaledMetric`), relative to
  the system style that has the same default metrics (title, title3, headline, body, subheadline,
  footnote). Line height uses `.lineHeight(.exact(points:))` (SDK 26). Mono is SF Mono with
  `monospacedDigit()`.
- "No hand-written colour" check: `Test/ProgectaTests/ControlloColoriTests.swift`, run by the
  `Progecta` scheme. It scans `.swift` files under App, Pacchetti, Estensioni, Prototipi, Test and
  Strumenti, ignoring comments but not strings. Exceptions only in `Strumenti/eccezioni-colori.txt`
  (two files: the check itself, and `ContrastoTests.swift`, which pins the decided testo-terziario
  values). It fails on the synthetic fixture `Test/Fixture/sintetiche/colore-scritto-a-mano.swift.txt`
  (10 violations, every rule fires; explicit `.init` and `#colorLiteral` included).

## Mockup values without a token

Colours: none. Every screen colour of the mockup maps to a token (`docs/confronto-mockup-passo-0.md`, D5).

Measures: some mockup sizes are not tokens, listed in D5 of the same document (for example the
"Cerca" field on iPad, 36 pt high, nearest token `controllo-ipad` 44; sidebar counter 18, nearest
`gettone-stato` 20; iCloud icon 18, nearest `icona` 16; toolbar separator 1 x 20, no token). Decision
D5 (10/12/2026): native control plus nearest token, no new token, each gap in the report's list of
intended differences. This ticket added no token.

## Commands verified on 2026-12-11

Build artifacts in a scratch folder outside the worktree (`--scratch-path`, `-derivedDataPath`).

- `swift test --package-path Pacchetti/Interfaccia`: all green.
- `xcodebuild -project Progecta.xcodeproj -scheme Progecta -destination 'platform=macOS' -skipMacroValidation test`: all green (includes the dependency check of 0.1 and the colour check).
- Same with `-destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.5'`.
- `xcodebuild -scheme Interfaccia -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.5' -skipMacroValidation test` from `Pacchetti/Interfaccia`: package tests on iPadOS, including the SF Symbols check.

## Limits

- Previews A1 Colori, A2 Tipografia, A3 Icone were checked by rendering their content to PNG with
  `ImageRenderer` in a scratch copy of the package, not in the Xcode canvas: the Xcode MCP
  (RenderPreview) is disabled in this session.
