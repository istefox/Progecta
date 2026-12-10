# Progecta

App per gestire i progetti dal preventivo fino alla produzione.

Before every commit run `Strumenti/controlla-nomi.sh`: it fails if an entry of the local list `.nomi-vietati.txt` (excluded from git, start from `.nomi-vietati.esempio.txt`) appears in the tracked files, and it also fails while the list is missing. Secrets go in `Config/Segreti.xcconfig` (excluded from git), copied from `Config/Segreti.esempio.xcconfig`.
