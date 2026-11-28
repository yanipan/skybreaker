#!/bin/zsh
# Concept chain, ChatGPT engine, one job at a time. Run from ~/Skybreaker.
A="node $HOME/.claude/skills/translate/scripts/art.mjs --engine chatgpt --out-dir docs/art/bosses/concepts"
job(){ echo "== $1 $(date +%T)"; node $HOME/.claude/skills/translate/scripts/art.mjs --engine chatgpt --out-dir docs/art/bosses/concepts --name "$1" --prompt-file "docs/art/bosses/prompts/$2" --ref "$3"; echo "exit $? $(date +%T)"; }
job hornet_sprite_v1 hornet_sprite.txt assets/sprites/boss1.png,docs/art/story/stills/cutscene_01_act1_01_vex_practice_ship.png
job tortoise_sprite_v1 tortoise_sprite.txt assets/sprites/boss2.png,docs/art/story/stills/cutscene_01_act1_03_pepper_follows.png
job archon_sprite_v1 archon_sprite.txt assets/sprites/boss6.png,docs/art/story/ref/archon_sheet.png
job hornet_driver_v1 hornet_driver.txt docs/art/story/stills/cutscene_01_act1_01_vex_practice_ship.png
job tortoise_driver_v1 tortoise_driver.txt docs/art/story/stills/cutscene_06_ending_02_sky_opens.png
job archon_driver_v1 archon_driver.txt docs/art/story/ref/archon_sheet.png
