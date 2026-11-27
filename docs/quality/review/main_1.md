# Review: scripts/Main.gd lines 1-470

Compared with `8796069`. Boot writes match: sector seed, `Telemetry.reset_sector_counters`, `reset_mission_stats`, story and warp flags, sidekick carry, resume and intro. Co-op sector jump, down, revive, return, and leave match, including `GameState.lives`, `stash_respawn`, `pending_warp_entry`, `Engine.time_scale = 1.0`, `Net.leave_coop`, and `reload_current_scene.call_deferred`. `_coop_end` still tracks `coop_end` and still leaves on CONTINUE or after 20s. `_unhandled_input` in this window is the same guard as before. No `_process` in this window (it starts at 475).

Banner and result-card changes are display. `_make_banner` parents the notice to `_hud_root` under the same name it looks up, with `MOUSE_FILTER_IGNORE`. The result popup veil is `MOUSE_FILTER_STOP` on layer 120, same layer as the old dim. `SbPopup.close` and the count-up tweens check validity. Partner ships are added from `NetClient._on_msg`, not from a physics callback. Score lines use one `tr()` format each (`SECTOR %d REACHED`, `%s   %s   (YOU)`, `TEAM   %s`), then substitute. Android back and Escape are taken once: Godot 4.6 walks `_unhandled_input` in reverse tree order and stops after `set_input_as_handled`, and `SbKit.os_back` runs once per frame.

No problems in this window.

REPORT:
- None.

CONFIDENCE: high
