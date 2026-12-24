#!/usr/bin/env bash
# Sans argument : huit vues tirées au sort, avec graine fixe et rejet uniquement si le point est impraticable.
source "$(dirname "$0")/local.sh"
V="$ROOT/work/vues"
if [ -n "${2:-}" ]; then importer; fi
vues="${1:-hasard}"
code=0
timeout 420 "$G" --path . --position 3000,3000 --resolution 1280x720 --disable-vsync --log-file "$S/vues-godot.log" -- "--vues=$vues" "--sortie=$V" > "$S/vues.log" 2>&1 || code=$?
afficher "$S/vues.log"
if grep -Eq 'SCRIPT ERROR|ERROR: |SHADER ERROR' "$S/vues.log"; then exit 1; fi
exit "$code"
