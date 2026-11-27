#!/bin/bash
# Start screen + boot look check (menu screen pass). Writes docs/quality/after/menu/<size>[-lang]/NN_state.jpg.
#   scripts/tools/quality/q_menu_view.sh [small tall tablet lang]
# Every run uses a private HOME (QA_HOME, default the qa_home_menu scratch folder); its game data is wiped first.
set -u
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
QA_HOME="${QA_HOME:-/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_menu}"
OUT="$ROOT/docs/quality/after/menu"
PARTS=("$@"); [ ${#PARTS[@]} -eq 0 ] && PARTS=(small tall tablet lang)
GAME_DATA="$QA_HOME/Library/Application Support/Godot/app_userdata/Skybreaker"
run_one() {  # folder size extra-args
	local name="$1"; local dir="$OUT/$1"; local size="$2"; shift 2
	rm -rf "$dir" "$GAME_DATA"; mkdir -p "$dir" "$QA_HOME"
	( cd "$ROOT" && HOME="$QA_HOME" "$GODOT" --path . res://scenes/tools/quality/QMenuView.tscn -- \
		--qsize="$size" --qout="$dir" "$@" > "$dir/capture.log" 2>&1 )
	echo "$name: exit $? frames $(ls "$dir"/*.jpg 2>/dev/null | wc -l | tr -d ' ') errors $(grep -cE 'SCRIPT ERROR|^ERROR:' "$dir/capture.log")"
}
for p in "${PARTS[@]}"; do
	case "$p" in
		lang) for l in de he ja; do run_one "tall-$l" tall --lang=$l --qset=lang; done ;;
		*) run_one "$p" "$p" --lang=en ;;
	esac
done
