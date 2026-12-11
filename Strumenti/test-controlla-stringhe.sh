#!/usr/bin/env bash
# Regression test of Strumenti/controlla-stringhe.sh on the fixtures in
# Strumenti/fixture-controlla-stringhe/ (never compiled: not part of any target).
#
#   sporco/  7 literals (Text, Text(verbatim:), Label, Button, Toggle, raw #"…"#,
#            .navigationTitle), plus a commented literal and a non-SwiftUI call: exit 1, 7 lines.
#   pulito/  catalog accessors only: exit 0.
#   missing path: exit 2.
#   unreadable file (only when a writable temporary folder exists): exit 2.
#   TMPDIR not writable: the dirty fixture still gives exit 1 (no here-document, no temp file).
#   anteprime/  a literal under an Anteprime/ folder (development previews): not reported, exit 0.
#
# Usage: Strumenti/test-controlla-stringhe.sh   Exit 0 all cases pass, 1 a case failed.
# Written for /bin/bash 3.2 (macOS).

set -uo pipefail

cartella=$(cd "$(dirname "$0")" && pwd)
controllo="$cartella/controlla-stringhe.sh"
fixture="$cartella/fixture-controlla-stringhe"
falliti=0

verifica() {
    # $1 description, $2 expected exit, $3 actual exit, $4 expected line count ("" to skip), $5 output
    local righe
    righe=$(printf '%s\n' "$5" | grep -c ':[0-9][0-9]*:' || true)
    if [ "$2" != "$3" ] || { [ -n "$4" ] && [ "$4" != "$righe" ]; }; then
        echo "FALLITO: $1 (exit atteso $2, ottenuto $3; righe attese ${4:-n/d}, ottenute $righe)"
        falliti=$((falliti + 1))
    else
        echo "ok: $1"
    fi
}

esito=0; uscita=$(/bin/bash "$controllo" "$fixture/sporco" 2>&1) || esito=$?
verifica "fixture sporca" 1 "$esito" 7 "$uscita"

esito=0; uscita=$(/bin/bash "$controllo" "$fixture/pulito" 2>&1) || esito=$?
verifica "fixture pulita" 0 "$esito" 0 "$uscita"

esito=0; uscita=$(/bin/bash "$controllo" "$fixture/anteprime" 2>&1) || esito=$?
verifica "letterale sotto Anteprime/ escluso" 0 "$esito" 0 "$uscita"

esito=0; uscita=$(/bin/bash "$controllo" "$fixture/non-esiste" 2>&1) || esito=$?
verifica "percorso mancante" 2 "$esito" "" "$uscita"

esito=0; uscita=$(TMPDIR="$fixture/non-esiste" /bin/bash "$controllo" "$fixture/sporco" 2>&1) || esito=$?
verifica "TMPDIR non scrivibile, fixture sporca" 1 "$esito" 7 "$uscita"

if temporanea=$(mktemp -d 2>/dev/null); then
    cp "$fixture/sporco/Vista.swift" "$temporanea/Vista.swift"
    chmod 000 "$temporanea/Vista.swift"
    if [ -r "$temporanea/Vista.swift" ]; then
        echo "saltato: file non leggibile (l'utente legge comunque i file, per esempio root)"
    else
        esito=0; uscita=$(/bin/bash "$controllo" "$temporanea" 2>&1) || esito=$?
        verifica "file non leggibile" 2 "$esito" "" "$uscita"
    fi
    chmod 600 "$temporanea/Vista.swift"
    rm -f "$temporanea/Vista.swift"
    rmdir "$temporanea"
else
    echo "saltato: file non leggibile (nessuna cartella temporanea scrivibile)"
fi

if [ "$falliti" -gt 0 ]; then
    echo "$falliti casi falliti"
    exit 1
fi
echo "tutti i casi passano"
exit 0
