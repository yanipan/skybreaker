#!/bin/zsh
A=~/.claude/skills/translate/scripts/art.mjs; R=~/Skybreaker/docs/art/round2
REFS=$R/kai/kai_ref.png,$R/zibbo/zibbo_happy_raw.png,$HOME/Skybreaker/assets/sprites/playership.png
node $A --engine chatgpt --prompt-file prompts/icons.txt --out-dir out --name icons --ref $REFS --timeout 600 > out/icons.log 2>&1; echo icons rc=$?
node $A --engine chatgpt --prompt-file prompts/logos.txt --out-dir out --name logos --ref $HOME/Skybreaker/assets/sprites/playership.png --timeout 600 > out/logos.log 2>&1; echo logos rc=$?
