#!/bin/zsh
# Fix round, Grok drafts (4 variants each). Run from ~/Skybreaker.
PAGES=${PAGES:-/tmp/boss_pages}; mkdir -p $PAGES
for n in hive_sprite_v2_grok reaper_sprite_v2_grok hornet_sprite_v4_grok prism_sprite_v2_grok herald_sprite_v2_grok sky_sprite_v2_grok; do
  echo "== $n $(date +%T)"
  node $HOME/.claude/skills/translate/scripts/art.mjs --engine grok --aspect 1:1 --prompt-file docs/art/bosses/prompts/$n.txt --out-dir docs/art/bosses/concepts --name $n
  echo "exit $? $(date +%T)"; for f in docs/art/bosses/concepts/*_page.png(N); do mv "$f" $PAGES/; done
done
