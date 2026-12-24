#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
cible="$ROOT/jeu"
if [[ "$1" == avant ]]; then cible="$S/temoin"; fi
cd "$cible"
mkdir -p "$S/$1"
"$G" --headless --path . --check-only --script res://outils/apparitions.gd --log-file "$S/$1/verification.log"
timeout 290 "$G" --path . --position 3000,3000 --resolution 1600x900 --disable-vsync --log-file "$S/$1/godot.log" -- --essai=apparitions "--sortie=$S/$1" > "$S/$1/mesure.log" 2>&1
grep -E 'MESURE |PHOTO |PROTOCOLE|ERROR:' "$S/$1/mesure.log"
! grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/$1/mesure.log" || exit 1
test "$(grep -c '^PHOTO ' "$S/$1/mesure.log")" = 5
