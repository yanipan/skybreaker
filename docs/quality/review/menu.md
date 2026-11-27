# Menu review (StartScreen.gd, Boot.gd vs 8796069)

Read-only. Diff and current files only. Game not run.

## Start paths

`_on_new_game` (562), `_prepare_new_run` (637) and `_on_continue` (656) match 8796069: same `begin_run` / `Online.start_run()` / lives, level, carry, telemetry, intro reset, `save_run_state`, and `resume_pending`. No active run still calls `_on_new_game` at once (540). An active run asks first (545); confirming calls `_on_new_game`.

`start_challenge` (574) still `begin_run(0, code, target, who)` then `await Online.start_run(code)`, then `_prepare_new_run` on a good seed. The snapshot (580-602) covers every field `begin_run`, `Dda.reset_run` and `Juice.reset_combo` write. A network failure (`success` false) does not save, and the memory restore is complete.

Two timing changes sit under those functions. See findings 2 and 4.

## Findings

### 1. CONFIRMED. Bad challenge reply is restored in memory and left wrong on disk

`scripts/StartScreen.gd:605` (restore 607-629). `Online.start_run` (`scripts/autoloads/Online.gd:141`) saves before it returns.

Steps: have a solo run (money not 400, a sector above 1). Enter a challenge code. The server answers `success: true` with no seed or seed <= 0. The menu shows the error and the in-memory run looks restored. Quit from the menu (EXIT does not save) or let the OS kill the app. Relaunch.

Why: `begin_run` already set money to `CHALLENGE_START_MONEY` (400), cleared run score, deaths, sectors and the beam gift, and stored the challenge code, target and name. On `success`, `Online.start_run` writes that mix with `save_run_state` and, if the body has `name`, assigns `Online.pilot_name`, which writes `user://pilot.cfg` (`Online.gd:29`). The caller then puts memory back and returns without saving. The save still has the old level, lives and carry, plus money 400, a challenge code and zeroed run stats. Next launch, `Main.gd:706` shows "BEAT ...", and `Dda.enabled` (`Dda.gd:54`) stays false for that run because `challenge_code` is set. A normal failure (`success` false) does not take this path.

Fix: after the assignments at 607-629, call `GameState.save_run_state()`. If `r.has("name")`, set `Online.pilot_name` back to the name captured before `begin_run`.

### 2. CONFIRMED. One tap can skip the splash and the title hold

`scripts/Boot.gd:400` and `scripts/Boot.gd:374`. Hold gate at `Boot.gd:466`.

Steps: turn REDUCE MOTION on, relaunch. Tap once during the splash. The project does not turn off mouse-from-touch, so the engine default stands: one tap is a touch event and then a mouse event in the same call. Reduce motion makes `_end_splash` call `_on_splash_faded` before it returns, so `_splash_done` is already true when the second event arrives and `_hold_skipped` is set. If the scene load has finished, the menu appears at `MIN_HOLD_SECONDS` (0.45s) instead of after the 1.5s title hold.

A second case needs no reduce motion: after the splash has faded, one mouse-wheel notch is an `InputEventMouseButton` with `pressed` true. There is no `button_index` check, so the wheel sets `_hold_skipped`. At 8796069 a tap after the splash did nothing.

With motion on, the splash fade is 0.2s, so the emulated event in the same frame does not see `_splash_done`. That path still waits out the title hold.

Fix: in `_input`, ignore `event.device == InputEvent.DEVICE_ID_EMULATION`, and accept a mouse button only when `button_index == MOUSE_BUTTON_LEFT`.

### 3. CONFIRMED. A new player no longer gets Leaderboard or Co-op

`scripts/StartScreen.gd:174` (buttons at 304).

Steps: first launch, no active run, high score 0, no custom pilot name, `last_run` empty, `won_once` false. Open the menu.

Why: `_decide_reveal` stores `menu_stage` = `new` in `user://ui_prefs.cfg` and leaves `show_leaderboard` and `show_coop` false until a finished run sets `menu_run_done`. At 8796069 both buttons were always built (Co-op only when `LobbyApi.available()`). This is not a save-file change (`SbPrefs` is its own file). It does remove two actions. The file header describes it as intended. It is still a behaviour change past display.

