cd "$(dirname "$0")"
( for q in "v0 0 0" "v3 3 3"; do set -- $q; bash visite.sh $1 $2 1600 900 60 1500 $3; done ) &
( for q in "v2 2 2" "v4 4 4" "v5 5 9"; do set -- $q; bash visite.sh $1 $2 1600 900 60 1500 $3; done ) &
wait
cd film/visite
for n in 0 2 3 4 5; do ss=$([ $n = 0 ] && echo 0.6 || echo 1.0); ffmpeg -v error -y -ss $ss -i v$n.avi -c:v h264_nvenc -preset p5 -cq 21 -maxrate 14M -bufsize 28M -pix_fmt yuv420p -c:a pcm_s16le -ar 48000 -ac 2 m$n.mov; done
O="../../../outputs/Bois de Veille - l'histoire complete"
ffmpeg -v error -y -f concat -safe 0 -i l.txt -c:v h264_nvenc -preset p7 -rc vbr -cq 25 -maxrate 8M -bufsize 16M -pix_fmt yuv420p -af "acompressor=threshold=-34dB:ratio=1.8:attack=8:release=260:makeup=4dB,loudnorm=I=-18:TP=-1.5:LRA=16" -c:a aac -b:a 192k -ar 48000 -movflags +faststart "$O.mp4"
ffmpeg -v error -y -i "$O.mp4" -vf scale=1280:-2 -r 30 -c:v libx264 -preset medium -crf 28 -maxrate 850k -bufsize 1700k -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart "$O (telephone).mp4"
echo TOURNE
