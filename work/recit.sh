#!/usr/bin/env bash
# recit.sh cliches|film [filtre 0/1] [plans]
source "$(dirname "$0")/local.sh"
D="$ROOT/work/film/recit"; mkdir -p "$D"; [ "$1" = cliches ] && rm -f "$D"/*.jpg
opt=(--film=recit "--sortie=$D" "--filtre=${2:-0}"); [ -n "${3:-}" ] && opt+=("--plans=$3")
if [ "$1" = cliches ]; then rendu=(--resolution 1600x900); opt+=(--cliches); else rendu=(--resolution 1600x900 --write-movie "$D/prise-${2:-0}.avi"); fi
"$G" --headless --path . --check-only --script res://outils/recit_film.gd > "$D/syntaxe.log" 2>&1 || true; if grep -A1 "Parse Error" "$D/syntaxe.log"; then exit 1; fi
timeout ${LIMITE:-400} "$G" --path . --position 3000,3000 --fixed-fps 30 --disable-vsync "${rendu[@]}" --log-file "$D/godot.log" -- "${opt[@]}" > "$D/journal-$1-${2:-0}.log" 2>&1 || { tail -20 "$D/journal-$1-${2:-0}.log"; exit 1; }
grep -E "SCRIPT ERROR|SHADER ERROR|ERROR: |PLAN|FIN" -A2 "$D/journal-$1-${2:-0}.log" | grep -v "^--" | head -50
