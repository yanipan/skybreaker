#!/bin/zsh
# Grok image-to-video for the 7 clip beats, then Theora conversion (trim 10 s renders to 8 s for i4/e3)
cd ~/Skybreaker/docs/art/story
locked() { ioreg -n Root -d1 -a | grep -A1 CGSSessionScreenIsLocked | tail -1 | grep -q true; }
for spec in cutscene_00_intro_04_kai_launch:10 cutscene_06_ending_03_next_race:10 cutscene_01_act1_03_pepper_follows:6 cutscene_02_act2_03_blue_wins:6 cutscene_03_act3_02_pepper_tow:6 cutscene_04_act4_01_giant_found:6 cutscene_05_act5_04_locks_fight:6; do
  n=${spec%%:*}; d=${spec##*:}
  [ -f clips/$n.ogv ] && continue
  if locked; then echo "STOP_LOCKED $n"; exit 3; fi
  while pgrep -f "art.mjs --engine grok" >/dev/null || pgrep -f "user-data-dir=$HOME/.claude/grok-profile" >/dev/null; do sleep 3; done
  t0=$(date +%s)
  node ~/.claude/skills/translate/scripts/art.mjs --engine grok --video --image stills/$n.png --duration $d --prompt-file prompts/clips/$n.txt --out-dir raw/clips --name $n > raw/clips/$n.log 2>&1
  echo "exit $? $n $(( $(date +%s)-t0 ))s"; grep -E "saved|rror" raw/clips/$n.log | tail -2
  mp4=$(ls -t raw/clips/${n}*.mp4 2>/dev/null | head -1)
  [ -z "$mp4" ] && { echo "NO_MP4 $n"; continue; }
  if [ $d = 10 ]; then ffmpeg -loglevel error -y -i $mp4 -t 8 -an raw/clips/${n}_8s.mp4 && mp4=raw/clips/${n}_8s.mp4; fi
  ~/Skybreaker/scripts/tools/clip_to_ogv.sh $mp4 clips/$n.ogv 5 && echo "OGV $n"
done
echo CLIPS_DONE
