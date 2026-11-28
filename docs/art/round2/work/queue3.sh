#!/bin/zsh
cd ~/Skybreaker/docs/art/round2
f=/private/tmp/claude-501/-Users-yanivshimoy/6e472a31-00ef-4426-a3d4-ff0351e4b544/tasks/bde198b9d.output
until [ $(grep -c "^exit" $f 2>/dev/null) -ge 4 ]; do sleep 10; done
W=work/run_cg.sh
$W zibbo_happy prompts/zibbo_happy.txt zibbo/zibbo_idle_raw.png
$W zibbo_sorry prompts/zibbo_sorry.txt zibbo/zibbo_idle_raw.png
