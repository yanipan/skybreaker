# Review: scripts/Main.gd lines 1400-1860

Compared with `8796069` for the state functions in this range. Warp commit, sector save, telemetry, `Online.record_sector`, carry, level increment, and `reload_current_scene` match. Entry still freezes the spawner, locks firing, and disables monitoring the same way, and the curtain still ignores taps. Death still stashes respawn before the life drop, wipes and saves a game over the same way, and keeps the same slow-mo dwell. Pause, background save, countdown pause, and RESUME match. No freed-node use after the countdown `await`, no `get_tree()` after reload, no double tap, no card that stays open, no glued `tr()` pieces. The new death lines and the warp coin tally only change what is drawn. `Boss.mercy_cut()` is a read.

## 1. Warp rumble no longer holds a full shake

Line: `1416` (`_update_warp`).

Trigger: a sector clear starts the warp after any camera shake this scene. Boss death asks for intensity 18 over 0.8s (`Boss.gd` 911 and 969). Most clears also start after `_shake_time_left` has already hit 0 while `_shake_intensity` is still the last hit (10 to 18). `_process` runs `_update_shake` before `_update_warp`.

Why it is wrong: the old loop pinned the shake every frame:

```
_shake_intensity = max(_shake_intensity, 3.0 + 6.0 * eased)
_shake_time_left = 0.15
_shake_duration = 0.15
```

Amplitude is `time_left / duration`, so that was a full-strength rumble for the whole warp, at least as strong as the last hit. `_shake(..., 0.15, true)` does not do that. While a shake is still running it keeps the old duration (0.8s stays 0.8s) and only floors `time_left` at 0.15, so amplitude falls to about `0.15/0.8`. Once `time_left` is already 0, the hold branch replaces intensity with the small ramp (3 rising to 9) instead of `max` with the leftover. Reduce-motion also scales this rumble now; the old three writes did not. Death at `1638-1639` is fine: it zeroes `time_left` first, so the same helper opens a full `DEATH_DURATION` window.

Minimal fix: put the three old assignments back in `_update_warp`. Do not route this refresh through `_shake`.

CONFIRMED.

REPORT: Warp engine rumble is much weaker than `8796069` because `_shake(..., true)` no longer pins duration to 0.15 or keeps the previous intensity.
CONFIDENCE: high
