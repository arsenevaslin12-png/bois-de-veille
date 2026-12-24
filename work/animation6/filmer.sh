#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
mode="${1:-album}"
cible="$S/cinema6/$mode"
mkdir -p "$cible"
res=1920x1080
opts=()
extra=()
if [[ "$mode" == film ]]; then res=1600x900; opts+=(--write-movie "$ROOT/work/film/animation6.avi"); fi
if [[ "$mode" == reperage ]]; then res=1024x576; fi
if [[ -n "${2:-}" ]]; then extra+=("--plans=$2"); fi
"$G" --headless --path . --check-only --script res://outils/atelier6.gd --log-file "$cible/syntaxe.log" > "$cible/analyse.log" 2>&1 || { cat "$cible/analyse.log"; exit 1; }
timeout 470 "$G" --path . --position 3000,3000 --resolution "$res" --fixed-fps 24 --disable-vsync "${opts[@]}" --log-file "$cible/godot.log" -- --essai=atelier6 "--mode=$mode" "--sortie=$cible" "${extra[@]}" > "$cible/prise.log" 2>&1 || { head -55 "$cible/prise.log"; exit 1; }
head -50 "$cible/prise.log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$cible/prise.log"; then exit 1; fi
