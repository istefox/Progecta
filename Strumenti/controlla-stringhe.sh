#!/usr/bin/env bash
# Flags visible strings written directly in SwiftUI views (prompt §2 rule 8, ticket 0.7):
# a string literal passed as first argument to Text, Label, Button and the other text-taking
# SwiftUI views and modifiers listed below. Views take their texts from the string catalog
# through `Testi` (package Interfaccia).
#
# Compatible with bash 3.2 and BSD/POSIX grep -E. Line-based heuristic: see Strumenti/README.md
# for what it does not catch.
#
# Usage: Strumenti/controlla-stringhe.sh [file or folder ...]
# Without arguments it checks App/, Estensioni/ and Pacchetti/*/Sources from the repository root.
# Exit 0 "nessuna stringa letterale", 1 literals found (file:line printed), 2 the check could
# not run (path missing, find error, unreadable file).
#
# Written for /bin/bash 3.2 (macOS): no mapfile, no associative arrays, no ${v^^}.

set -euo pipefail
export LC_ALL=en_US.UTF-8

radice=$(cd "$(dirname "$0")/.." && pwd)

if [ $# -gt 0 ]; then
    percorsi=("$@")
else
    percorsi=("$radice/App" "$radice/Estensioni")
    for sorgenti in "$radice"/Pacchetti/*/Sources; do
        [ -d "$sorgenti" ] && percorsi+=("$sorgenti")
    done
fi

for percorso in "${percorsi[@]}"; do
    if [ ! -e "$percorso" ]; then
        echo "controlla-stringhe: percorso inesistente: $percorso" >&2
        exit 2
    fi
done

# A view or modifier name, optional spaces, "(", optional spaces, optional `verbatim:` label,
# then a double quote. `#"` raw strings are caught too.
viste='(Text|Label|Button|TextField|SecureField|Toggle|Picker|Menu|Section|Link|Tab|LabeledContent|ContentUnavailableView|GroupBox|DisclosureGroup)'
modificatori='\.(navigationTitle|navigationSubtitle|help|accessibilityLabel|accessibilityHint|confirmationDialog|alert)'
modello="(^|[^A-Za-z0-9_])($viste|$modificatori)[[:space:]]*\([[:space:]]*(verbatim:[[:space:]]*)?#*\""

# No here-documents and no temporary files: bash 3.2 writes a here-document to a temporary
# file, and when that fails the loop would read nothing and report a false "clean". Lists are
# kept in variables and read through process substitution. Any find or grep error stops the
# check with exit 2.
if ! elenco=$(find "${percorsi[@]}" -type f -name '*.swift' -not -path '*/.build/*' -not -path '*/Tests/*' -not -path '*/Anteprime/*'); then
    echo "controlla-stringhe: errore nella ricerca dei file Swift" >&2
    exit 2
fi
elenco=$(printf '%s\n' "$elenco" | sort)

attesi=$(printf '%s\n' "$elenco" | grep -c . || true)

trovati=0
errori=0
controllati=0
while IFS= read -r file; do
    [ -n "$file" ] || continue
    controllati=$((controllati + 1))
    esito=0
    righe=$(grep -nE "$modello" "$file") || esito=$?
    if [ "$esito" -gt 1 ]; then
        echo "controlla-stringhe: impossibile leggere $file" >&2
        errori=$((errori + 1))
        continue
    fi
    [ "$esito" -eq 0 ] || continue
    # Skip whole-line comments; a literal inside a trailing comment is still reported.
    while IFS= read -r riga; do
        case "$riga" in
            "") continue ;;
        esac
        if printf '%s\n' "$riga" | grep -qE '^[0-9]+:[[:space:]]*//'; then
            continue
        fi
        echo "${file#"$radice"/}:$riga"
        trovati=$((trovati + 1))
    done < <(printf '%s\n' "$righe")
done < <(printf '%s\n' "$elenco")

# A loop that read fewer files than found would otherwise look clean.
if [ "$controllati" -ne "$attesi" ]; then
    echo "controlla-stringhe: controllati $controllati file su $attesi: controllo non affidabile" >&2
    exit 2
fi
if [ "$errori" -gt 0 ]; then
    echo "controlla-stringhe: $errori file non leggibili: controllo non affidabile" >&2
    exit 2
fi
if [ "$trovati" -gt 0 ]; then
    echo "controlla-stringhe: $trovati stringhe letterali nelle viste: usare il catalogo (Testi)" >&2
    exit 1
fi
echo "nessuna stringa letterale"
exit 0
