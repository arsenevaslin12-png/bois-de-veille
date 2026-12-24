#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
cd "$ROOT/work/film"
start=$(sed -n 's,.*rendu avant plan = \([0-9][0-9]*\) / utile = 0.*,\1,p' "$S/veille-film/prise.log" | head -1)
[[ "$start" =~ ^[0-9]+$ ]]
grep -q "FIN images utiles = 1800" "$S/veille-film/prise.log"
sec=$(awk -v n="$start" 'BEGIN {printf "%.6f",n/30.0}')
python -B "$ROOT/work/son_veille.py"
options=(-nostdin -loglevel error -y -ss "$sec" -i veille.avi -i veille.wav -map 0:v:0 -t 60 -c:v libx264 -preset medium -threads 6 -pix_fmt yuv420p -b:v 3370k -g 75 -passlogfile "$ROOT/work/film/garde")
ffmpeg "${options[@]}" -pass 1 -an -f null -
ffmpeg "${options[@]}" -pass 2 -map 1:a:0 -c:a aac -ac 2 -b:a 136k -movflags +faststart veille.mp4
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames,duration:format=duration,size -of compact veille.mp4
test "$(wc -c < veille.mp4)" -lt 28000000
test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 veille.mp4)" -eq 1800
ffmpeg -v error -xerror -threads 4 -i veille.mp4 -map 0:v:0 -map 0:a:0 -f null -
ffmpeg -v error -y -i veille.mp4 -vf "fps=1/2.5,scale=360:-2,tile=4x6" -frames:v 1 -q:v 3 validation-veille.jpg
ffmpeg -hide_banner -i veille.mp4 -vn -af volumedetect -f null - 2>&1 | grep -E 'max_volume|mean_volume'
