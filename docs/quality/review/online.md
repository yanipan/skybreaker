# Online, lobby, cutscene review

Base `8796069`, files `scripts/OnlineUI.gd`, `scripts/net/CoopLobbyUI.gd`, `scripts/Cutscene.gd`. Diffs read with `-U8`, then the current functions around each hunk. Picking checked against Godot 4.6.3 `Viewport::_gui_find_control_at_pos`: children are tested before a parent, and `MOUSE_FILTER_IGNORE` only skips that control.

## Findings

### 1. Pinned row acts on the pilot underneath

CONFIRMED. High.

`scripts/OnlineUI.gd:310` (pin over the list), `:452` and `:490` (row and the empty flag slot are `IGNORE`), `:513` and `:519` (`_row_at` only walks `_list`). `scripts/ui/SbKit.gd:1318` starts a gesture for any point inside the scroll rect. The scroll is `IGNORE` at `OnlineUI.gd:296`, so the list flags stay pickable.

Steps: open the leaderboard with your row and at least one other custom name. Scroll until your row leaves the list and the pin shows. Long-press the pinned name, or tap the empty slot on its right (same place as a flag).

The pin is painted on top, but every control in that stack ignores the mouse, and the scroll's `_input` does not know the pin exists. Godot then hits the list row in the same rectangle. A still hold calls `_confirm_report` with that row's `who`. A tap on the right slot presses that row's flag (`:483`). The dialog names the other pilot. Confirm sends `Online.report_name` for them. Your own pin is not reportable, so the gesture you aimed at "(YOU)" never targets you.

Fix: after the pin is built (`:419`), set that row's `mouse_filter` to `STOP`. In `_on_row_tap` and `_on_row_long_press`, return when `_pin.visible` and the point is inside `_pin`'s global rect.

### 2. Offline run says the score was saved for the board

CONFIRMED. High.

`scripts/OnlineUI.gd:742`. At `8796069` this branch said "Not ranked: this run started offline."

Steps: finish a run whose `GameState.run_token` is empty (start never reached the server). The run-over card opens.

`Online.finish_run` (`scripts/autoloads/Online.gd:168`) emits and returns without `_queue_pending`. Nothing is stored to send later. The queued branch at `:746` is the line that is true for a saved retry. This branch tells the player the score is on the phone and will reach the board if they play online. Closing the card also clears `GameState.last_run` (`:703`, `:780`, `:783`).

Fix: put the `8796069` sentence back on the empty-token branch.

### 3. A short tap no longer reports a name

CONFIRMED behaviour change. Medium.

`scripts/OnlineUI.gd:504` and `:512`. At `8796069` a release on someone else's row opened REPORT NAME. The hint was "Tap a name to report it."

Steps: open the leaderboard, short-tap another pilot's name (not the flag), finger still, under 400 ms.

`_on_row_tap` only bumps the row and increments `row_taps`. The report opens from a 600 ms hold or the flag. Drag is correctly ignored (`SbKit.gd:1360` emits `tapped` only when the finger did not drag). The header at `OnlineUI.gd:21` says the report path is unchanged. It is not. `Online.report_name` itself is the same call once the dialog is open (`:543`).

Fix: if the old rule still stands, call `_confirm_report` from `_on_row_tap` when `row.reportable` is true. Keep the drag check so a scroll does not report.

### 4. Android back on the run-over card clears `GameState.last_run`

CONFIRMED behaviour change. Medium.

`scripts/OnlineUI.gd:702` passed into `_open` at `:705`.

Steps: finish a run, leave the card up while it says "Sending your score...", press Android back or Escape.

`leave` writes `GameState.last_run = {}` and closes. CLOSE and LEADERBOARD already did that write. At `8796069` the overlay had no back action, so this key did not clear the result. The rank update in `_on_run_finished` (`:794`) then no-ops because `_root` is null. The upload in the `Online` autoload still finishes. The player never sees the rank.

