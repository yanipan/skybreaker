#!/bin/zsh
cd ~/Skybreaker/docs/art/story
sleep 15
tools/run_job.sh chatgpt cutscene_00_intro_01_sky_cracks prompts/cutscene_00_intro_01_sky_cracks.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_full_still.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/orbi_sheet.png
tools/run_job.sh chatgpt cutscene_00_intro_03_vex_on_screen prompts/cutscene_00_intro_03_vex_on_screen.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_full_still.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/orbi_sheet.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/vex_sheet.png
tools/run_job.sh chatgpt cutscene_00_intro_04_kai_launch prompts/cutscene_00_intro_04_kai_launch.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_full_still.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/orbi_sheet.png
tools/run_job.sh chatgpt cutscene_02_act2_02_zibbo_toaster prompts/cutscene_02_act2_02_zibbo_toaster.txt /Users/yanivshimoy/Skybreaker/docs/art/round2/zibbo/zibbo_idle_raw.png,/Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_full_still.png,/Users/yanivshimoy/Skybreaker/docs/art/story/ref/orbi_sheet.png
tools/run_job.sh chatgpt cutscene_04_act4_01_giant_found prompts/cutscene_04_act4_01_giant_found.txt /Users/yanivshimoy/Skybreaker/docs/art/story/ref/skybreaker_sheet.png,/Users/yanivshimoy/Skybreaker/docs/art/round2/kai/kai_ref.png,/Users/yanivshimoy/Skybreaker/assets/sprites/pilot/kai_full_still.png
echo CHAIN2_DONE
