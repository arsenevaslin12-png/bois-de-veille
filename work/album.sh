#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
cible="$ROOT/jeu"
if [[ "$1" == studio ]]; then cible="$S/studio"; fi
cd "$cible"
mkdir -p "$S/album"
"$G" --headless --path . --check-only --script res://outils/film.gd --log-file "$S/syntaxe-film.log"
timeout 450 "$G" --path . --position 3000,3000 --resolution 1600x900 --fixed-fps 30 --disable-vsync --log-file "$S/album-godot.log" -- --film --album "--sortie=$S/album" > "$S/album.log" 2>&1 || { tail -25 "$S/album.log"; exit 1; }
afficher "$S/album.log" 20
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/album.log"; then exit 1; fi
cd "$S/album"
for f in *.png; do echo "$f" >&2; ffmpeg -loglevel error -y -i "$f" -vf scale=432:-2 -f image2pipe -c:v mjpeg -; done | ffmpeg -v error -y -f image2pipe -c:v mjpeg -i - -vf tile=3x6 -frames:v 1 -q:v 3 "$S/album.jpg"
