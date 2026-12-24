#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
for f in scripts/*.gd outils/*.gd; do
  timeout 60 "$G" --headless --path . --check-only --script "res://$f" --log-file "$S/verif-godot.log" 2>&1 || true
done > "$S/verif.log"
grep -A2 'SCRIPT ERROR' "$S/verif.log" | sort -u | head -60 || true
