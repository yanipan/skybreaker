# Shop review (StarbaseShop, CoopShop)

Base: 8796069. Compared with `git diff -U8` and a function-body diff. The game was not run.

## Money

Unchanged. These bodies match 8796069 exactly: `_price_for`, `_base_price_for`, `_weapon_level`, `_power_price_for_weapon`, `_apply_purchase`, `_on_buy` (checks, Player writes, `GameState.money -= price`, `EventBus.money_changed`, telemetry, `Net.send` SHOP_BUY, `shop_buy` sound, `snapshot_player`, `save_run_state`), `_input`, `_scroll_by`, `_buy_blocked`.

PRICE_SCALE stays 1.15. Repair stays 80 and torpedo refill stays 140, both exempt. The ladders are the same. The save still happens in that call, before the new coin animation. `SbKit.SbCounter.set_value` only changes a label.

Coop still pauses on open (`CoopShop.gd:96`), sends `SHOP_READY` true or false (`:174`, `:183`), and unpauses only in the same fallback as before (`:151`).

Still true, and not introduced here: a torpedo refill charges 140 even when the bay is already full (`torp_refill` never returns -1).

A new write does exist, and it is not the run save. The first-visit guide can store a seen flag in `user://ui_prefs.cfg` (`StarbaseShop.gd:1290`, `SbPrefs.mark_seen`).

## Findings

### 1. CONFIRMED. A second finger can buy again

`scripts/StarbaseShop.gd:527` (LEAVE and the X use the same button class; co-op BACK TO SHOP is `CoopShop.gd:280`).

Steps: shop is open, one finger is already down, the other finger taps BUY.

Why: BUY is an `SbKit.SbButton`. Godot turns only finger 0 into a mouse click. `SbKit.gd:439` returns for that finger so the mouse path buys once. A later finger is handled at `SbKit.gd:447` and emits `pressed` itself (`:453`). The old `Button` ignored that finger. Two fingers on one BUY therefore run `_on_buy` twice. The second call sees the money and the price after the first save, and buys the next level if it is still for sale. Each call saves.

One finger does not double. Godot 4.6 `Control::_call_gui_input` runs the script, then `BaseButton::gui_input` only if the event was not accepted. Finger 0 is not accepted by the script, and the emulated mouse presses once. The picture is a plain `TextureButton` (`StarbaseShop.gd:485`) and has no second-finger path.

Fix: in `_on_buy`, stamp `_buy_blocked_until_ms` for about 200 ms on every press that gets past the swipe guard, the same window a swipe already uses.

### 2. CONFIRMED. A full item's picture, and a BUY the player cannot afford, still fire

`scripts/StarbaseShop.gd:485`, `:876`, `:886`.

Steps: open the shop on a full item and tap its picture. Or open it with too little money and tap BUY.

Why: at 8796069 both controls were `disabled` when the price was -1 or the money was short, so `pressed` did not fire. `_refresh_all` now only dims the picture (`:876`) and hides BUY when the look is `max` (`:886`). The picture stays enabled. A short player gets a live button. `_on_buy` still returns before `_apply_purchase` and before `GameState.money -= price` (`:987` to `:992`). Nothing is spent. What changed is the bark, the wiggle, and the keeper.

Fix: set the picture `disabled` when the look is `max` if a full item should stay inert. Leave the broke tap only if that bark is wanted.

### 3. SUSPECTED. A resize can price through a null tree or a freed ship

`scripts/StarbaseShop.gd:645`, `:755`, `:810`, `:1042`.

Steps: leave the shop, or reload the scene, while a card button resizes. Sidekick is the `get_tree` case. Any kind hits the cast if `player_ref` was already freed.

Why: `button.resized` calls `_on_buy_resized`, which calls `_price_for` when the look is buy or suggest. Sidekick does `get_tree().get_first_node_in_group` with no null check (`:810`). `_base_price_for` and `_apply_purchase` still do `player_ref as Player` (`:755`, `:1042`). A freed instance throws on that assignment. `_player()` (`:679`) avoids it and is not used here. This call is new: 8796069 did not price from `resized`. Godot was not run, so `resized` after exit was not observed.

Fix: `_on_buy_resized` returns unless `is_inside_tree()`. Use `_player()` in `_base_price_for`. If `get_tree()` is null, sidekick returns -1.

### 4. CONFIRMED. Android back and Escape do not leave

`scripts/StarbaseShop.gd:1108`. Co-op wait: `scripts/net/CoopShop.gd:283`.

Steps: shop open, Android back or Escape. On the co-op wait screen, Android back.

Why: 8796069 had no back catcher in these files. `quit_on_go_back` is false. Main will not open pause while the tree is paused, and the shop already pauses it. The new catcher consumes the key and `_on_back` only bumps LEAVE, or dismisses the guide. The wait catcher is an empty function. The shop does not stick: X and LEAVE still emit `closed` and `queue_free` (`:1100`). Coop still frees the shop, the wait layer, and the strip on close and in `_exit_tree`.

Fix: none if back must not start the countdown. If back should leave, call `_on_leave` when the guide is not up.

### 5. CONFIRMED. Two quick "cannot afford" taps can leave BUY shifted

`scripts/StarbaseShop.gd:1146`. Mechanism: `scripts/ui/SbKit.gd:1082` and `:1087`.

Steps: tap a card you cannot afford, then tap it again before the shake ends.

Why: `wiggle` kills the running tween, then sets `_sb_dx` to 0 without moving `position.x` back. The new shake ends at a leftover offset. One shake by itself returns home. The card's VBox may write position on a later layout. Money does not change.

Fix: before the new shake, subtract the stored `_sb_dx` from `position.x`.

## Nothing in these checks

- One finger, touch plus the emulated mouse: one `pressed`. See finding 1.
- Taps through a veil: the shop veil and the co-op wait veil are `MOUSE_FILTER_STOP`. The partner strip is Ignore on every control, so it does not eat taps. `top_reserve` is at least the strip's minimum height, and the shop column adds `SPACE_M` (24) under a safe frame that already pads more than the strip, so the strip sits above the title at open.
- Layers that stack, never close, or survive a reload: no `SbPopup`. The guide is a child of the shop and frees with it. Coop `_exit_tree` frees the shop, the wait layer, and the strip. `closed` is disconnected before a network close frees the shop, so leave is not sent twice.
- `tr()` missing, or a sentence glued from pieces: the new lines are in all 19 `i18n/tr/*.json` files. Title and LEAVE strip the star or the cross after `tr()`, and the catalogs include those marks, so the translation remains. The co-op clock is still spaces plus a number on the status line (`CoopShop.gd:294`, `:300`), the same shape as 8796069.
- Leaks: each connect is once per open and dies with the node. Shop `_process` only sets the fade's `visible` (the setter returns when the value is unchanged). The guide redraws one control while it is up, not the cards.

## Report

1. CONFIRMED: a second finger on BUY, LEAVE, X, or BACK TO SHOP runs the press the old Button ignored (`StarbaseShop.gd:527`, `SbKit.gd:447`).
2. CONFIRMED: a full item's picture and a too-expensive BUY still fire; money code returns before any spend (`StarbaseShop.gd:876`, `:981`).
3. SUSPECTED: card resize calls sidekick `get_tree()` and a typed Player cast with no freed check (`StarbaseShop.gd:645`, `:810`).
4. CONFIRMED: Android back and Escape do not leave; X and LEAVE still do (`StarbaseShop.gd:1108`, `CoopShop.gd:283`).
5. CONFIRMED: two quick cannot-afford taps can leave BUY shifted (`StarbaseShop.gd:1146`).

CONFIDENCE: medium
