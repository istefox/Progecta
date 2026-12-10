# Strumenti

Developer scripts.

- `controlla-nomi.sh`: checks that no entry of the local list `.nomi-vietati.txt` (repository
  root, excluded from git) appears in the content or the paths of tracked files, in the working
  tree and in the index. Exit 0 "nessun nome trovato", 1 entry found (file and line printed,
  never the entry), 2 list missing, empty or invalid. Optional argument: another list path.
