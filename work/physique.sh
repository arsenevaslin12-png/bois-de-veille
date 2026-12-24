#!/usr/bin/env bash
# Contrôle CPU des trajectoires sans rendu ; jamais une mesure de fluidité.
source "$(dirname "$0")/local.sh"
log="$S/cpu-$1.log"
code=0
timeout 240 "$G" --headless --path . --fixed-fps 60 --log-file "$S/physique-godot.log" -- "--essai=$1" "--sortie=$S" > "$log" 2>&1 || code=$?
afficher "$log" 22
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |coincé vers ' "$log"; then exit 1; fi
exit "$code"
