#!/usr/bin/env bash
# Quality baseline walkthrough runner (fresh install each time). Usage:
#   scripts/tools/quality/qwalk_run.sh <mode: walk|launch|menus> <log> [max_secs] [extra godot args...]
set -u
cd "$(dirname "$0")/../../.."
MODE=$1; LOG=$2; MAX=${3:-2400}; shift 3 || true
QHOME="${QHOME:-/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_B}"
GODOT="${GODOT_PATH:-/Applications/Godot.app/Contents/MacOS/Godot}"
rm -rf "$QHOME"; mkdir -p "$QHOME"
HOME="$QHOME" "$GODOT" --path . "$@" res://scenes/tools/quality/QWalk.tscn -- "--qwalk=$MODE" >"$LOG" 2>&1 &
pid=$!
( sleep "$MAX"; kill -9 $pid 2>/dev/null ) & w=$!
wait $pid; rc=$?; kill $w 2>/dev/null
echo "exit $rc"
