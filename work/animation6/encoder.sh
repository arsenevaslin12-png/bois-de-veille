#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
cd "$ROOT/work/film"
journal="$S/cinema6/film/prise.log"
start=$(sed -n 's/^IN prise \([0-9][0-9]*\).*/\1/p' "$journal" | head -1)
[[ "$start" =~ ^[0-9]+$ ]]
grep -q 'FIN prise 1440 images' "$journal"
sec=$(awk -v n="$start" 'BEGIN {printf "%.6f",n/24.0}')
film="$ROOT/outputs/Animations.mp4"
options=(-nostdin -loglevel error -y -ss "$sec" -i animation6.avi -map 0:v:0 -t 60 -c:v libx264 -preset medium -threads 5 -pix_fmt yuv420p -b:v 3370k -g 60 -passlogfile "$ROOT/work/film/anim6")
ffmpeg "${options[@]}" -pass 1 -an -f null -
ffmpeg "${options[@]}" -pass 2 -map 0:a:0 -c:a aac -ac 2 -b:a 136k -movflags +faststart "$film"
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames,duration:format=duration,size -of compact "$film" | tee "$S/cinema6/verification.txt"
test "$(wc -c < "$film")" -lt 28000000
test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 "$film")" -eq 1440
ffmpeg -v error -xerror -threads 4 -i "$film" -map 0:v:0 -map 0:a:0 -f null -
ffmpeg -v error -y -i "$film" -vf "select='not(mod(n,48))',scale=352:-2,tile=5x6" -frames:v 1 -q:v 3 "$S/cinema6/controle-film.jpg"
ffmpeg -hide_banner -i "$film" -vn -af volumedetect -f null - 2>&1 | grep -E 'max_volume|mean_volume' | tee -a "$S/cinema6/verification.txt"
