#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
if [[ "$1" == studio ]]; then cd "$S/studio"; fi
d="$S/affut-$2"
mkdir -p "$d"
"$G" --headless --path . --check-only --script res://outils/affut.gd --log-file "$d/syntaxe.log"
timeout 260 "$G" --path . --position 3000,3000 --resolution 1600x900 --fixed-fps 30 --disable-vsync --log-file "$d/godot.log" -- --essai=affut "--graine=$2" "--sortie=$d" > "$d/affut.log" 2>&1 || { tail -18 "$d/affut.log"; exit 1; }
afficher "$d/affut.log" 27
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$d/affut.log"; then exit 1; fi
test "$(grep -c '^AFFUT' "$d/affut.log")" = 8
