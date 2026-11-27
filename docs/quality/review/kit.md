# UI kit review

Read-only review of `scripts/ui/SbKit.gd`, `SbCoach.gd`, `SbPrefs.gd`, `SbTheme.gd` (new since 8796069; read whole). The game was not run. Godot 4.6 `Control::_call_gui_input` was checked in the 4.6 engine: script `_gui_input` runs, then `BaseButton.gui_input`, unless the script has accepted the event.

## 1. Android back runs every catcher

`scripts/ui/SbKit.gd:634` (`os_back`) and `:666` (`SbBackCatcher._notification`).

Steps: Main is the current scene and its catcher calls `_on_back_pressed`. Dock at a starbase. `Starbase.gd` pauses the tree and adds `StarbaseShop` to the root. The shop adds a second catcher (`StarbaseShop.gd:287`). No `SbPopup` is open. Press Android back.

`NOTIFICATION_WM_GO_BACK_REQUEST` is delivered to every node, parent first. Main's catcher runs first: `os_back` calls `handle_back`, gets false, and emits `back_unhandled` (`_toggle_pause` deferred). The shop catcher then calls `os_back` in the same frame, receives the cached false, and emits `back_unhandled` again (dismiss the guide, or bump LEAVE). Escape stays single: `_unhandled_input` marks the event handled, so only the first catcher sees it.

Why it is wrong: one OS back runs every catcher's screen action. In this live shop, Main's `_can_open_pause` sees `tree.paused` and opens nothing, so the player only sees the shop reaction. The kit still fired both handlers. A second catcher that is not gated on pause will act as well. `kit_test.gd` builds one catcher, so that test stays green. Co-op wait adds a third catcher (`CoopShop.gd:282`) whose handler is empty; Main's handler still runs beside it.

Fix: on `_back_frame`, record that `back_unhandled` was already emitted, and skip later catchers. Emit that signal from `os_back` once.

CONFIRMED.

## 2. A guide bubble lets the tap through

`scripts/ui/SbCoach.gd:157` and `:216`.

Steps: A guide is on screen and older than `HOLD_SEC` (0.6s). Tap the bubble text. Or roll the mouse wheel over the game.

The coach and the bubble use `MOUSE_FILTER_IGNORE`. `_input` does not mark the event handled. It schedules `close("tap")`, and the same press hits the control under the bubble (BUY, pause, a weapon). Any `InputEventMouseButton` with `pressed` counts, and a wheel tick is that event, so a scroll closes the guide.

Why it is wrong: the bubble looks like a panel. A tap aimed at the text also activates whatever sits under it. The wheel has no tap target. The fire guide turns `_input` off (`Main.gd`), so this is the other guides.

Fix: set the bubble to `MOUSE_FILTER_STOP`. In `_input`, close on left click and screen touch only. Leave the target itself pass-through so doing the thing still dismisses the guide.

CONFIRMED.

## 3. The veil stops blocking when close starts

`scripts/ui/SbKit.gd:761` (`close`).

Steps: Open a kit popup whose `closed` handler leaves the host up (online leaderboard / name prompt). Press the X, Escape, or Android back. During `LEAVE_SEC` (0.14s), while the panel is still on screen, tap a button on the screen behind it.

`close` sets the veil and the panel to `MOUSE_FILTER_IGNORE`, disables buttons, leaves group `sb_modal`, emits `closed`, then fades. `SbCoach.modal_up` is already false, so a guide can also show over the fading panel.

Why it is wrong: the veil still covers the screen and no longer swallows taps. Pause is a special case: its `closed` handler `queue_free`s the layer in the same call, so that fade is cut short. Online popups stay for the fade.

Fix: keep `MOUSE_FILTER_STOP` and `sb_modal` until the leave tween calls `queue_free`. Drop them only on the reduce-motion path that frees immediately.

CONFIRMED.

## 4. A scroll drag still presses a kit button

`scripts/ui/SbKit.gd:436` (`SbButton._gui_input`) and `:1360` (`SbScroll._end`).

Steps: An `SbButton` sits in an `SbScroll`. Press on the button, move more than `DRAG_PX` (14), release with the point still inside the button.

`_end` sets `blocked()` for 250ms and does not accept the release. Finger 0 returns from `_gui_input` without accepting the emulated mouse, so `BaseButton.gui_input` emits `pressed`. `SbButton` never reads `SbScroll.blocked()`.

Why it is wrong: the kit comment says that drag is never a tap. StartScreen and OnlineUI check `blocked()` in their handlers, so those two screens drop the click. A kit button whose handler does not check will run. The shop list is its own scroller (`StarbaseShop._input` plus `_buy_blocked`), separate from `SbScroll`.

Fix: on release, walk parents for an `SbScroll`. If `blocked()` is true, `accept_event()` and return before `BaseButton` handles the event.

