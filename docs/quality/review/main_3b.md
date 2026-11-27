# Review: scripts/Main.gd lines 1170-1400

Window as read: `_spawn_enemy_spawner` (1171) through the end of `_begin_cutscene` (1396). The warp comment starts at 1399. `_begin_warp_transition` itself starts at 1402, so its body is outside this window.

Compared with `8796069`. Spawner spawn matches, including `add_child` from the ready path. The physics watchdog matches: two reloads per launch, the same guards (death, warp, entry, cutscene, level transition, tree paused), then `physics_reloads += 1`, `_snapshot_and_save()`, and `reload_current_scene.call_deferred()` with no `get_tree()` after that call. Banner time is still 3.0s. `_update_level_banner` matches, including the last-second fade and the `queue_free` when the timer hits 0. `_check_level_complete` matches: boss sequence, finale-on-kill, `pending_story_key`, and the finale hold (`_level_transitioning`, bullet clear, i-frames, spawner frozen, `create_timer` into `_begin_cutscene(..., true)`). `_begin_cutscene` matches, including the empty-beats fallthrough, intro `_snapshot_and_save`, and the ending path: `sector_complete` with `won`, `Telemetry.flush`, `Online.record_sector` / `finish_run(true)`, veteran bonus, `clear_carry`, `clear_respawn`, `save_run_state`, `_show_victory`.

`_spawn_mobile_controls` now keeps the node on `_mobile_controls`. That is a typed live instance, not a freed one. `_spawn_level_banner` draws through `_make_banner` and may add one extra line, `tr("BOSS AHEAD!")` or `tr("MINI-BOSS AHEAD!")`. Each line is one translation key. The sector name is still `tr(String(_level_data.get("name", "Sector")))`, same as the old banner. `_make_banner` sets `MOUSE_FILTER_IGNORE` on the box. `SbKit.label` does the same on the labels, so the title does not eat taps. The fit lambda checks `is_instance_valid` before writing size or position, and the shrink path is `call_deferred`. `_drop_level_banner` only `queue_free`s the banner and clears the fade timer. `_level_banner` is typed `Control`, so the VBox assign is valid. Nothing in this window was added to `_process`. The banner fade was already there.

Await, tween, and physics `add_child`: none in this window. The cutscene node is added from the level-complete path and from a tree timer, the same as `8796069`.

REPORT: none.
CONFIDENCE: high
