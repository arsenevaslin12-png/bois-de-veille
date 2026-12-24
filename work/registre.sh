#!/usr/bin/env bash
# garde.sh cliches|film [plans]
source "$(dirname "$0")/local.sh"
D="$ROOT/work/film/registre"; mkdir -p "$D"
opt=(--film=registre "--sortie=$D"); [ -n "${2:-}" ] && opt+=("--plans=$2"); [ -n "${EXTRA:-}" ] && opt+=($EXTRA)
if [ "$1" = cliches ]; then rendu=(--resolution 1600x900); opt+=(--cliches); else rendu=(--resolution 1600x900 --write-movie "$D/prise.avi"); fi
"$G" --headless --path . --check-only --script res://outils/registre_film.gd > "$D/syntaxe.log" 2>&1 || true; if grep -A1 "Parse Error" "$D/syntaxe.log"; then exit 1; fi
timeout ${LIMITE:-560} "$G" --path . --position 3000,3000 --fixed-fps ${IPS:-30} --disable-vsync "${rendu[@]}" --log-file "$D/godot.log" -- "${opt[@]}" > "$D/journal-$1.log" 2>&1 || echo "code $?"
grep -E "SCRIPT ERROR|SHADER ERROR|ERROR: |PLAN|FIN|LIEUX" -A2 "$D/journal-$1.log" | grep -vE "^--|BUG: Unref|unref" | head -60
