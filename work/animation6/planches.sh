#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
cible="$S/profils6"
mkdir -p "$cible"
timeout 200 "$G" --path . --position 3000,3000 --resolution 1152x648 --disable-vsync --fixed-fps 30 --script "$ROOT/work/animation6/planches.gd" --log-file "$S/planches6-godot.log" -- "$cible" "$@" > "$S/planches6.log" 2>&1 || { head -50 "$S/planches6.log"; exit 1; }
head -45 "$S/planches6.log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/planches6.log"; then exit 1; fi
cd "$ROOT"
python -B work/animation6/assembler.py "$@"
