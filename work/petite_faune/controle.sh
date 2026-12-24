#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
opt=(--headless)
if [[ "${1:-}" = images ]]; then
  opt=(--resolution 1280x720 --position 3000,3000 --disable-vsync)
fi
log="$S/petite-${1:-faune}"
timeout 140 "$G" --path . "${opt[@]}" --fixed-fps 60 --script "$ROOT/work/petite_faune/controle.gd" --log-file "$log-godot.log" > "$log.log" 2>&1 || { afficher "$log.log"; exit 1; }
afficher "$log.log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$log.log"; then exit 1; fi
