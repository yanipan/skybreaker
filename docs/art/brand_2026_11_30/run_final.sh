#!/bin/zsh
A=~/.claude/skills/translate/scripts/art.mjs; D=~/Skybreaker/docs/art/brand_2026_11_30; cd $D
node $A --engine chatgpt --prompt-file prompts/icon_final.txt --out-dir final --name icon --ref $D/icons/icon_5.png,$HOME/Skybreaker/assets/sprites/playership.png --timeout 700 > final/icon.log 2>&1; echo icon rc=$?
node $A --engine chatgpt --prompt-file prompts/logo_final.txt --out-dir final --name logo --ref $D/logos/logo_1.png --timeout 700 > final/logo.log 2>&1; echo logo rc=$?
