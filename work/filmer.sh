#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
F="$ROOT/work/film"
cd "$F"
timeout 1200 "$G" --path "$ROOT/jeu" --position 3000,3000 --resolution 1600x900 --disable-vsync --fixed-fps 30 --write-movie "$F/prise.avi" --log-file "$S/film-godot.log" -- --film --film-fps=30 > "$S/film.log" 2>&1
afficher "$S/film.log" 25
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/film.log"; then exit 1; fi
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames,duration -of compact prise.avi
