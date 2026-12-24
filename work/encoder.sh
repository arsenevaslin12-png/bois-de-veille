#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
cd "$ROOT/work/film"
out="$ROOT/outputs/Bois de Veille.mp4"
start=$(sed -n 's,.*rendu avant plan = \([0-9][0-9]*\) / utile = 0.*,\1,p' "$S/film.log" | head -1)
if [ -n "${1:-}" ]; then start="$1"; fi
[[ "$start" =~ ^[0-9]+$ ]]
sec=$(awk -v n="$start" 'BEGIN {printf "%.6f",n/30.0}')
python -B "$ROOT/work/vie/son.py" "$sec"
options=(-v error -y -ss "$sec" -i prise.avi -i foret.wav -map 0:v:0 -t 43 -pix_fmt yuv420p -c:v libx264 -threads 5 -preset medium -b:v 4690k -g 90 -passlogfile "$ROOT/work/film/codage")
ffmpeg "${options[@]}" -pass 1 -an -f null -
ffmpeg "${options[@]}" -pass 2 -map 1:a:0 -c:a aac -ac 2 -b:a 136k -movflags +faststart "$out"
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames,duration:format=duration,size -of compact "$out"
test "$(wc -c < "$out")" -lt 28000000
ffmpeg -v error -y -i "$out" -vf "fps=1/2,scale=360:-2,tile=4x6" -frames:v 1 -q:v 3 validation.jpg
ffmpeg -hide_banner -i "$out" -vn -af volumedetect -f null - 2>&1 | grep -E 'max_volume|mean_volume'
