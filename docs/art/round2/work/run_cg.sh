#!/bin/zsh
# usage: run_cg.sh name promptfile refs — grabs the ChatGPT engine when free (no art.mjs and no profile browser), one retry
cd ~/Skybreaker/docs/art/round2
name=$1; pf=$2; refs=$3
for try in 1 2; do
  while pgrep -f "art.mjs --engine chatgpt" >/dev/null || pgrep -f "user-data-dir=$HOME/.claude/chatgpt-profile" >/dev/null; do sleep 1; done
  node ~/.claude/skills/translate/scripts/art.mjs --engine chatgpt --prompt-file $pf --ref $refs --out-dir work/cg --name $name --timeout 480 > work/cg_$name.log 2>&1
  rc=$?
  [ $rc -eq 0 ] && break
  grep -q "saved" work/cg_$name.log && break
  sleep 8
done
echo "exit $rc $name"; tail -2 work/cg_$name.log
