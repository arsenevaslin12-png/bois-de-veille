#!/usr/bin/env bash
# Deux copies du projet, pilote de sortie virtuel, port du jeu en boucle locale.
source "$(dirname "$0")/local.sh"
testeur() {
  timeout 190 "$G" --headless --audio-driver Dummy --max-fps 90 --path . \
    --log-file "$S/voix-$1-godot.log" --script res://outils/voix.gd \
    -- "--controle-voix=$1" > "$S/voix-$1.log" 2>&1
}
code=0
testeur hote &
hote=$!
testeur invite || code=$?
wait "$hote" || code=$?
for role in hote invite; do
  echo "=== $role"
  afficher "$S/voix-$role.log"
  grep -q "BILAN $role erreurs=0" "$S/voix-$role.log" || code=1
done
if grep -Eq 'RATÉ|SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/voix-hote.log" "$S/voix-invite.log"; then exit 1; fi
exit "$code"
