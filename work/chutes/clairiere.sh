#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
log="$S/clairiere.log"
timeout 130 "$G" --headless --fixed-fps 30 --path . --script "$ROOT/work/chutes/clairiere.gd" --log-file "$S/clairiere-godot.log" -- "$S" > "$log" 2>&1 || { tail -20 "$log"; exit 1; }
grep -E 'SITE |SABOTS |Clairière' "$log"
if grep -Eq 'SCRIPT ERROR|ERROR: ' "$log"; then exit 1; fi
grep -q '3 cervidés, 90 poses mesurées, 0 écart(s).' "$log"
