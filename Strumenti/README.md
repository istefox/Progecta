# Strumenti

Developer scripts.

- `controlla-nomi.sh`: checks that no entry of the local list `.nomi-vietati.txt` (repository
  root, excluded from git) appears in the content or the paths of tracked files, in the working
  tree and in the index. Exit 0 "nessun nome trovato", 1 entry found (file and line printed,
  never the entry), 2 list missing, empty or invalid. Optional argument: another list path.
- `genera-gettoni.swift`: regenerates the design tokens of `Pacchetti/Interfaccia` (colour asset
  catalog and `Gettoni/GettoniGenerati.swift`) from the repository copy of `tokens.json`
  (`Pacchetti/Interfaccia/Tests/InterfacciaTests/Risorse/tokens.json`). Run from the repository
  root: `swift Strumenti/genera-gettoni.swift`. When the design system changes, replace the copy
  with the new `tokens.json`, run the script, then the Interfaccia tests.
- `eccezioni-colori.txt`: the only list of exceptions to the "no hand-written colour" check
  (`Test/ProgectaTests/ControlloColoriTests.swift`). One repository-relative path per line, with
  the reason after `#`.
- `controlla-stringhe.sh`: flags visible strings written directly in SwiftUI views, that is a
  string literal (also `verbatim:` and raw `#"…"#`) passed as first argument to `Text`, `Label`,
  `Button`, `TextField`, `SecureField`, `Toggle`, `Picker`, `Menu`, `Section`, `Link`, `Tab`,
  `LabeledContent`, `ContentUnavailableView`, `GroupBox`, `DisclosureGroup` or to the modifiers
  `.navigationTitle`, `.navigationSubtitle`, `.help`, `.accessibilityLabel`,
  `.accessibilityHint`, `.confirmationDialog`, `.alert`. Visible texts come from the string
  catalog through `Testi` (package `Interfaccia`). Default scope: `App/`, `Estensioni/`,
  `Pacchetti/*/Sources`; optional arguments: other files or folders. Exit 0 "nessuna stringa
  letterale", 1 literals found (file and line printed), 2 the check could not run (path
  missing, `find` error, unreadable file): never a false "clean". It uses no here-document
  and no temporary file, so a missing or read-only temporary folder does not change the result.
  It is a line-based heuristic, not a parser, so it is not fully reliable and review still
  checks views. It does not catch: a literal on the line after the opening parenthesis, a
  string first stored in a variable or constant and then passed to a view, interpolated
  `LocalizedStringKey` built elsewhere, views not in the list above. False positives: a
  literal inside a `/* … */` block comment or a trailing `//` comment is reported (whole-line
  `//` comments are skipped). Test folders (`*/Tests/*`) and development previews
  (`*/Anteprime/*`, technical token labels, not product text) are not checked.
- `test-controlla-stringhe.sh`: regression test of `controlla-stringhe.sh` on the fixtures in
  `fixture-controlla-stringhe/` (dirty: exit 1 with 7 lines; clean: exit 0; missing path,
  unreadable file: exit 2; temporary folder not writable: still exit 1; a literal under
  `Anteprime/` is not reported). Exit 0 all cases pass.