Fix: if this pass must stay display-only, build Leaderboard whenever the old screen did, and Co-op when `LobbyApi.available()`.

### 4. CONFIRMED. Reduce motion drops the 0.55s menu exit

`scripts/StartScreen.gd:676`.

Steps: turn REDUCE MOTION on. Tap NEW GAME (confirm first if a run is saved), CONTINUE, or finish a challenge start.

Why: `_animate_menu_out` uses `SbKit.tween`, which returns null when reduce motion is on, then calls `change_scene_to_packed` immediately. At 8796069 `create_tween` always slid for 0.55s. Default reduce motion is off, so the usual path is still 0.55s (`offset:y` and `rotation` unchanged). `SbKit.tween` also sets `ignore_time_scale`. `_ready` sets `time_scale` to 1, so that does not change the wait while the default stands.

Fix: drive this tween with `create_tween` as before if the 0.55s wait is part of the start, including when reduce motion is on.

### 5. SUSPECTED. Settings close timer can outlive the screen

`scripts/StartScreen.gd:969`.

Steps: open settings, close them, then with REDUCE MOTION on start a run before 0.24s (`LEAVE_SEC` 0.14 + 0.1). The scene changes at once (finding 4). The `SceneTreeTimer` is not a child of this node.

Why: the lambda is created on `StartScreen`. If Godot still calls it after the node is freed, that is an error on a freed instance. If the callable is dropped with the node, nothing happens and this is harmless. Not reproduced: the game was not run.

Fix: free the settings layer from the popup leave callback (killed with the node), not from a tree timer.

## Other categories

Crashes: no confirmed crash. `start_challenge` checks `is_instance_valid(msg)` after the await. Buttons are not added from a physics callback. The settings `closed` signal cannot loop: `closing` is set before `closed`, and `_settings_layer` is cleared before a second `close`.

Input: menu buttons do not run twice per tap. `SbButton._gui_input` ignores finger 0 when mouse-from-touch is on and lets the button handle the emulated click. Popup veils are `MOUSE_FILTER_STOP` from the moment they exist, so a tap does not reach the menu while a popup is open. Android back closes only the top kit popup (`os_back` is once per frame). With nothing open and `app_can_quit`, back now asks before quit (`StartScreen.gd:508`). The EXIT button still calls `quit` directly, as at 8796069. `quit_on_go_back` is already false.

Popups: settings, language, new-game and exit popups close or die with `reload_current_scene`. None stay up across a scene change. No stack that cannot be closed.

Text: user-facing strings in these two files go through `tr()`. Sampled locale files keep `%s` / `%d` on "BEST RUN", "CONTINUE: SECTOR", "Player ID" and the new-game sentence. "SHIMONSTER" is the brand word, as before. Nothing glued from separate sentences.

Leaks: nothing that connects a signal again on each open, and nothing that `queue_redraw`s many nodes every frame. `_VolumePips._draw` (824) builds five `StyleBoxFlat`s per redraw, only when a volume step changes. Boot rewrites one "loading" label per frame (448).

New settings that are not the run save: MUSIC and SOUND call `AudioManager.set_music_volume` / `set_sfx_volume` (save into `ui_prefs.cfg`). REDUCE MOTION is read by `Main._shake` (shake kept at 0.25). TIPS gates `SbCoach`. All default to the previous feel until the player flips them.

## Report

1. CONFIRMED `StartScreen.gd:605`: a challenge reply with `success` and seed <= 0 restores memory but leaves the wiped run (money 400, challenge code) in the save.
2. CONFIRMED `Boot.gd:400`: with reduce motion one tap skips the splash and the 1.5s title hold; a mouse wheel does the same after the splash.
3. CONFIRMED `StartScreen.gd:174`: a brand-new player no longer sees Leaderboard or Co-op.
4. CONFIRMED `StartScreen.gd:676`: reduce motion starts the run immediately instead of after the 0.55s menu slide.
5. SUSPECTED `StartScreen.gd:969`: the settings-close tree timer can fire after a reduce-motion scene change.

CONFIDENCE: high
