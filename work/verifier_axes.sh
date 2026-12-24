#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
timeout 220 "$G" --headless --path . --script "$ROOT/work/falaises/controle.gd" --log-file "$S/controle-axes-moteur.log" -- "$S/positions.json" > "$S/controle-axes.log" 2>&1 || { tail -12 "$S/controle-axes.log"; exit 1; }
grep -E 'Empiètements|obstacles reconnus|ERROR: |SCRIPT ERROR' "$S/controle-axes.log" | cut -c1-200
if grep -Eq 'ERROR: |SCRIPT ERROR|SHADER ERROR' "$S/controle-axes.log"; then exit 1; fi
