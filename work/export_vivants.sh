#!/usr/bin/env bash
# Vérifier le lancement en 3D puis les interactions de la version redistribuée.
set -euo pipefail
bash "$(dirname "$0")/export.sh"
source "$(dirname "$0")/local.sh"
cd "$ROOT/outputs/Bois de Veille"
for nom in m4 secte; do
  essai=peche,insectes,ia_secte
  if [[ "$nom" == secte ]]; then essai=secte; fi
  journal="$S/export/$nom-godot.log"
  timeout 305 "./Bois de Veille.exe" --headless --fixed-fps 60 --log-file "$journal" -- "--essai=$essai" "--sortie=$S/export" > "$S/export/$nom-console.log" 2>&1
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ' "$journal"; then tail -20 "$journal"; exit 1; fi
  grep -E '^PECHE OK|^INSECTES OK|^IA_SECTE fin|^SECTE BILAN|truite remontée|ballot du porteur' "$journal"
done
grep -q 'SECTE BILAN 21/21' "$S/export/secte-godot.log"
