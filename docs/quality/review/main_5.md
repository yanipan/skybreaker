# Review: scripts/Main.gd lines 1860-2330

Compared with `8796069` for state functions in this range. `_close_pause`, `_on_main_menu`, `_on_quit_app`, `_finish_death_sequence`, `_on_play_again`, and `_on_game_over_menu` match the old save, telemetry, pause, respawn reload, and scene-change behavior. Victory continue still only unpauses and opens the start screen. No second handler on one tap, no card that cannot close, no layer left across a reload, no `get_tree()` after a scene change, no glued `tr()` pieces.

## 1. Game over "NEW BEST" is false on a record run

Lines: `2046-2054`, `2087-2088`, `2105-2108`.

Trigger: solo game over on a run that beats `GameState.high_score`. `Online.finish_run(false)` stores `last_run.score` at the start of `_on_player_died`. The death dwell then keeps adding survival score (`_process` adds `SURVIVAL_SCORE_PER_SECOND` for the whole 2.4s of scaled dwell time, so +2 or +3). `_finish_death_sequence` calls `commit_high_score()` before `_show_game_over()`, so the saved record is the post-dwell `run_score`.

Why it is wrong: `_final_score()` shows the pre-dwell `last_run` score. `best` is `score >= GameState.high_score` after that commit, so it is false whenever the dwell added points. The card says `SCORE` for the lower number, then `BEST` for the higher number that this same run just saved. The new-best sting is skipped. Old code (`1616`) showed `GameState.run_score` after the same commit, so a record read as NEW BEST.

Minimal fix: drive the count-up and `best` from `GameState.run_score` (`best` stays `run_score > 0 and run_score >= GameState.high_score`). That matches the number just saved.

CONFIRMED.

## 2. Low hull redraws allocate every frame

Lines: `2177`, `2179-2185`, `2191-2197`, `2213`, `2242-2246`, `2277-2283`, `2291-2304`.

Trigger: hull fraction is above 0 and at or under 30% while the player is alive (`_feel_low_hull(true)`). Reduce-motion does not stop it.

Why it is wrong: `HullGauge` is `PROCESS_MODE_ALWAYS`. While `low`, `_process` calls `queue_redraw()` every frame, and `set_values` refuses its early-out, so the HUD refresh redraws too. Each `_draw` builds a new `StyleBoxFlat` per rounded rect (about 7 with one shield pip, more as shield levels grow) plus a duplicated polygon. With reduce-motion the pulse value is constant, so those redraws do not even change pixels. `HudVignette` does the same every-frame `queue_redraw` while low and draws 48 rects per frame (12 steps, 4 edges). That is the whole low-hull fight, on the phone, with bullets already spawning.

Minimal fix: cache one `StyleBoxFlat` (or draw the bars with `draw_rect`) and redraw only when the pulse or the values change. Skip the per-frame redraw when `not SbKit.animating()`.

CONFIRMED.

REPORT: Game over NEW BEST never shows on a record run because the card score is the pre-dwell `last_run` value and `high_score` already includes the dwell ticks.
REPORT: Low-hull gauge allocates StyleBoxes and redraws every frame (vignette redraws 48 rects) for the whole time hull is low.
CONFIDENCE: high
