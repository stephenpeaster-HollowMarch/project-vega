#!/usr/bin/env bash
set -eu
d=$(tail -1 "$1/path")
out=$(mktemp -d "$PWD/build/cuts.XXXXXX")
echo "$out"
i=0
for clip in guard march charge chop shatter; do
  ffmpeg -nostdin -loglevel error -i "$d/stage/sword_$clip.ogv" -an -frames:v 36 \
    -vf 'scale=720:1080:force_original_aspect_ratio=decrease,pad=720:1080:(ow-iw)/2:(oh-ih)/2' \
    -c:v libx264 -threads 3 -preset veryfast -pix_fmt yuv420p -g 36 -bf 0 -sc_threshold 0 \
    -b:v 7M -minrate 7M -maxrate 7M -bufsize 1M -x264-params nal-hrd=cbr \
    -movflags +faststart "$out/$i.mp4"
  echo "file '$i.mp4'" >>"$out/list"
  i=$((i+1))
done
ffmpeg -nostdin -loglevel error -f concat -safe 0 -i "$out/list" -c copy -movflags +faststart "$out/all.mp4"
for file in "$out"/*.mp4; do
  ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames,duration:format=size -of csv=p=0 "$file"
done
