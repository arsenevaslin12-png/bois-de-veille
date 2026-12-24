#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
log="$S/cpu-nuit-detail.log"
timeout 290 "$G" --headless --verbose --path . --fixed-fps 60 --log-file "$S/verbose-nuit.log" -- --essai=nuit "--sortie=$S" > "$log" 2>&1
grep -E 'ERROR: |Resource still in use|Leaked instance: |fin de la nuit' "$log" | cut -c1-165 | head -53 || true
if grep -Eq 'Leaked instance: |Resource still in use|ERROR: |SCRIPT ERROR' "$log"; then exit 1; fi
