#!/bin/zsh
cd ~/Skybreaker/docs/art/round2
f=/private/tmp/claude-501/-Users-yanivshimoy/6e472a31-00ef-4426-a3d4-ff0351e4b544/tasks/brti6bhp5.output
until [ $(grep -c "^exit" $f 2>/dev/null) -ge 3 ] || grep -q "exit [1-9]" $f; do sleep 10; done
W=work/run_cg.sh
$W kai_full prompts/kai_full.txt kai/kai_ref.png,../round1/A/pilot_full.png
$W kai_happy prompts/kai_happy.txt kai/kai_ref.png
$W kai_sad prompts/kai_sad.txt kai/kai_ref.png
$W kai_surprised prompts/kai_surprised.txt kai/kai_ref.png
