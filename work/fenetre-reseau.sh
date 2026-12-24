#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
S="$S/fenetre-reseau"
mkdir -p "$S"
client() {
  timeout 240 "$G" --path . --headless --max-fps 55 --log-file "$S/$1-godot.log" -- "--reseau=$1" --fenetres "--sortie=$S" > "$S/$1.txt" 2>&1
}
code=0
client hote &
hote=$!
client invite || code=$?
wait "$hote" || code=$?
for role in hote invite; do
  afficher "$S/$role.txt"
  grep -q "FENETRE RESEAU BILAN $role erreurs=0" "$S/$role.txt" || code=1
done
if grep -Eq 'ECHEC|SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/hote.txt" "$S/invite.txt"; then exit 1; fi
exit "$code"
