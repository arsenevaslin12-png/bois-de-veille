#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
S="$S/reseau-histoire"; mkdir -p "$S"
client() { timeout 150 "$G" --path . --headless --max-fps 75 --log-file "$S/$1-godot.log" -- "--reseau=$1" --prises=histoire "--sortie=$S" > "$S/$1.txt" 2>&1; }
client hote & h=$!; client invite || true; wait "$h" || true
for r in hote invite; do echo "=== $r"; grep -E "^OK|^RATÉ|SCRIPT ERROR|Parse" -A2 "$S/$r.txt" | grep -v "^--\|GDScript::\|^WARN" | head -40; done
