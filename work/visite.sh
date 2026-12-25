#!/usr/bin/env bash
# visite.sh nom scene largeur hauteur ips limite
source "$(dirname "$0")/local.sh"
D="$ROOT/work/film/visite"; mkdir -p "$D"
timeout ${6:-600} "$G" --path . --position 3000,3000 --fixed-fps ${5:-30} --disable-vsync --resolution ${3:-640}x${4:-360} --write-movie "$D/$1.avi" --log-file "$D/$1-godot.log" -- --essai=visite "--scene=$2" "--jusqua=${7:-9}" "--sortie=$D" > "$D/$1.log" 2>&1; echo "code $?"
grep -E "VISITE|SCRIPT ERROR|SHADER ERROR" -A1 "$D/$1.log" | grep -v "^--\|at:"
