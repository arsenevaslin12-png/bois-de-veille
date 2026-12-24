#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
cible="$S/veille-$1"
mkdir -p "$cible"
mode=(--album)
rendu=()
if [[ "$1" == hasard ]]; then mode+=(--hasard); fi
if [[ "$1" == film ]]; then mode=(); rendu=(--write-movie "$ROOT/work/film/veille.avi"); fi
"$G" --headless --path . --check-only --script res://outils/veille_film.gd --log-file "$cible/syntaxe.log"
timeout 700 "$G" --path . --position 3000,3000 --resolution 1600x900 --fixed-fps 30 --disable-vsync "${rendu[@]}" --log-file "$cible/godot.log" -- --film=veille "${mode[@]}" "--sortie=$cible" > "$cible/prise.log" 2>&1 || { tail -30 "$cible/prise.log"; exit 1; }
afficher "$cible/prise.log" 16
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$cible/prise.log"; then exit 1; fi
if [[ "$1" != film ]]; then
 ffmpeg -loglevel error -y -i "$cible/%02d.png" -vf "scale=450:-2,tile=4x6" -frames:v 1 -q:v 3 "$cible/grille.jpg"
fi
