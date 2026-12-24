#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
out="$S/m5"
if [[ $(df -k . | tail -1 | awk '{print $4}') -lt 22000000 ]]; then exit 2; fi
profil="$out/matin-$(date +%s)-$$"
mkdir -p "$profil"
export APPDATA="$profil" LOCALAPPDATA="$profil" TEMP="$profil" TMP="$profil"
code=0
timeout 185 "$G" --headless --audio-driver Dummy --fixed-fps 60 --path . --log-file "$out/matins.log" --script "$ROOT/work/interieurs/matins.gd" > "$out/matins.txt" 2>&1 || code=$?
if grep -Eq 'SCRIPT ERROR|ERROR: |ECHEC' "$out/matins.txt" || ! grep -q 'MATINS erreurs=0' "$out/matins.txt"; then code=1; fi
echo "matins $code" | tee -a "$out/statut.txt"
tail -22 "$out/matins.txt"
exit "$code"
