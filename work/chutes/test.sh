#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
test="${1:-controle}"
shift || true
timeout 120 "$G" --headless --fixed-fps 60 --path . --script "$ROOT/work/chutes/$test.gd" --log-file "$S/chutes-$test-godot.log" -- "$S" "$@" > "$S/chutes-$test.log" 2>&1 || { tail -30 "$S/chutes-$test.log"; exit 1; }
cat "$S/chutes-$test.log"
if grep -Eq "SCRIPT ERROR|ERROR: |SHADER ERROR" "$S/chutes-$test.log"; then exit 1; fi
