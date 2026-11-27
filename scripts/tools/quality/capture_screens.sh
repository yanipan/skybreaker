#!/bin/bash
# Quality-pass screen capture: every reachable screen/state of Skybreaker at three sizes,
# plus German / Hebrew / Japanese runs of the main menus at the tall phone size.
#
#   scripts/tools/quality/capture_screens.sh <out_dir> [small tall tablet lang]
#
# Writes <out_dir>/screens/<size>/NN_<state>.jpg (+ manifest.json, capture.log),
# <out_dir>/screens/tall-<lang>/..., <out_dir>/sheets/*.jpg and <out_dir>/SCREENS_INDEX.md
# (a hand-written part of an existing index below "<!-- manual -->" is kept), plus BEFORE/AFTER pair
# sheets against QSHOT_BASELINE (default docs/quality/baseline): a state that also exists there keeps
# its baseline file name, so pairs line up by name.
#
# Every Godot run gets a private HOME (QA_HOME, default the qa_home_A scratch folder) so the
# game's real save folder is never touched; the game's app_userdata under it is wiped before
# each run (fresh first launch). Needs a real window (not --headless): the window is made
# borderless from the tool, so tall sizes are not clamped to the Mac screen.
# Pillow lives in ~/.venvs/qshot (created on first use).
set -u
if [ $# -lt 1 ]; then echo "usage: $0 <out_dir> [small tall tablet lang]"; exit 1; fi
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
mkdir -p "$1"
OUT="$(cd "$1" && pwd)"
shift
PARTS=("$@")
[ ${#PARTS[@]} -eq 0 ] && PARTS=(small tall tablet lang)
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
QA_HOME="${QA_HOME:-/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_A}"
LANGS="${QSHOT_LANGS:-de he ja}"
case "$QA_HOME" in *qa_home_A*) ;; *) echo "QA_HOME must be a qa_home_A folder"; exit 1;; esac
mkdir -p "$QA_HOME" "$OUT/screens" "$OUT/sheets"
GAME_DATA="$QA_HOME/Library/Application Support/Godot/app_userdata/Skybreaker"

run_one() {   # $1 = folder name, rest = user args
	local name="$1"; shift
	local dir="$OUT/screens/$name"
	rm -rf "$dir" "$GAME_DATA"
	mkdir -p "$dir"
	echo "== $name"
	( cd "$ROOT" && HOME="$QA_HOME" "$GODOT" --path . res://scenes/tools/quality/QShotRun.tscn -- \
		--qshot_out="$dir" "$@" > "$dir/capture.log" 2>&1 )
	echo "   exit $?  frames $(ls "$dir"/*.jpg 2>/dev/null | wc -l | tr -d ' ')  errors $(grep -cE 'SCRIPT ERROR|^ERROR:' "$dir/capture.log")"
}

for p in "${PARTS[@]}"; do
	case "$p" in
		small|tall|tablet) run_one "$p" --qshot="$p" ;;
		lang) for l in $LANGS; do run_one "tall-$l" --qshot=tall --qshot_set=lang --lang="$l"; done ;;
		*) echo "unknown part $p" ;;
	esac
done

PY="$HOME/.venvs/qshot/bin/python"
if [ ! -x "$PY" ]; then python3 -m venv "$HOME/.venvs/qshot" && "$PY" -m pip install -q pillow; fi
BASE="${QSHOT_BASELINE:-$ROOT/docs/quality/baseline}"
"$PY" "$ROOT/scripts/tools/quality/qshot_sheets.py" "$OUT" "$BASE"
