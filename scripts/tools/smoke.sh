#!/usr/bin/env bash
# Skybreaker smoke check. Two stages:
#  1. every scenes/tools/*Test.tscn headless in the editor binary (debug)
#  2. RELEASE stage: export a .pck and run the crash-prone tests on the
#     release export template, where null-tree style bugs SIGSEGV instead of
#     printing an error (the 1.0 build-5 crash only showed up there).
# Usage: scripts/tools/smoke.sh [--release-only|--debug-only] [TestName ...]
# Exit 0 = all green. Logs in builds/smoke/logs/.
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT_PATH:-/Applications/Godot.app/Contents/MacOS/Godot}"
REL="builds/smoke/tpl/macos_template.app/Contents/MacOS/godot_macos_release.universal"
PCK="builds/smoke/skybreaker_smoke.pck"
LOGS="builds/smoke/logs"; mkdir -p "$LOGS"
TIMEOUT="${SMOKE_TIMEOUT:-240}"
# tests that need a window (not headless) are skipped here
SKIP_HEADLESS="CutsceneTapTest QRScanTest"
# crash-prone flows re-run on the release template
RELEASE_TESTS="DeathReloadTest SectorSoakTest ResumeTest PauseMenuTest ShopExitTest StoryAfterWarpTest FinaleTest"

stage=both
[ "${1:-}" = "--release-only" ] && { stage=release; shift; }
[ "${1:-}" = "--debug-only" ] && { stage=debug; shift; }
only="$*"

fails=(); passes=0
run() { # $1=label $2=binary $3=test, rest=extra args
  local label=$1 bin=$2 t=$3; shift 3
  local log="$LOGS/${label}_${t}.log"
  if [ "$label" = release ]; then ( "$bin" --headless "$@" >"$log" 2>&1 ) & pid=$!
  else ( "$bin" --headless "$@" "res://scenes/tools/$t.tscn" >"$log" 2>&1 ) & pid=$!; fi
  local pid=$pid
  ( sleep "$TIMEOUT"; kill -9 $pid 2>/dev/null ) & local w=$!
  wait $pid; local rc=$?; kill $w 2>/dev/null; wait $w 2>/dev/null
  local why=""
  [ $rc -ge 128 ] && why="crash/kill rc=$rc"
  [ -z "$why" ] && [ $rc -ne 0 ] && why="exit $rc"
  [ -z "$why" ] && grep -qE "SCRIPT ERROR|Parse Error|handle_crash|Segmentation|\bFAIL(ED)?\b" "$log" && why="error in log"
  if [ -n "$why" ]; then fails+=("$label $t: $why ($log)"); echo "FAIL $label $t: $why"
  else passes=$((passes+1)); echo "ok   $label $t"; fi
}

tests() { if [ -n "$only" ]; then echo $only; else ls scenes/tools/*Test.tscn | xargs -n1 basename | sed 's/\.tscn$//'; fi; }

if [ $stage != release ]; then
  echo "== debug stage (editor binary) =="
  "$GODOT" --headless --path . --import >/dev/null 2>&1
  for t in $(tests); do
    case " $SKIP_HEADLESS " in *" $t "*) echo "skip $t (needs a window)"; continue;; esac
    run debug "$GODOT" "$t" --path .
  done
fi

if [ $stage != debug ]; then
  echo "== release stage (export template) =="
  [ -x "$REL" ] || { echo "release template missing: unzip macos.zip into builds/smoke/tpl"; exit 2; }
  "$GODOT" --headless --path . --export-pack "macOS Smoke (local)" "$PCK" >"$LOGS/export.log" 2>&1 \
    || { echo "FAIL export (see $LOGS/export.log)"; exit 1; }
  rel_list=$RELEASE_TESTS; [ -n "$only" ] && rel_list=$only
  cp "$PCK" "${REL}.pck"   # a template loads <binary>.pck next to itself
  for t in $rel_list; do run release "$REL" "$t" -- "--smoke=$t"; done
fi

echo "== $passes passed, ${#fails[@]} failed =="
for f in "${fails[@]}"; do echo "  $f"; done
[ ${#fails[@]} -eq 0 ]
