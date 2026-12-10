# Note for ticket 0.1: Xcode project, Mac and iPad target, local packages

Written 2026-12-10. Input for ticket 0.10 (end of Step 0 report).

## SQLiteData (prompt §2 rules 6 and 7)

| Item | Value |
| --- | --- |
| Package | `https://github.com/pointfreeco/sqlite-data`, product `SQLiteData` |
| Requirement in `Pacchetti/Archivio/Package.swift` | `from: "1.12.0"` (ticket floor) |
| Resolved version | `1.13.0` (latest tag on 2026-12-10, commit `e72164ceb92a10b62407624c98e5bc2c47d8c0e1`), pinned in every `Package.resolved` |
| Licence | MIT, "Copyright (c) 2025 Point-Free, Inc.", read in `LICENSE` of the 1.13.0 source |
| Used in | `Archivio` only. The placeholder only writes `import SQLiteData`, no API call |

Sources read on 2026-12-10, from a clone of tag 1.13.0:

- `git ls-remote --tags` of the repository, to find the latest release (1.13.0, above the 1.12 floor).
- `LICENSE`.
- `Package.swift`: platforms (iOS 16, macOS 13 minimum), products, traits, dependencies, `swift-tools-version: 6.4`.
- `README.md`, section "Installation": `.package(url: "https://github.com/pointfreeco/sqlite-data", from: …)` and `.product(name: "SQLiteData", package: "sqlite-data")`.
- `Sources/SQLiteData/Documentation.docc/Articles/PreparingDatabase.md` (first part: database connection, configuration).
- `Sources/SQLiteData/Internal/Exports.swift`: SQLiteData re-exports `Dependencies`, `StructuredQueriesSQLite` and GRDB types (`Database`, `DatabaseQueue`, `DatabasePool`, `DatabaseMigrator`, …).

Transitive packages. SQLiteData brings its own dependency graph, resolved by Swift Package Manager and
visible in `Package.resolved` (15 pins): combine-schedulers, GRDB.swift, swift-clocks,
swift-collections, swift-concurrency-extras, swift-custom-dump, swift-dependencies,
swift-identified-collections, swift-issue-reporting, swift-perception, swift-sharing,
swift-snapshot-testing, swift-structured-queries, swift-syntax. None is declared by a Progecta
manifest: the only external package declared in the whole project is `sqlite-data`, in `Archivio`.
The packages that depend on `Archivio` (Sincronizzazione, Importazione, Posta, Voce, Assistente,
Esportazioni) have a `Package.resolved` because they resolve `Archivio`'s graph, not because they
declare it.

## Structure

- `Progecta.xcodeproj`: one app target `Progecta` (SwiftUI, macOS 26.0 and iPadOS 26.0, `TARGETED_DEVICE_FAMILY = 2`, no iPhone, no Mac Catalyst, no "Designed for iPad"), one unhosted test target `ProgectaTests`, shared scheme `Progecta`. Folders `App/` and `Test/ProgectaTests/` are synchronized groups.
- Signing: automatic, empty team, "Sign to Run Locally" (`CODE_SIGN_IDENTITY = "-"`). No entitlements, no capabilities.
- HYPOTHESIS: bundle identifiers `dev.progecta.Progecta` and `dev.progecta.ProgectaTests` are provisional, to replace when Stefano gives the real ones for P4.
- `Pacchetti/<Name>`: nine local packages (`swift-tools-version: 6.2`, platforms `.macOS(.v26), .iOS(.v26)`), each with a placeholder type `Modulo<Name>` and one Swift Testing test. Internal dependencies exactly as the table in prompt §6.
- Placeholders with a README: `Estensioni/Condividi/` (no target yet), `Prototipi/`, `Test/Fixture/sintetiche/`, `Strumenti/`, `Config/`.

## Dependency check

`Test/ProgectaTests/ControlloDipendenzeTests.swift`, run by `xcodebuild … test` on the `Progecta` scheme.

- The allowed table is hard-coded (it is the specification), not derived from the manifests.
- It reads every `Pacchetti/*/Package.swift` (`.package(path:)` and `.package(url:)`; an unreadable `.package(` form fails the check) and every `.swift` file under `Sources/` and `Tests/` (`import`, `@testable import`, `public import`, `import struct X.Y`, …).
- It also checks that exactly the nine packages exist, and that any future Swift file in `Estensioni/Condividi/` imports only `Dominio`, `Archivio`, `Importazione`.
- External modules of the SQLiteData graph (`SQLiteData`, `GRDB`, `StructuredQueries…`, `Dependencies`, `Sharing`, …) may be imported only by `Archivio`.
- A second suite tests the checker itself on synthetic text (Dominio importing Archivio, Interfaccia importing Archivio and SQLiteData, forbidden path and URL in a manifest).

Limit: the check runs after the scheme compiles. A forbidden import of a module the package does not declare fails earlier, at compile time, and the test run stops there. Proof, 2026-12-10: added only `import Archivio` as first line of `Pacchetti/Dominio/Sources/Dominio/ModuloDominio.swift` (no manifest edit). `xcodebuild … test`: `** TEST FAILED **`, exit 65, with `error: Module dependency cycle: 'Dominio (Source Target) -> Archivio.swiftmodule -> Dominio.swiftmodule'` and `ModuloDominio.swift:1:8 unable to resolve module dependency: 'Archivio'`. Reverted, SHA-256 checked identical. So the case is blocked by the compiler, and the self-test suite proves the checker would also flag it.

