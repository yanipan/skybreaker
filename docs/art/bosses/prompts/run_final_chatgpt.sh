#!/bin/zsh
# Final round, ChatGPT queue: sprite fixes, Tortoise parts, five new driver sheets, Archon driver redo.
PAGES=${PAGES:-/tmp/boss_pages}; mkdir -p $PAGES
job(){ echo "== $1 $(date +%T)"; node $HOME/.claude/skills/translate/scripts/art.mjs --engine chatgpt --out-dir docs/art/bosses/concepts --name "$1" --prompt-file "docs/art/bosses/prompts/$2" --ref "$3"; echo "exit $? $(date +%T)"; for f in docs/art/bosses/concepts/*_page.png(N); do mv "$f" $PAGES/; done; }
job archon_sprite_v3 archon_sprite_v3.txt docs/art/bosses/concepts/archon_sprite_v2_1.png
job tortoise_sprite_v3 tortoise_sprite_v3.txt docs/art/bosses/concepts/tortoise_sprite_v2_1.png
job tortoise_parts_v1 tortoise_parts.txt docs/art/bosses/concepts/tortoise_sprite_v2_1.png
job mimi_driver_v1 mimi_driver.txt docs/art/story/stills/cutscene_03_act3_01_vex_honey.png,docs/art/bosses/concepts/hornet_driver_v1_1.png
job lumi_driver_v1 lumi_driver.txt docs/art/story/stills/cutscene_03_act3_03_crystal_sky.png,docs/art/bosses/concepts/hornet_driver_v1_1.png
job dusty_driver_v1 dusty_driver.txt docs/art/story/stills/cutscene_04_act4_01_giant_found.png,docs/art/bosses/concepts/hornet_driver_v1_1.png
job tuba_driver_v1 tuba_driver.txt docs/art/story/stills/cutscene_05_act5_04_locks_fight.png,docs/art/bosses/concepts/hornet_driver_v1_1.png
job sky_driver_v1 sky_driver.txt docs/art/story/ref/skybreaker_sheet.png,docs/art/bosses/concepts/hornet_driver_v1_1.png
job archon_driver_v3 archon_driver_v3.txt docs/art/bosses/concepts/archon_driver_v2_1.png
