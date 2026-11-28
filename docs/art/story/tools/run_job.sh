#!/bin/zsh
# usage: run_job.sh chatgpt|grok name promptfile [refs]  -> raw/<name>_N.png, log raw/<name>.log
D=~/Skybreaker/docs/art/story; eng=$1; name=$2; pf=$3; refs=$4
locked() { ioreg -n Root -d1 -a | grep -A1 CGSSessionScreenIsLocked | tail -1 | grep -q true; }
if locked; then echo "LOCKED $name"; exit 3; fi
while pgrep -f "art.mjs --engine $eng" >/dev/null || pgrep -f "user-data-dir=$HOME/.claude/$eng-profile" >/dev/null; do sleep 2; done
t0=$(date +%s)
if [ $eng = chatgpt ]; then
  node ~/.claude/skills/translate/scripts/art.mjs --engine chatgpt --prompt-file $pf --ref $refs --out-dir $D/raw --name $name --timeout 540 > $D/raw/$name.log 2>&1
else
  node ~/.claude/skills/translate/scripts/art.mjs --engine grok --prompt-file $pf --aspect 2:3 --out-dir $D/raw --name $name > $D/raw/$name.log 2>&1
fi
rc=$?; echo "exit $rc $name $(( $(date +%s)-t0 ))s"; grep -E "saved|error|Error" $D/raw/$name.log | tail -3