Import parser. Comments (nested ones included) and string literals (`"…"`, `"""…"""`, raw `#"…"#`) are removed first, then an import is any declaration that starts a line or follows a `;`. Recognised: `import Foundation; import Archivio`, `import /* note */ Archivio`, comments over several lines, module names between backticks (`` import `SQLiteData` ``), attributes such as `@testable` and `@_spi(X)`. Imports written inside comments or strings are ignored. Regression tests for each form are in the self-test suite. `#if canImport(…)` blocks are checked like any other code (both branches).

Isolated proof of the import check, 2026-12-10, manifest untouched. Added only `import Foundation; import /* transitiva */ SQLiteData` to `Pacchetti/Sincronizzazione/Sources/Sincronizzazione/ModuloSincronizzazione.swift`. It compiles, because SQLiteData reaches Sincronizzazione through Archivio. `xcodebuild … test`: `** TEST FAILED **`, exit 65, one issue only:

```
Pacchetti/Sincronizzazione/Sources/Sincronizzazione/ModuloSincronizzazione.swift: Sincronizzazione may not import the external module SQLiteData
```

The manifest check and the self-test suite stayed green (12 tests at the time, before the backtick case was added; 1 issue). Reverted, SHA-256 of the source and of `Package.swift` checked identical.

Repeated on the final candidate with the module name between backticks, `` import Foundation; import /* transitiva */ `SQLiteData` ``: `** TEST FAILED **`, exit 65, 13 tests, the same single issue. Reverted, SHA-256 checked identical.

Manual proof, 2026-12-10. Added by hand to `Pacchetti/Interfaccia` a `.package(path: "../Archivio")` dependency, `"Archivio"` in the target dependencies, and `import Archivio` in `ModuloInterfaccia.swift`. Result of `xcodebuild … test -only-testing:ProgectaTests`: `** TEST FAILED **`, exit 65, with these messages:

```
Pacchetti/Interfaccia/Package.swift: Interfaccia may not depend on Archivio (allowed: ["Dominio"])
Pacchetti/Interfaccia/Sources/Interfaccia/ModuloInterfaccia.swift: Interfaccia may not import Archivio (allowed: ["Dominio"])
```

Reverted with an inverse edit. SHA-256 of both files checked identical to before the proof.

## Verified commands (prompt §14, adapted)

Run from the repository root with Xcode 27.2 (27B52), Swift 6.4.2.

```
xcodebuild -list -project Progecta.xcodeproj
xcodebuild -project Progecta.xcodeproj -scheme Progecta -destination 'platform=macOS' -skipMacroValidation build
xcrun simctl list devices available | grep -i "ipad pro"
xcodebuild -project Progecta.xcodeproj -scheme Progecta -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.5' -skipMacroValidation build
xcodebuild -project Progecta.xcodeproj -scheme Progecta -destination 'platform=macOS' -skipMacroValidation test
xcodebuild -project Progecta.xcodeproj -scheme Progecta -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.5' -skipMacroValidation test
for p in Dominio Archivio Sincronizzazione Importazione Posta Voce Assistente Esportazioni Interfaccia; do swift test --package-path Pacchetti/$p || break; done
git status --short
```

Notes on the commands:

- `-project Progecta.xcodeproj` is not required (verified: `xcodebuild -list` without it works from the repository root, which holds one project), kept to be explicit.
- `xcodebuild -list` also lists one scheme per local package (Archivio, Assistente, …): Xcode generates them. The project scheme is `Progecta`.
- Three "iPad Pro 13-inch (M5)" simulators exist on this Mac (iOS 26.5, 27.0, 27.2), so the destination needs `OS=`. `OS=26.5` also proves the iPadOS 26 deployment floor.
- `-skipMacroValidation`: SQLiteData's graph contains Swift macros. Verified without the flag on a fresh derived-data folder: `** BUILD FAILED **` with `Macro "PerceptionMacros" from package "swift-perception" must be enabled before it can be used` (same for `StructuredQueriesMacros` and `StructuredQueriesSQLiteMacros`). Command-line builds need the flag; in Xcode, trust the macros once when asked.
- Tests verified on 2026-12-10: macOS and iPad (iOS 26.5) `** TEST SUCCEEDED **`, 13 tests in 2 suites; `swift test` passed for all nine packages (1 test each).
- The package tests are not part of the `Progecta` scheme: the scheme reference form tried (`BlueprintIdentifier = "<Name>Tests"`, `ReferencedContainer = "container:Pacchetti/<Name>"`, in Testables and build entries) ran 0 package tests, so it was removed. They run with `swift test` per package, as above.
- `git grep … Mail.(Send|ReadWrite)` and `Strumenti/controlla-nomi.sh` from §14 are not applicable yet (no mail code; the script arrives with ticket 0.2).
- Build artifacts: `swift test` creates `.build/` and `.swiftpm/` in each package and Xcode creates `xcuserdata/`. There is no `.gitignore` until ticket 0.2: do not commit them.

## Launch

- macOS: `open -n …/Debug/Progecta.app` opens one empty window titled "Progecta" (System Events: window `Progecta`, size 900×450), no permission or account prompt.
- iPad Pro 13-inch (M5), iOS 26.5 simulator: installed with `xcrun simctl install`, launched with `xcrun simctl launch <udid> dev.progecta.Progecta`, empty white window, no prompt.
