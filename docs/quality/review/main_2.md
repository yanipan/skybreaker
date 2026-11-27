# Review: scripts/Main.gd lines 470-940

Compared with `8796069`. Survival score, `GameState.add_score`, and `GameState.run_secs` in `_process` (475) match. Heart count and the best-score read match. Pause key handling in this window still calls `_toggle_pause`. Score, best, and the challenge line each use one `tr()` format (`SCORE  %s`, `BEST %s`, `BEAT %s  %d`), and those keys exist in the locale files. HUD, guide, and curtain layers are children of Main, so a scene reload frees them. Controls built here set `MOUSE_FILTER_IGNORE` (labels and the coin counter do too).

## 1. Guide work and a prefs save run from the HUD tick

Line: 488 calls `_update_hud`, which calls `_update_guides` at 865. Body checked at 999-1049.

Trigger: every frame once the HUD exists. From 1s until the move guide is marked seen, and again for the fire, torpedo, weapon, and shop guides until each is seen. The prefs write runs on the first frame the ship is firing.

Why: `_update_guides` is new versus `8796069` (the old `_process` went straight from shake to the level banner). Each call looks up the player group. While the move guide is unseen, line 1027 calls `tr("DRAG TO MOVE")` and `SbCoach.try_offer` every frame. `try_offer` calls `in_cutscene` before `is_up()`, and `in_cutscene` allocates the cutscene group and, when that group is empty, walks from the scene root. The same order runs while that guide is already on screen. With a torpedo loaded after 8s, line 1037 allocates `get_nodes_in_group("enemies")` every frame. Line 1049 does the same for starbases. On the first firing frame, line 1006 calls `SbPrefs.set_value`, which saves `ui_prefs.cfg` (temp file plus rename) on the game thread. The comment on `_update_hud` says this path never writes the game.

Fix: drive guides from the signals they already wait on, or from a slow timer. While `SbCoach.is_up()` is true, do not call `try_offer`. Count enemies without building the group array. Set `PREF_FIRED` from the shot signal, once.

CONFIRMED

## 2. Boss group allocated every frame, and `tr()` while the score counts up

Line: 857. Score text: 837 calls `_write_score` at 810 and 815.

Trigger: the boss lookup runs every frame for the whole run, including sectors with no boss. The score strings run every frame while the shown number is at least 1 point behind `GameState.run_score` and motion is on (a kill worth several points). A 1-point survival tick snaps, because the gap is under 1.

Why: `get_nodes_in_group("bosses")` builds a new Array on every call. `_write_score` calls `tr()` twice, builds two strings, and assigns both labels, which marks them for layout. The old HUD wrote those labels only from `_on_score_changed` and `_on_money_changed`.

Fix: remember the live boss when it spawns, and drop it when it leaves the tree. Build the score and best strings only when the integer on screen changes.

CONFIRMED

Await, tween callbacks, physics `add_child`, and `get_tree()` after a scene change: none in this window. `_shake` (584) only changes feel (cap, reduce-motion, 5 starts per second). Feel hooks at 919-938 play one new sting each. Those stings are not also played elsewhere.

REPORT:
- 865 (body 999): new HUD tick searches the tree, calls `tr()`, and saves prefs on the first shot.
- 857 and 810: boss-group alloc every frame, and `tr()` twice per frame while a score pop counts up.

CONFIDENCE: high
