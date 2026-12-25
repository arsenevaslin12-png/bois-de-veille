#!/usr/bin/env bash
# Une partie gagnée ferme le jeu. Isoler les scénarios pour conserver un état de départ jouable.
if [[ "$1" == *","* ]]; then
  IFS=',' read -r -a tests <<< "$1"
  code=0
  for test in "${tests[@]}"; do bash "$0" "$test" "${2:-520}" "${3:-100}" || code=1; done
  exit "$code"
fi
if [[ "$1" == voix ]]; then exec bash "$(dirname "$0")/voix.sh"; fi
source "$(dirname "$0")/local.sh"
log="$S/$1-b.log"
"$G" --headless --path . --check-only --script res://outils/essai.gd --log-file "$S/syntaxe.log" > "$S/verification-essai.log" 2>&1 || { cat "$S/verification-essai.log"; exit 1; }
code=0
mode=()
if [[ "$1" == vie ]]; then mode=(--fixed-fps 24); fi
timeout "${2:-520}" "$G" --path . --position 3000,3000 --resolution 1600x900 --disable-vsync "${mode[@]}" --log-file "$S/essai2-godot.log" -- "--essai=$1" "--sortie=$S" --partie=${PARTIE:-retour} > "$log" 2>&1 || code=$?
afficher "$log" "${3:-100}"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |coincé vers ' "$log"; then exit 1; fi
exit "$code"
