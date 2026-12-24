#!/usr/bin/env bash
# gros.sh quoi : gros plans de contrôle
source "$(dirname "$0")/local.sh"
"$G" --headless --path . --import > "$S/import.log" 2>&1 || true
rm -f "$S"/e-gp-*.png
e_="$(bash "$ROOT/work/syntaxe.sh")"; if [[ "$e_" == *"Parse Error"* ]]; then echo "$e_"; exit 1; fi
timeout ${LIM:-420} "$G" --path . --position 3000,3000 --resolution 1600x900 --disable-vsync --log-file "$S/gros-godot.log" -- --essai=gros_plans "--quoi=$1" "--sortie=$S" > "$S/gros.log" 2>&1 || echo "code $?"
grep -E "SCRIPT ERROR|Parse|ERROR: " -A3 "$S/gros.log" | grep -vE "RID|leaked" | head -20
ls "$S" | grep -c e-gp- || true
