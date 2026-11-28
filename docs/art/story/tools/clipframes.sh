#!/bin/zsh
# usage: clipframes.sh in.mp4 out.jpg  -> 4 frames side by side (start, 1/3, 2/3, end)
d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"); echo "duration $d"
ffmpeg -loglevel error -y -i "$1" -vf "fps=4/$d,scale=-2:420,tile=4x1" -frames:v 1 "$2"
