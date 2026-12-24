#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
out="$ROOT/outputs/Bois de Veille"
mkdir -p "$out" "$S/export"
timeout 700 "$G" --headless --path . --log-file "$S/export-godot.log" --export-release "Windows" "$out/Bois de Veille.exe" > "$S/export.log" 2>&1 || { tail -12 "$S/export.log"; exit 1; }
if grep -E 'ERROR: |SCRIPT ERROR|SHADER ERROR' "$S/export.log" | head -12; then exit 1; fi
ls -lh "$out/"*.exe "$out/"*.pck
if [ "${1:-}" = "sans-rendu" ]; then exit 0; fi
# Lancement du binaire distribué dans son propre répertoire, sans le projet ouvert.
cd "$out"
timeout 280 "$out/Bois de Veille.exe" --position 3000,3000 --resolution 1280x720 --log-file "$S/export/jeu.log" -- --essai=marche "--sortie=$S/export" > "$S/export/console.log" 2>&1
afficher "$S/export/jeu.log" 18
test -s "$S/export/e-marche.png"
test -s "$S/export/e-traces.png"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/export/jeu.log"; then exit 1; fi
