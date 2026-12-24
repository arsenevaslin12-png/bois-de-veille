#!/usr/bin/env bash
# Lancer ces contrôles sur le binaire Windows depuis son propre répertoire.
source "$(dirname "$0")/local.sh"
cd "$ROOT/outputs/Bois de Veille"
mkdir -p "$S/export"
timeout 270 "./Bois de Veille.exe" --position 3000,3000 --resolution 1600x900 --disable-vsync --log-file "$S/export/chasse.log" -- --essai=chasse "--sortie=$S/export" > "$S/export/console-chasse.txt" 2>&1
afficher "$S/export/chasse.log" 32
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ÉCHEC' "$S/export/chasse.log"; then exit 1; fi
for n in bete-cerf mort-cerf bete-sanglier bete-loup mort-loup bete-renard bete-lievre; do
  grep -q "^photo $n" "$S/export/chasse.log"
  test -s "$S/export/e-$n.png"
done
test "$(grep -c '^APPARITION ' "$S/export/chasse.log")" = 5
