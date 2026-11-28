#!/bin/zsh
cd ~/Skybreaker/docs/art/story
sleep 5
tools/run_job.sh chatgpt cutscene_04_act4_02_vex_snore_v2 prompts/cutscene_04_act4_02_vex_snore_v2.txt /Users/yanivshimoy/Skybreaker/docs/art/story/ref/skybreaker_sheet.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/vex_sheet.png
tools/run_job.sh chatgpt cutscene_00_intro_03_vex_on_screen_v2 prompts/cutscene_00_intro_03_vex_on_screen_v2.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_full_still.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/orbi_sheet.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/vex_sheet.png
echo CHAIN_RETRY2_DONE
