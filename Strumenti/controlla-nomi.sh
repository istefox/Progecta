#!/usr/bin/env bash
# Checks that no entry of the local list .nomi-vietati.txt (real names of customers, suppliers,
# people, mail domains) appears in the repository: content and paths of tracked files, in the
# working tree and in the index (files waiting for a commit). Files never added to git and
# binary files are not checked.
#
# Usage: Strumenti/controlla-nomi.sh [list]
#   list  optional path of the list file; default: .nomi-vietati.txt at the repository root.
#
# List format: one entry per line, at least 3 characters; empty lines and lines starting with
# '#' are ignored. Matching is case-insensitive, whole word, fixed string.
#
# Exit codes: 0 nothing found, 1 at least one entry found (file and line are printed, never
# the entry: an entry inside a printed path is masked as ***), 2 the check could not run (list missing, empty or invalid, git error).
#
# Written for /bin/bash 3.2 (macOS): no mapfile, no associative arrays, no ${v^^}.

set -euo pipefail

# Case-insensitive matching of accented letters needs a UTF-8 locale, whatever the caller's
# locale is (with LC_ALL=C, git grep -i would not match "à" against "À").
export LC_ALL=en_US.UTF-8

cartella_script=$(cd "$(dirname "$0")" && pwd) || exit 2
radice=$(git -C "$cartella_script" rev-parse --show-toplevel 2>/dev/null) || {
    echo "controlla-nomi: repository git non trovata" >&2
    exit 2
}
cd "$radice" || exit 2

nome_elenco=.nomi-vietati.txt
elenco=${1:-$radice/$nome_elenco}

if [ ! -f "$elenco" ]; then
    echo "elenco $nome_elenco assente: controllo non eseguito" >&2
    echo "Copia .nomi-vietati.esempio.txt in $nome_elenco e scrivi i nomi veri, uno per riga." >&2
    exit 2
fi

temporanea=$(mktemp -d "${TMPDIR:-/tmp}/controlla-nomi.XXXXXX") || exit 2
trap 'rm -f "$temporanea"/voci "$temporanea"/esito "$temporanea"/posizioni; rmdir "$temporanea" 2>/dev/null || true' EXIT
voci=$temporanea/voci
: > "$voci"
: > "$temporanea/posizioni"

# Clean the list: strip CR and surrounding blanks, skip empty and comment lines.
# The entries are never printed, not even in error messages.
numero=0
voci_valide=0
while IFS= read -r riga || [ -n "$riga" ]; do
    numero=$((numero + 1))
    riga=$(printf '%s' "$riga" | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    case "$riga" in
        '' | '#'*) continue ;;
    esac
    if [ "${#riga}" -lt 3 ]; then
        echo "elenco $nome_elenco: la voce alla riga $numero ha meno di 3 caratteri" >&2
        exit 2
    fi
    printf '%s\n' "$riga" >> "$voci"
    voci_valide=$((voci_valide + 1))
done < "$elenco"

if [ "$voci_valide" -eq 0 ]; then
    echo "elenco $nome_elenco senza voci: controllo non eseguito" >&2
    exit 2
fi

# Masks every entry in the paths it prints, so the output never reveals an entry, not even when
# the entry is part of a file name. Paths travel NUL-delimited and unquoted, so names with
# accents or unusual characters are matched as they are. Perl is part of macOS.
#   modo "contenuto": stdin holds "path NUL line NUL" records; prints each position once.
#   modo "nomi":      stdin holds `git ls-files -z`; prints the paths that contain an entry.
# Exit 0 nothing printed, 1 something printed.
PERL_MASCHERA='
use strict;
use warnings;
my ($file_voci, $modo, $escluso) = @ARGV;
open(my $fh, "<:encoding(UTF-8)", $file_voci) or exit 2;
my @voci = grep { length } map { s/\R\z//r } <$fh>;
close($fh);
my $alternative = join("|", map { quotemeta } sort { length($b) <=> length($a) } @voci);
my $voce = qr/(?<![\p{L}\p{N}_])(?:$alternative)(?![\p{L}\p{N}_])/i;
sub maschera { my $p = shift; $p =~ s/$voce/***/g; return $p }
local $/ = "\0";
my $trovati = 0;
if ($modo eq "contenuto") {
    my %visti;
    my @posizioni;
    while (defined(my $percorso = <STDIN>)) {
        my $riga = <STDIN>;
        last unless defined $riga;
        chomp($percorso);
        chomp($riga);
        next if $visti{"$percorso\0$riga"}++;
        push @posizioni, [$percorso, $riga];
    }
    for my $p (sort { $a->[0] cmp $b->[0] or $a->[1] <=> $b->[1] } @posizioni) {
        print "trovato (contenuto): ", maschera($p->[0]), ":", $p->[1], "\n";
        $trovati = 1;
    }
} else {
    my %visti;
    while (defined(my $percorso = <STDIN>)) {
        chomp($percorso);
        next if $percorso eq $escluso || $visti{$percorso}++;
        next unless $percorso =~ $voce;
        print "trovato (nome del file): ", maschera($percorso), "\n";
        $trovati = 1;
    }
}
exit $trovati;
'

# Reads `git grep -z -n` output (path NUL line NUL content LF) on stdin and writes
# "path NUL line NUL" records, dropping the content, which holds the entry.
solo_file_e_riga() {
    local percorso numero_riga contenuto
    while IFS= read -r -d '' percorso && IFS= read -r -d '' numero_riga && IFS= read -r contenuto; do
        printf '%s\0%s\0' "$percorso" "$numero_riga"
    done
}

trovati=0

# 1. Content of tracked files, in the working tree and in the index (a staged version may
#    differ). Files never added to git are not checked.
for origine in "" "--cached"; do
    stato=0
    # shellcheck disable=SC2086
    git -c core.quotePath=false grep -z -n -I -i -w -F -f "$voci" $origine -- . ":(exclude)$nome_elenco" > "$temporanea/esito" || stato=$?
    if [ "$stato" -gt 1 ]; then
        echo "controlla-nomi: git grep non riuscito (codice $stato)" >&2
        exit 2
    fi
    if [ "$stato" -eq 0 ]; then
        solo_file_e_riga < "$temporanea/esito" >> "$temporanea/posizioni"
    fi
done
stato=0
/usr/bin/perl -CSDA -e "$PERL_MASCHERA" "$voci" contenuto "$nome_elenco" < "$temporanea/posizioni" || stato=$?
if [ "$stato" -gt 1 ]; then
    echo "controlla-nomi: stampa delle posizioni non riuscita (codice $stato)" >&2
    exit 2
fi
if [ "$stato" -eq 1 ]; then trovati=1; fi

# 2. Paths of tracked files (index), the list itself excluded.
git ls-files -z --cached > "$temporanea/esito" || {
    echo "controlla-nomi: git ls-files non riuscito" >&2
    exit 2
}
stato=0
/usr/bin/perl -CSDA -e "$PERL_MASCHERA" "$voci" nomi "$nome_elenco" < "$temporanea/esito" || stato=$?
if [ "$stato" -gt 1 ]; then
    echo "controlla-nomi: controllo dei nomi dei file non riuscito (codice $stato)" >&2
    exit 2
fi
if [ "$stato" -eq 1 ]; then trovati=1; fi

if [ "$trovati" -ne 0 ]; then
    echo "controlla-nomi: trovati nomi vietati, vedi sopra (le voci sono oscurate con ***)" >&2
    exit 1
fi

echo "nessun nome trovato"
exit 0
