#!/usr/bin/env bash
# prises.sh empoigne,neige… : photos de chaque prise
source "$(dirname "$0")/local.sh"
"$G" --headless --path . --import > "$S/import.log" 2>&1 || true
rm -f "$S"/e-pr-*.png
timeout ${LIM:-420} "$G" --path . --position 3000,3000 --resolution 1280x720 --fixed-fps 60 --disable-vsync --log-file "$S/prises-godot.log" -- --essai=prises "--quoi=$1" "--sortie=$S" > "$S/prises.log" 2>&1 || echo "code $?"
grep -E "PRISES" "$S/prises.log" | cut -c1-200; grep -E "SCRIPT ERROR|Parse Error" -A3 "$S/prises.log" | head -${N:-24}
