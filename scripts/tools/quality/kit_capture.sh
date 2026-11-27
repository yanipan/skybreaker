#!/bin/bash
# UI kit gallery capture: every page in en / de / he / ja at 750x1334, 1290x2796 and 2048x2732, then one
# contact sheet.   scripts/tools/quality/kit_capture.sh [out_dir] [small tall tablet]
# Default out_dir docs/quality/kit. Needs a real window (borderless, sized at run time), not --headless.
# Each run gets a private HOME (QA_HOME) so the game's real save folder is never touched.
set -u
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
OUT="${1:-$ROOT/docs/quality/kit}"
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
[ $# -gt 0 ] && shift
SIZES=("$@"); [ ${#SIZES[@]} -eq 0 ] && SIZES=(small tall tablet)
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
QA_HOME="${QA_HOME:-/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_K}"
mkdir -p "$QA_HOME"
for s in "${SIZES[@]}"; do
	echo "== $s"
	( cd "$ROOT" && HOME="$QA_HOME" "$GODOT" --path . res://scenes/tools/quality/KitGallery.tscn -- \
		--kitcap="$s" --kitcap_out="$OUT" > "$OUT/capture_$s.log" 2>&1 )
	echo "   exit $?  frames $(ls "$OUT"/${s}_*.jpg 2>/dev/null | wc -l | tr -d ' ')  errors $(grep -cE 'SCRIPT ERROR|^ERROR:' "$OUT/capture_$s.log")"
done
PY="${KIT_PY:-/Users/yanivshimoy/.venvs/qshot/bin/python}"
"$PY" "$ROOT/scripts/tools/quality/kit_sheet.py" "$OUT"
