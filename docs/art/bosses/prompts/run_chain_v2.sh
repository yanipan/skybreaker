#!/bin/zsh
# v2 chain after the panel review, ChatGPT engine, one job at a time. Run from ~/Skybreaker.
# Player ship is reference 1 on every sprite. Chat screenshots (*_page.png) are moved out of the repo.
PAGES=${PAGES:-/tmp/boss_pages}; mkdir -p $PAGES
job(){ echo "== $1 $(date +%T)"; node $HOME/.claude/skills/translate/scripts/art.mjs --engine chatgpt --out-dir docs/art/bosses/concepts --name "$1" --prompt-file "docs/art/bosses/prompts/$2" --ref "$3"; echo "exit $? $(date +%T)"; for f in docs/art/bosses/concepts/*_page.png(N); do mv "$f" $PAGES/; done; }
job hornet_sprite_v2 hornet_sprite_v2.txt assets/sprites/playership.png,docs/art/story/stills/cutscene_01_act1_01_vex_practice_ship.png
job archon_sprite_v2 archon_sprite_v2.txt assets/sprites/playership.png,docs/art/story/ref/archon_sheet.png
AS=$(ls docs/art/bosses/concepts/archon_sprite_v2_*.png(N) | grep -v _page | head -1)
job archon_driver_v2 archon_driver_v2.txt docs/art/story/ref/archon_sheet.png${AS:+,$AS}
job tortoise_sprite_v2 tortoise_sprite_v2.txt assets/sprites/playership.png,docs/art/story/stills/cutscene_01_act1_03_pepper_follows.png,docs/art/bosses/concepts/tortoise_driver_v2_1.png
