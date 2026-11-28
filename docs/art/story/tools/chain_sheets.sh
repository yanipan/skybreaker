#!/bin/zsh
cd ~/Skybreaker/docs/art/story
sleep 20
tools/run_job.sh chatgpt vex_sheet prompts/vex_sheet.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/enemy_grunt.png
tools/run_job.sh chatgpt skybreaker_sheet prompts/skybreaker_sheet.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/finalboss.png
tools/run_job.sh chatgpt archon_sheet prompts/archon_sheet.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/boss6.png
echo CHAIN_DONE
