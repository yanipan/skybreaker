#!/bin/bash
# Clarity pass capture (27/11): en at 750x1334, 1290x2796, 2048x2732, then he / ja at 1290x2796, into
# docs/quality/after/clarity/<size>[-<lang>]/. Needs a real window (not --headless). Private HOME per run.
set -u
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
QA_HOME="${QA_HOME:-/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_clarity}"
mkdir -p "$QA_HOME"
run() {
	local size="$1" lang="$2"
	local sub="$size"; [ "$lang" != "en" ] && sub="$size-$lang"
	local out="$ROOT/docs/quality/after/clarity/$sub"
	rm -rf "$out"; mkdir -p "$out"
	( cd "$ROOT" && HOME="$QA_HOME" "$GODOT" --path . res://scenes/tools/quality/QClarityView.tscn -- \
		--qv="$size" --lang="$lang" --qv_out="$out" > "$out/capture.log" 2>&1 )
	echo "$sub exit $? frames $(ls "$out"/*.jpg 2>/dev/null | wc -l | tr -d ' ') errors $(grep -cE 'SCRIPT ERROR|^ERROR:' "$out/capture.log")"
}
if [ $# -gt 0 ]; then run "$1" "${2:-en}"; exit; fi
for s in small tall tablet; do run "$s" en; done
for l in he ja; do run tall "$l"; done
