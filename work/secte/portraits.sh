#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
timeout 70 "$G" --path . --position 3000,3000 --resolution 860x860 --disable-vsync --script "$ROOT/work/secte/portraits.gd" --log-file "$S/habits-godot.log" -- "$@" > "$S/habits.log" 2>&1 || { head -50 "$S/habits.log"; exit 1; }
head -50 "$S/habits.log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/habits.log"; then exit 1; fi
