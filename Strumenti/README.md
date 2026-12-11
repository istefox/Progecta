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
