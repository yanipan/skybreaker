# Skybreaker UI kit (foundation, 27/11/2026)

Files: `scripts/ui/SbTheme.gd` (tokens), `SbKit.gd` (builders), `SbPrefs.gd` (display prefs), `SbCoach.gd` (one-time guides). Gallery `scenes/tools/quality/KitGallery.tscn`, test `scenes/tools/KitTest.tscn`, pictures `docs/quality/kit/` (`scripts/tools/quality/kit_capture.sh`). No autoload: all `class_name` statics plus nodes the screen adds. Display only: the kit never reads or writes GameState, saves, money or random numbers.

## Tokens (`SbTheme`), the only place a colour or size is written

| Group | Values |
|---|---|
| Colour (one per role) | `BG` #0b1433, `PANEL` #1d2d63, `PRIMARY` #ffd23b, `SECONDARY` #3aa8ff, `DANGER` #ff4d5e, `MONEY` #ffae2b, `GOOD` #5fe08a, `WARNING` #ff8f3a, `TEXT` #ffffff, `MUTED` #a8b6e6, `OUTLINE` #070b1f |
| Type scale (canvas px) | `DISPLAY` 72, `TITLE` 56, `HEADING` 44, `BUTTON` 40, `BODY` 34, `SMALL` 30 (floor for anything a child reads) |
| Spacing | `SPACE_XS` 8, `SPACE_S` 16 (min gap between targets), `SPACE_M` 24 (min from a safe edge), `SPACE_L` 40, `SPACE_XL` 64 |
| Shape | `RADIUS` 24, `OUTLINE_W` 4, `TEXT_OUTLINE` 8, `LINE_SPACING` -12 |
| Touch | `MIN_TOUCH` 96x88, `ICON_BUTTON` 96x96 |
| Motion | `PRESS_SEC` 0.06, `RELEASE_SEC` 0.18, `PRESS_SQUASH` 0.92, `POP_SEC` 0.22, `LEAVE_SEC` 0.14, `STAGGER_SEC` 0.03 (list max 0.15), `COUNT_*` 0.25-0.6, `FLY_SEC` 0.5, `TOAST_SEC` 1.8 |
| Popup veil | `VEIL_SEE_THROUGH` 0.0 (nothing behind shows) |
| Medals | `MEDAL_GOLD` #ffd23b, `MEDAL_SILVER` #c6d0ef, `MEDAL_BRONZE` #cc722e, ribbons `MEDAL_RIBBON_GOLD` #3aa8ff, `MEDAL_RIBBON` #d94150; `RANK_MAX_SHOWN` 999 |
| Sound timing | `NEW_BEST_SOUND_SEC` 1.5 (NEW BEST! after its card's sting) |

Fonts: `body_font()` / `strong_font()` = Fredoka 600 / 700 for en es pt_BR fr de it nl id he (Fredoka has every letter, Hebrew included, and an upright zero). For pl, tr, vi, ru, ar, hi, th, ja, ko, zh_CN, zh_TW Fredoka lacks letters, so a word would mix Fredoka Bold with Noto Regular: those get their own Noto face, emboldened, with Fredoka and the Noto chain behind it. The Noto chain is copied from `Fonts.HEADLINE`, which the `Lang` autoload re-chains on every language change. `title_font()` = the heavy rounded face (`strong_font()`) for every title in every language (27/11 integration: kids misread the thin square Orbitron). Orbitron (`Fonts.HEADLINE`) stays only in the game logo, which is an image; `Player.gd` and `EnemySpawner.gd` (not kit files) still use it for in-run words.

## Builders (`SbKit`)

**Button** (kinds `primary` one per screen, `secondary`, `danger`, `quiet`): normal, hover, pressed (lip goes, text sinks), disabled, focus ring; squash 0.92 and spring back; second-finger taps; UI click through `AudioManager.play_sfx` only once `SbTheme.CLICK_SOUND_PATH` exists or `SbKit.click_stream` is set. No haptic call: AudioManager already ticks every BaseButton.
```gdscript
var play := SbKit.button(tr("NEW GAME"), "primary")
play.pressed.connect(_on_new_game)
box.add_child(play)
```
**Icon button** (`SbKit.GLYPHS`: `close`, `back`, `gear`, `pause`, `play`, `check`, `plus`, `minus`, `coin`, `heart`, `star`, `info`, `shield`, `flag`, `clock`, drawn, no font glyph):
```gdscript
var x := SbKit.icon_button("close", "CloseButton")
x.pressed.connect(_close)
header.add_child(x)
```
**Label / title** (fit `line`: shrink within the scale then wrap; `para`: wrap, shrink only if one word is too wide; never clips; `start` = right in he / ar):
```gdscript
col.add_child(SbKit.title(tr("GAME OVER")))
col.add_child(SbKit.label(tr("YOU KEEP $%d") % kept, SbTheme.BODY, SbTheme.TEXT, "center"))
SbKit.set_text(lbl, tr("RECONNECTING..."))   # change text later and refit
```
**Panel / card**:
```gdscript
var card := SbKit.card(tr("STRONGER SHIELD"))
SbKit.card_body(card).add_child(SbKit.label(tr(desc)))
grid.add_child(card)
```
**Popup** (veil hides and blocks everything behind, pop in / out, close by X, Android back, Escape; works while paused; the title is centred on the panel, an empty twin of the X balances it; sounds `open` / `close` / `back` inside the kit):
```gdscript
var p := SbKit.popup(overlay_layer, tr("PAUSED"))
p.body.add_child(SbKit.button(tr("RESUME"), "primary"))
p.closed.connect(func(how): _close_pause())
# opts: {"back": false} = Android back / Escape cannot close it; the press is used up and p.back_requested fires
#       {"silent": true} = no open / close sound (a card that plays its own sting: game over, victory)
var q := SbKit.popup(layer, tr("GAME OVER"), false, {"silent": true})
# swap screens without the veil fading out and in (one frame, old one emits closed("replace")):
var next := SbKit.popup_replace(old_popup, layer, tr("REPORT NAME"), false, {"back": false})
```
**Back**: one `SbKit.back_catcher()` per screen; back closes only the top popup, else `back_unhandled` fires for the screen's own action.
```gdscript
var back := SbKit.back_catcher()
back.back_unhandled.connect(_toggle_pause)
add_child(back)
```
**Toast**: `SbKit.toast(layer, tr("Offline: score saved, it will be sent when you're back online."), "warning")` (top of the safe area, one at a time, never takes taps).

**Counter** (counts to every new value, exact at the end, `fmt_int` grouping, width reserved so the row does not jump):
```gdscript
var funds := SbKit.counter(GameState.money, "money")
hud.add_child(funds)
funds.set_value(GameState.money)   # on EventBus.money_changed; the same value again is a no-op (no tween)
```
**Fly to counter** (icons arc into the target, target bumps, `on_land` once at first landing; with reduce-motion nothing flies and `on_land` runs at once):
```gdscript
SbKit.fly_to(coin_screen_pos, funds, "coin", 5, func(): funds.set_value(GameState.money))
```
**Purchase ceremony** (`SbCeremony`, shop feel pass 27/11; display only, never takes a tap, one kit tween so reduce-motion = end state at once, `on_pop` runs inside `start`): charge (glow + shake build), pop (white flash, damped bounce, ring; `big` adds a light burst, sparkles, a short dim of the rest of the screen around `spot`, and `reward`), then the gain chip "(icon) old > new +N" counts up and fades. Timing tokens `CER_*` (small: charge 150-450 ms, pop 450, settle to 770, chip gone at 2,120; big: dim 0-150 and 750-1,050, charge 300-600, pop 600, settle to 920, chip gone at 2,570). A new buy of the same item: `cancel()` the old one and carry its `gain_from`.
```gdscript
var c := SbCeremony.start(pic, icon_node, {"big": false, "color": SbTheme.GOOD, "spot": card, "chip_at": desc_label,
    "gain": {"from": 120, "to": 170, "icon": "torpedo"}, "on_pop": _on_pop.bind(kind)})
```
`SbCeremony.Aura` = the picture's level look (a frame of light 0-3 steps thick in a tier colour, sparkles at the top level), static.

**Badge / NEW dot**: `SbKit.badge(buy_button, "!")`, `SbKit.badge(tile, "3", SbTheme.SECONDARY)`, `SbKit.new_dot(tile)`; free the returned node to remove it. It sits ABOVE the top-right corner (reaches 10 px onto the host), so it never covers the host's text. On a plain control it is an ordinary child, so a scroll list clips it with its row; on a Container host it is top-level, follows the corner and hides when any part of it would leave the list's clip rect.

**Text field**: `SbKit.text_field(tr("Your pilot name"), 16)` (inset well, blue rim, yellow focus rim and caret, HEADING, never translated, phone keyboard on).

**Scroll list** (drag anywhere, buttons included, scrolls; a drag past 14 px is never a tap):
```gdscript
var list := SbKit.scroll_list(rows_vbox, max_h)      # as tall as the rows, never taller than max_h
b.pressed.connect(func(): if not list.blocked(): pick())
list.long_press_ms = 600                              # rows that are not buttons:
list.tapped.connect(_on_row_tap)                      # still and < tap_ms (400)
list.long_pressed.connect(_on_row_hold)
```
Only the list of the top popup reacts. `wheel_step` > 0 scrolls by the mouse wheel when the rows ignore the mouse.

**Rank**: `SbKit.fmt_rank(n)` = "#1" to "#999", then "999+"; `SbKit.medal_color(rank)` for 1 to 3.

**Sound** (`docs/AUDIO_PASS.md`): kit buttons click by themselves. A screen asks `SbKit.ui_sound(&"toggle_on")` (not `AudioManager.ui`) for an answer to a tap: a click from the same frame is then skipped, so one tap is heard once. `SbKit.event_sound(name)` for moments; `SbKit.sound_log` lists what was asked (tests). A counter with `tick_sound = true` ticks `count_tick` while it rolls (one per 70 ms at most).

**Arrive**: `SbKit.arrive([title, row1, row2, row3])` (stagger, whole list in 0.15 s, never blocks input); `SbKit.pop_in(node)`, `SbKit.bump(node)`, `SbKit.wiggle(node)` (cannot afford).

**Safe area**: `SbKit.safe_insets(get_viewport())` gives `{top, bottom, left, right}` in canvas px (same maths as `MobileControls.safe_rect_canvas`); `SbKit.safe_rect(vp)`; `SbKit.safe_frame()` = full-screen MarginContainer with insets + 24, re-applied on resize. `SbKit.fake_insets` fakes a device (gallery, tests).

**Text fit for any control**: `SbKit.fit_text(existing_label, SbTheme.TITLE, "line")`; `SbKit.overflow_reason(control)` returns "" or why text is clipped (use it in screen tests).

**Motion**: every animation goes through `SbKit.tween(node)` (dies with the node, ignores hit-stop time scale, returns null with reduce-motion) and `SbKit.motion_scale()` (0 when `SbPrefs.reduce_motion()`).

**Prefs** (`user://ui_prefs.cfg`, atomic, corrupt-safe, unknown keys kept): `SbPrefs.reduce_motion()` / `set_reduce_motion`, `tips_on()` / `set_tips_on`, `is_seen` / `mark_seen` / `reset_seen`, `get_value` / `set_value`.

**Coach** (one at a time, max 2 new per session, not while paused / in a cutscene / under a popup, closed by the action or a tap, remembered, Tips switch, plays `coach_show`):
```gdscript
SbCoach.offer_later(self, "shop_buy", tr("TAP BUY TO UPGRADE YOUR SHIP"), buy_btn, {"action": buy_btn.pressed})
# opts "while_paused": true (a screen that holds the pause, the shop); "budget": false (a guide the game needs,
# the fire guide: shows past the limit and never counts toward it)
```
A cutscene root should `add_to_group(SbCoach.CUTSCENE_GROUP)` (scripts named `Cutscene.gd` are also recognised).

## Rules for screens

- Build every control with the kit. Never write a `Color(...)`, a font size, a margin, a radius or a duration in a screen: take it from `SbTheme`. A new need = a new token, not a local constant.
- Text is translated at the call site (`tr()`); kit labels do not translate again. One key per sentence; numbers through `SbKit.fmt_int`.
- Overlays: `SbKit.popup` on a `CanvasLayer` (process mode always). Never hand-build a dim ColorRect.
- Put each screen's content in `SbKit.safe_frame()`; HUD rows read `SbKit.safe_insets`.
- Name buttons tests need (`name = "ResumeButton"`); tests find nodes by name, never by English text, and press them with real events (`KitTest` helpers).
- Never add a per-button haptic. Never call `Engine.time_scale`. Never let a kit call decide money, score, drops or a save: handlers stay in the screen.
- Set kit statics (`SbKit.motion_override`, `fake_insets`, `click_stream`, `SbPrefs.file_path`) freely, but never call `SbPrefs.reload()` / `SbKit.reload()`: the class name is the script resource, so that reaches the native `Script.reload()` and resets every static (it is `SbPrefs.reread()`).
- Project settings the kit needs but could not set in this pass: `application/config/quit_on_go_back=false` (else Android quits before back reaches the catcher).

## Migration notes per screen (order from `docs/quality/audits/ui_code_review.md` section 1, least risky first)

0. Before any screen: fix the pause button's double input (`MobileControls`, review row 7: filter `DEVICE_ID_EMULATION`), set `quit_on_go_back=false`, and give `Juice.effects_scale` / the 14 direct shakes the same reduce-motion source (`SbPrefs.reduce_motion()`; shakes scale to 25%, flashes become a tint).
1. **Boot.gd**: swap `COL_*` and inline Labels for tokens / `SbKit.label`; no buttons, no state.
2. **Cutscene.gd** (visuals only): SKIP = `SbKit.button(tr("SKIP"), "quiet")` inside `safe_frame` (review row 9: inset 24); caption = `SbKit.label(..., "para")` anchored to the safe bottom (German needs 5 lines, row 20). Keep `_is_tap`, `_on_tap_catcher_input`, `_on_skip_input`, `_finish`. Join `SbCoach.CUTSCENE_GROUP`. Tests: `CutsceneTapTest`, `CutsceneVideoShot`.
3. **OnlineUI.gd + CoopLobbyUI.gd**: replace the four helpers `_open/_label/_button/_row` with `popup` / `label` / `button`; keep every `Online.*` / `Net.*` call and the `_gen` guards. Leaderboard rows: tap needs < 14 px movement and < 400 ms (row 3); the list scrolls from `_input` like the shop (a kit `scroll_list` is the next builder to add). LineEdit still default theme: style it from tokens.
4. **StartScreen.gd**: `_make_button` / `_btn_style` / `_panel_style` / `COL_*` go; NEW GAME is the one primary, CO-OP / LEADERBOARD / SETTINGS secondary or quiet, EXIT danger; hide disabled CONTINUE (art review 12); hide the start widgets under overlays (art review 4: the veil now does it). Settings rows 86 -> 88, language rows 76 -> 88 with 16 px gaps, language list drag-scroll (row 4). Settings gets REDUCE MOTION and TIPS switches (both `SbPrefs`, not settings.cfg). Keep `_on_new_game`, `start_challenge`, `_prepare_new_run`, `_on_continue` and the settings handlers unchanged; fix `start_challenge` (row 1) in a separate logic change, not in the restyle.
5. **Main.gd overlays** (pause, countdown, game over, victory, co-op result): five hand-built CanvasLayers become `SbKit.popup`; `_make_pause_button` goes (stock grey theme, art review 2). Keep button texts and handler names (`PauseMenuRunner` finds "MAIN MENU" / "RESUME" by text until tests move to names). Game over / victory numbers via `counter` + `fly_to` (veteran bonus). Remove the debug line (row 11) and the YOU KEEP overlap (art review 6, VBox now). Pause ownership stays in Main (`_open_pause` saves; do not let the popup pause or save).
6. **Main HUD**: move into one CanvasLayer outside the camera shake (row 5); money / score / best = `counter` right-anchored with `fmt_int` (row 14); logo to `safe_insets.top + 8` (row 6).
7. **CoopShop.gd**: strip and wait screen to `panel` / `label` / `button`; partner line item names translated (row 12). Keep `_on_opened`, `_on_closed`, `_leave`, `_back_to_shop`.
8. **StarbaseShop.gd** last, after splitting the view from `_on_buy` / `_apply_purchase` / pricing; keep `_buy_blocked` + `_input` scroll guard. BUY 56 -> 88, close X 56 -> `icon_button("close")` (also fixes the missing U+2715, row 13), LEAVE 76 -> 88; item names wrap to two lines at `SMALL` instead of shrinking to 11 px (row 16); cannot afford = `wiggle` on the price + `toast`. Tests: `ShopScrollTest`, `ShopExitTest`, `ShopShot`.
9. **MobileControls / wheel / joystick**: do not move onto kit buttons; share only colour tokens and `safe_insets`.

## Integration pass (27/11)

Kit requests from the four screen agents, now in the kit: badge above the corner + scroll clipping, centred popup titles, heavy rounded titles, `SbCounter.set_value` no-op on the same value (Main's `_set_counter` removed), `text_field` (OnlineUI) and `scroll_list` (StartScreen's `DragScroll` and OnlineUI's row input removed; the shop's scroll guard is untouched), coach `while_paused` (the shop's `_ShopCoach` removed) and `budget` (Main's `session_new` juggling removed), popup `back` / `silent`, `popup_replace` (OnlineUI's veil workaround removed), icons shield / flag / clock / minus (OnlineUI's `FlagGlyph` removed), medal tokens, rank rule. KitTest checks each with real input. Sound wiring per `docs/AUDIO_PASS.md`; MUSIC / SOUND 5-step rows in SETTINGS; limiter on Master (`AudioManager.ensure_buses`).

## Art pass (27/11)

- **Painted icons**: `draw_glyph` (so `icon`, counters, `fly_to`, icon buttons) draws `SbTheme.ICON_DIR/<kind>.png` for `SbKit.PAINTED` (coin, heart, star, shield, torpedo, repair) when the icon is at least `SbTheme.PAINTED_MIN_PX` (24) across, else the drawn shape. One coin look in the HUD, shop and cards. The star is the pale blue painted star (art bible: never reads as the coin). `SbKit.painted_on = false` forces the drawn shapes. The kit's own icon nodes sample with mipmaps (the icon `.import` files generate them).
- **Portrait**: `SbKit.portrait(mood, px)` = Kai's bust in a round frame (`neutral`, `happy`, `sad`, `surprised`; unknown = neutral; null without the files), pops in. Sizes `SbTheme.PORTRAIT_CARD` (128) and `PORTRAIT_SMALL` (88); a card portrait stays under about 22% of the card.
- Tokens: `ART_BACKING` (text backing on art), `KEYART_DRIFT_SEC` / `KEYART_DRIFT` (start art's slow zoom, off with reduce motion), `PORTRAIT_BG`, `KAI_PORTRAIT_PATH`.

## Not verified yet

Real device safe areas (only faked insets), Android back on a phone, the click sound (no file yet), the look of emboldened Noto in ar / hi / th / ko / zh (only ja, he, de, en were captured), and screen-reader names.
