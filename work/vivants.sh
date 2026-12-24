#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
cible="$S/m4-$1"
mkdir -p "$cible"
mode=(--album)
rendu=(--resolution 1600x900)
if [[ "$1" == film ]]; then mode=(); rendu=(--resolution 1280x720 --write-movie "$ROOT/work/film/vivants.avi"); fi
if [[ "$1" == raccords ]]; then mode=(--raccords); rendu=(--resolution 1280x720 --write-movie "$ROOT/work/film/raccords.avi"); fi
"$G" --headless --path . --check-only --script res://outils/vivants_film.gd --log-file "$cible/syntaxe.log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$cible/syntaxe.log"; then head -12 "$cible/syntaxe.log"; exit 1; fi
shift
timeout 640 "$G" --path . --position 3000,3000 --fixed-fps 24 --disable-vsync "${rendu[@]}" --log-file "$cible/godot.log" -- --film=vivants "${mode[@]}" "--sortie=$cible" "$@" > "$cible/prise.log" 2>&1 || { tail -30 "$cible/prise.log"; exit 1; }
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$cible/prise.log"; then head -36 "$cible/prise.log"; exit 1; fi
tail -6 "$cible/prise.log"
if [[ -f "$cible/01.png" ]]; then ffmpeg -loglevel error -y -i "$cible/%02d.png" -vf "scale=425:-2,tile=3x5" -frames:v 1 -q:v 3 "$cible/grille.jpg"; fi
