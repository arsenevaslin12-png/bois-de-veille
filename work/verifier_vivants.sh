#!/usr/bin/env bash
# Contrôles fonctionnels en scènes séparées. La cadence est relevée à part.
source "$(dirname "$0")/local.sh"
out="$S/m4"
mkdir -p "$out"
erreurs=0
for essai in "$@"; do
  code=0
  args=(--headless --fixed-fps 60)
  if [[ "$essai" = vie ]]; then args=(--position 3000,3000 --resolution 1600x900 --fixed-fps 24 --disable-vsync); fi
  if [[ "$essai" = chasse ]]; then args=(--position 3000,3000 --resolution 1600x900 --disable-vsync); fi
  echo "Début $essai"
  timeout 720 "$G" --path . "${args[@]}" --log-file "$out/$essai.log" -- "--essai=$essai" "--sortie=$out" > "$out/$essai.txt" 2>&1 || code=$?
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ|coincé vers |blocages [1-9]' "$out/$essai.txt"; then code=1; fi
  echo "$essai $code" | tee -a "$out/statut.txt"
  tail -4 "$out/$essai.txt"
  if [[ "$code" != 0 ]]; then erreurs=1; fi
done
exit "$erreurs"
