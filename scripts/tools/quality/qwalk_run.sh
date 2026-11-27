#!/usr/bin/env bash
# Quality walkthrough runner (fresh install each time). Usage:
#   scripts/tools/quality/qwalk_run.sh <mode: walk|launch|menus> <log> [max_secs] [extra godot args...]
# Output dir: QWALK_OUT (default docs/quality/after_r1/walkthrough), passed as --qout.
# Private home: QHOME must be a qa_home_A folder (the driver refuses anything else); only the game's
# app_userdata under it is wiped before the run.
set -u
cd "$(dirname "$0")/../../.."
MODE=$1; LOG=$2; MAX=${3:-2400}; shift 3 || true
QHOME="${QHOME:-/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_A}"
case "$QHOME" in *qa_home_A*) ;; *) echo "QHOME must be a qa_home_A folder"; exit 1;; esac
OUT="${QWALK_OUT:-$(pwd)/docs/quality/after_r1/walkthrough}"
GODOT="${GODOT_PATH:-/Applications/Godot.app/Contents/MacOS/Godot}"
mkdir -p "$QHOME" "$OUT"
rm -rf "$QHOME/Library/Application Support/Godot/app_userdata/Skybreaker"
if [ "$MODE" = "walk" ]; then rm -rf "$OUT/frames"; fi
HOME="$QHOME" "$GODOT" --path . "$@" res://scenes/tools/quality/QWalk.tscn -- "--qwalk=$MODE" "--qout=$OUT" >"$LOG" 2>&1 &
pid=$!
( sleep "$MAX"; kill -9 $pid 2>/dev/null ) & w=$!
wait $pid; rc=$?; kill $w 2>/dev/null
echo "exit $rc"