CONFIRMED. The two screens that check `blocked()` are guarded.

## 5. Prefs replace deletes the live file first

`scripts/ui/SbPrefs.gd:123` (`_write`).

Steps: `set_reduce_motion` or `mark_seen` saves `user://ui_prefs.cfg.tmp`. `DirAccess.rename_absolute` onto the existing cfg fails. The fallback `remove_absolute`s the live file, then renames the temp file. If that second rename fails, the function warns and returns false.

Why it is wrong: the last good prefs are already gone. The next launch reads defaults: tips on, reduce motion off, no seen guides. This is `user://ui_prefs.cfg` only, never `settings.cfg` or the run save. On Android, iOS, and macOS, `rename` usually replaces the destination, so this is the failure branch (file busy, or `rename_absolute` returning an error). The corrupt branch (`:129`) also clears `_was_corrupt` with no check that the move to `.corrupt` worked.

Fix: rename the live file to `ui_prefs.cfg.bak`, move the temp file onto the live path, and put the bak back if that move fails. Do not delete the live file first.

CONFIRMED as a code path. How often rename fails on device was not run.

## Counters and tweens

No use-after-free found. `SbKit.tween` (`:48`) connects `tree_exiting` to `_kill_tweens` and the tween is created on the node, so a counter's `_step` and `_land` stop when the counter leaves the tree. `fly_to` keeps the target in a `WeakRef` and checks `is_instance_valid` before `bump`. The reduce-motion toast (`:846`) binds `queue_free` to the toast; freeing the toast drops that callable.

SUSPECTED: if `toast` is called before `host` is in the tree, `tween()` returns null and `t.get_tree()` (`:846`) is null. Current callers add the host first.

## Popups after a scene change

`NOTIFICATION_PREDELETE` (`SbKit.gd:800`) erases that popup from the static `_popups` list. A scene change that frees the host frees the popup. These files do not reparent a popup onto an autoload. No popup left behind after a reload was found.

`popup_count` (`:625`) still counts a popup that is not in the tree. That matters if `add_child` fails and `:567` has already appended it. SUSPECTED, same "parent busy" window Main already defers around Android back.

## Coach limits

`MAX_NEW_PER_SESSION` (2) is applied before `session_new` increments. `budget: false` skips the cap. Tips off, seen, pause, cutscene, and `sb_modal` match the file header. The count is static for the process, which the header calls one app session. The cap itself holds.

SUSPECTED: `session_new += 1` and `_current = c` run before `host.add_child` (`SbCoach.gd:85`). `is_up` (`:103`) does not require `is_inside_tree()`. If `add_child` fails while a notification is still propagating, the orphan stays current and later guides get `busy` until the process restarts.

## Behaviour versus 8796069

These four files do not read or write `GameState`, `settings.cfg`, the run save, `get_tree().paused`, or the network. Scores, prices, spawn timing, and combat are untouched here. `SbPrefs` writes only `user://ui_prefs.cfg`. `ui_sound` and `event_sound` call `AudioManager` for UI sounds. A second finger can press an `SbButton`; finger 0 still goes through the emulated mouse alone, so that finger does not emit `pressed` twice.

## Text

No finding. Labels use `AUTO_TRANSLATE_MODE_DISABLED` and show the string the caller passed. These files do not build a sentence out of `tr()` pieces. `fmt_int` and `fmt_rank` are symbols (`12,345`, `#3`, `999+`).

## Leaks

`fit_text` connects `resized` only when `is_connected` is false. A coach action signal uses `CONNECT_ONE_SHOT`.

`SbBadge._process` (`SbKit.gd:1142`) runs for every badge for its whole life. `SbCoach._process` (`SbCoach.gd:212`) calls `queue_redraw` every frame, and `in_cutscene` (`:135`) walks the tree to depth 4 while that one guide is up. `SbButton._draw` (`SbKit.gd:492`) allocates a `StyleBoxFlat` on each redraw. One coach or a handful of badges, not a per-enemy cost.

## REPORT

1. Android back emits `back_unhandled` from every live `SbBackCatcher`; shop and Main both run, and Main's pause guard is the only reason the second action is empty (`SbKit.gd:666`).
2. A guide bubble does not take the tap, so dismissing it also activates the control under it, and a mouse wheel closes the guide (`SbCoach.gd:216`).
3. `SbPopup.close` lets taps through the veil for the whole leave fade (`SbKit.gd:767`).
4. A drag that ends inside an `SbButton` still emits `pressed`; the button never reads `SbScroll.blocked()` (`SbKit.gd:436`).
5. Prefs save deletes the live cfg before the temp file is in place when rename cannot replace (`SbPrefs.gd:134`).

CONFIDENCE: medium
