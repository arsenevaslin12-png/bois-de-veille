#!/usr/bin/env bash
# Contrôles sur la version distribuée et sur le rendu de référence, un seul rendu à la fois.
source "$(dirname "$0")/local.sh"
out="$ROOT/outputs/Bois de Veille"
cd "$out"
mkdir -p "$S/export"
timeout 270 "./Bois de Veille.exe" --position 3000,3000 --resolution 1600x900 --disable-vsync --log-file "$S/export/jeu.log" -- --essai=marche,gibier "--sortie=$S/export" > "$S/export/console.log" 2>&1 || { tail -22 "$S/export/jeu.log"; exit 1; }
afficher "$S/export/jeu.log" 30
grep -q 'dégâts du fusil' "$S/export/jeu.log"
grep -q 'dépeçage, cuisson et repas' "$S/export/jeu.log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ÉCHEC' "$S/export/jeu.log"; then exit 1; fi
cd "$ROOT"
bash work/chasse_export.sh
