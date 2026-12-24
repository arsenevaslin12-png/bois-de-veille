#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
mode=(--position 3000,3000 --resolution 1280x720)
if [[ "${1:-}" == leger ]]; then
  mode=(--headless --max-fps 75)
  S="$S/reseau-leger"
  mkdir -p "$S"
fi
client() {
  timeout 320 "$G" --path . "${mode[@]}" --log-file "$S/$1-godot.log" -- "--reseau=$1" "--sortie=$S" > "$S/$1.txt" 2>&1
}
code=0
client hote &
hote=$!
client invite || code=$?
wait "$hote" || code=$?
for role in hote invite; do echo "=== $role"; afficher "$S/$role.txt"; done
if grep -Eq 'RATÉ|SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/hote.txt" "$S/invite.txt"; then exit 1; fi
exit "$code"