Fix: if back should only match CLOSE, leave it, and accept the lost line. If the card must stay until the rank arrives, point this screen's back at a close that does not clear `last_run` until `ranked`, `queued`, or `refused` is set.

### 5. The last 0.14 s of a close lets taps through the veil

CONFIRMED. Low.

`scripts/ui/SbKit.gd:767` (`LEAVE_SEC` is 0.14). `OnlineUI.close` (`scripts/OnlineUI.gd:76`) nulls `_root`, then calls that.

Steps: open any online or co-op screen, tap BACK or CLOSE, tap again in the same spot before the fade ends.

The veil is set to `IGNORE` at once, while it is still on screen. The second tap hits the start screen under the card. Screen changes use `popup_replace` / `close_now` and do not do this. A fading popup is also absent from `_root`, so a second open does not retire it. It frees itself when the fade ends. Buttons on the dying popup are disabled, so the release that closed it does not press them again.

Fix: keep the veil on `STOP` until `queue_free`, or pass the fading popup into the next `_open` as `old`.

## Checked, no bug

Network, lobby, report, telemetry. Same calls and arguments as `8796069`: `Online.board`, `Online.report_name`, `Online.set_pilot_name`, `Online.get_challenge`, `Online.create_challenge`, `host.start_challenge`, `LobbyApi` `/v1/room/create`, `/v1/room/join`, `/v1/quick`, `/v1/quick/cancel`, `Net.start_coop`, `Net.leave_coop`, `Net.client` signals, `CoopSession.begin_run`, `Telemetry.track("coop_start", ...)`, `change_scene_to_file`. `start_challenge` is now awaited. On success the UI is already closed inside that function. On failure the same error string is shown again. No second request.

Camera scan. Every `_screen` still stops the feed and bumps `_gen` (`CoopLobbyUI.gd:65`). The scan loop returns on a gen mismatch before `tex.get_image` (`:408`). New `_exit_tree` (`:60`) stops the feed if the lobby leaves the tree mid-scan. That closes a leak. It does not change join or decode.

Row tap versus drag, apart from finding 1 and finding 3. `SbScroll` ignores emulated mouse (`SbKit.gd:1335`). One finger is one tap. A vertical drag sets `blocked()` so the flag's `pressed` returns (`OnlineUI.gd:486`). A normal row flag reports once.

Cutscene. Pause is still set in `play` (`Cutscene.gd:88`) and cleared in `_finish` (`:450`). Skip and the tap catcher use `_is_tap`, which drops emulated mouse (`:387`). Dismiss sets `_dismissing` before the emulated click can arrive, and the catcher returns (`:396`). The new `sb_cutscene` group (`:83`) only feeds `SbCoach.in_cutscene`. No save, no `GameState` write.

Crashes. No path found that uses a freed node after `await`, or `get_tree()` after this node is gone. Board loads bail on a dead `_status` (`:352`). Co-op awaits bail on `_gen`. The tip timer checks `is_instance_valid` (`CoopLobbyUI.gd:108`). The score tween checks the label (`OnlineUI.gd:714`). Node coroutines are cancelled with the node.

Popups. `_open` uses `popup_replace`, so one card replaces the other. Back on each co-op screen calls the same callable as that screen's BACK or CANCEL, including `_cancel_quick` while searching (`CoopLobbyUI.gd:458`). Nothing stays up across a scene change except the 0.14 s fade in finding 5.

Text. Strings in these files go through `tr()` or `TranslationServer.translate`. No placeholder left in. "SEARCHING FOR A PILOT" plus dots is unchanged from `8796069`. Flattened newlines are wrap only.

Leaks. `run_finished` is connected once (`OnlineUI.gd:789`). Lobby signals attach to the client `start_coop` just made. `Net.leave_coop` frees that client. No per-frame `queue_redraw` on the rows. `_Stars`, `StateArt`, and `WaitArt` each redraw one control while motion is on. `BoardRow._draw` (`:938`) allocates a `StyleBoxFlat` per redraw, which is the short pop-in, then stops.
