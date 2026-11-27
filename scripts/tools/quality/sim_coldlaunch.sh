#!/bin/zsh
# Cold launch film: record the screen, launch, cut frames every 0.2 s, montage. usage: sim_coldlaunch.sh <dev> <udid> <seconds>
D=$1; U=$2; T=${3:-6}; OUT=~/Skybreaker/docs/quality/sim_r1; TMP=$OUT/raw/cold_$D; rm -rf $TMP; mkdir -p $TMP
xcrun simctl terminate $U com.origami.skybreaker 2>/dev/null
xcrun simctl io $U recordVideo --codec h264 --force $TMP/cold.mp4 & REC=$!
sleep 1.0; date +%s.%N > $TMP/t0; xcrun simctl launch $U com.origami.skybreaker > /dev/null
sleep $T; kill -INT $REC; wait $REC 2>/dev/null
ffmpeg -loglevel error -ss 0.8 -i $TMP/cold.mp4 -vf "fps=5,scale=240:-1" $TMP/f_%03d.jpg
magick montage -label '%f' -font /System/Library/Fonts/Supplemental/Arial.ttf -pointsize 12 -fill white -background '#222' $TMP/f_*.jpg -tile 10x -geometry +2+2 $OUT/${D}_A01_cold_launch_frames_0.2s.jpg
ls $TMP/f_*.jpg | wc -l
