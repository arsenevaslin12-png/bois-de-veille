#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
log="$S/commande-garde.log"
timeout 200 "$G" --headless --path . --fixed-fps 60 --log-file "$S/commande-garde-godot.log" --script "$ROOT/work/commande_garde.gd" > "$log" 2>&1 || { tail -22 "$log"; exit 1; }
tail -11 "$log"
grep -q 'GARDE erreurs=0' "$log"
! grep -Eq 'ECHEC|ERROR: |SCRIPT ERROR' "$log"
