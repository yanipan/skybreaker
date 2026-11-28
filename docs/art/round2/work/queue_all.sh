#!/bin/zsh
cd ~/Skybreaker/docs/art/round2; W=work/run_cg.sh
$W icons_b prompts/icons_b.txt ../round1/A/icons.png,icons/sheet_a.png
$W kai_full prompts/kai_full.txt kai/kai_ref.png,../round1/A/pilot_full.png
$W zibbo_happy prompts/zibbo_happy.txt zibbo/zibbo_idle_raw.png
$W kai_happy prompts/kai_happy.txt kai/kai_ref.png
$W zibbo_sorry prompts/zibbo_sorry.txt zibbo/zibbo_idle_raw.png
$W kai_sad prompts/kai_sad.txt kai/kai_ref.png
$W kai_surprised prompts/kai_surprised.txt kai/kai_ref.png
echo ALLDONE
