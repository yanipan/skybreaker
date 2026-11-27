# Skybreaker UI / art / audio inventory (baseline, 27/11/2026)

Read-only count of the current working tree on branch `quality-pass` (uncommitted changes included). Facts and counts only, no advice.

Conventions used in every table:

- Canvas is 816 x 1452 (`project.godot`, stretch `canvas_items`, aspect `expand`). Sizes that the code computes from the viewport were evaluated at 816 x 1452. On a taller phone the height grows, so clamped values (most of them) stay the same.
- `F` below means the UI code set: `scripts/*.gd scripts/net/*.gd scripts/autoloads/*.gd`. In zsh: `F=(scripts/*.gd scripts/net/*.gd scripts/autoloads/*.gd)`.
- No `.tscn` holds UI: `grep -h "^\[node" scenes/main/*.tscn` gives three root nodes only (Boot, StartScreen, Main), and there is no theme `.tres`. Project default font: `theme/custom_font="res://assets/fonts/Rajdhani-Medium.ttf"` (Godot default size 16; every Label/Button in code overrides the size, checked with a scan for `X.new()` without a matching `X.add_theme_font_size_override`: 0 found).
- "Rajdhani" = project default font (no override). "Orbitron" = `Fonts.HEADLINE` or `Fonts.SUBHEAD` (same file).
- Helper scripts used for counting live in the session scratchpad, not in the repo; the equivalent grep is given per table.

---

## 1. Buttons

Command: `grep -n "Button.new\|StyleBoxFlat.new\|func _make_button\|func _make_pause_button\|func _button\|func _style_shop_button\|func _make_circle_button\|func _make_skip_button" $F`, then each factory read by hand. Call sites: `grep -v 'func ' <file> | grep -o '_make_button(' | wc -l` (and the same for `[^_a-z]_button(`).

### 1a. Distinct button looks

| # | Look (factory) | StyleBox | Font / size | States defined | Size at 816x1452 (canvas px) | Screens | Call sites |
|---|---|---|---|---|---|---|---|
| A | `StartScreen._make_button` (StartScreen.gd:369) | StyleBoxFlat from one colour: bg = colour x0.25, alpha 0.53 normal / 0.67 hover / 0.81 pressed; border 3 px in the colour; radius 14; shadow 8 (colour, a 0.45); content margin 18 L/R, 8 T/B; font outline 5 black; font colour = colour, hover/pressed font white | Orbitron, size passed in (36 / 25 / 30 / 33) | normal, hover, pressed, disabled (grey 0.5,0.5,0.55 at 0.45), focus (= hover) | main: 630.6 x 92; LEADERBOARD / SETTINGS 304.3 x 62.6; CO-OP 377.3 x 92 + EXIT 231.3 x 92 (or CO-OP 630.6 wide where the app cannot quit); settings 701.8 x 86; online/co-op 701.8 x 80 (or 345 x 80 in two-button rows) | Start, Settings, Language, Leaderboard, Name prompt, Challenge code, Last run, Report, Co-op lobby (all screens) | 49 (StartScreen 14, OnlineUI direct 2, OnlineUI `_button` 15, CoopLobbyUI `_button` 18) |
| A2 | A with `Fonts.BODY` override (StartScreen.gd:603) | same as A | Rajdhani 30 | same as A | 701.8 x 76 | Language picker list (21 rows from one call) | 1 (in a loop) |
| B | `Main._make_pause_button` (Main.gd:1483) | none: Godot default theme button | Rajdhani 36, font colour passed in, hover white, no outline | default theme states | 460 x 92 | Pause, Game over, Victory | 6 (Main.gd:1452, 1457, 1463, 1606, 1675, 1680) |
| C | Co-op result CONTINUE (Main.gd:414) | StyleBoxFlat bg (0.10,0.22,0.28) a 0.75 normal / 0.95 others; border 3 cyan (0.55,0.95,1.0); radius 8; no margins set | Orbitron 32, cyan, outline 5 | normal, hover, pressed, focus (no disabled) | 701.8 x 88 | Co-op result | 1 |
| D | `StarbaseShop._style_shop_button` (StarbaseShop.gd:50) | StyleBoxFlat bg (0.06,0.14,0.22) a 0.92; border 2 (0.40,0.85,1.0,0.85); radius 8; margins 14 L/R, 8 T/B | Orbitron 22, font (0.90,0.98,1.0) | normal, hover, pressed, disabled, focus (focus bg transparent) | 339.6 x 56 | Shop (BUY / MAXED / HIRED / 100% / $n) | 1 call in `_add_item`, 11 buttons |
| E | Shop close "✕" (StarbaseShop.gd:321) | none: default theme | Rajdhani 32, red (1.0,0.55,0.55) | default | 56 x 56 | Shop | 1 |
| F | Shop "✕ LEAVE STARBASE" (StarbaseShop.gd:468) | none: default theme | Rajdhani 28, (1.0,0.95,0.55) | default | 360 x 76 | Shop | 1 |
| G | Co-op shop BACK TO SHOP (CoopShop.gd:221) | none: default theme | Orbitron 28, default font colour | default | 360 x 84 | Co-op shop wait screen | 1 |
| H | Shop item icon `TextureButton` (StarbaseShop.gd:504) | none (1024x1024 PNG, keep aspect centred) | n/a | normal only; disabled shown by `modulate` (0.45,0.45,0.5,0.7) | 339.6 x 210 | Shop | 1 call, 11 buttons |
| I | `MobileControls._make_circle_button` (Control + `_draw` in MobileControlsButton.gd) | drawn: panel circle (0.04,0.08,0.14,0.55), 5-ring halo, ring 4 px + inner ring 2 px, shine arc; red-dim ring when not ready | TORP: Rajdhani 27 gold; count Rajdhani 43 white | ready / not ready (drawn), no pressed state | Pause: 94.4 diameter; Torpedo: 136.9 diameter (tap pad 1.45x = 198.5) | In play (mobile) | 3 (torpedo, pause, 3 hidden weapon buttons from one loop) |
| J | `MobileFireWheel` (Control + `_draw`) | drawn wedges, ring 2 px (4 px when held/selected), glow while held | Orbitron 35 letter, 16 level | idle / selected / held / flash (drawn) | radius 118 (236 diameter), hit radius x1.25 | In play (mobile) | 1 |
| K | Cutscene SKIP (Cutscene.gd:215) | ColorRect (0,0,0,0.45), no border, radius 0 | Rajdhani 39 cyan, outline 3 | none | 179.5 x 79.9 | Cutscenes | 1 |
| L | `LineEdit` (OnlineUI.gd:107) | none: default theme | Rajdhani 36 | default | 701.8 x 80 | Name prompt, Challenge code, Join with code | 1 factory |

Total distinct tappable looks: **13** (A, A2, B, C, D, E, F, G, H, I, J, K, L). Of these, **5 use the untouched Godot default theme** (B, E, F, G, L). Look A alone comes in 5 colours: green (0.55,1,0.65), cyan (0.55,0.95,1), gold (1,0.85,0.40), red (1,0.55,0.55 on Start; 1,0.45,0.45 in OnlineUI / CoopLobbyUI), violet (0.80,0.62,1.0).

Same word, different look: "MAIN MENU" (B), "BACK" (A, cyan or red depending on screen: cyan in OnlineUI, red in CoopLobbyUI menus), "CONTINUE" (A on Start, B on Victory, C on Co-op result), "CANCEL" (A cyan in OnlineUI, A red in CoopLobbyUI).

### 1b. Press feedback per button

Command: `grep -n "create_tween\|_pop(\|haptic\|play_sfx\|play_pickup" $F`; plus `AudioManager._on_node_added_for_haptics` (AudioManager.gd, connects `haptic_tick` to every `BaseButton.pressed`).

| Look | Press animation | Sound | Haptic |
|---|---|---|---|
| A, A2, C, D | stylebox swap only (pressed style) | none | tick (12 ms, 0.35), automatic |
| B, E, F, G, L | default theme pressed style only | none | tick, automatic (L: none, not a BaseButton) |
| H shop icon | scale bounce 1.25 then 1.0 (0.10 s + 0.18 s, BACK/OUT) only after a successful purchase | shop_buy.wav on purchase only (StarbaseShop.gd:783) | tick |
| I torpedo | `_pop` scale 1.18 (0.07 s) then 1.0 (0.12 s), linear | torpedofire.mp3 via Player (fire, not tap) | medium (MobileControls.gd:437) |
| I pause | `_pop` same | none | light (MobileControls.gd:663) |
| J fire wheel | drawn flash and glow | weapon_change.wav (Player.gd:1311, rate limited) | light (MobileControls.gd:593 and Player.gd:1313) |
| K SKIP | none | none | light (Cutscene.gd:390) |

Buttons with no sound on tap: all 13 looks (no UI tap sound exists in `assets/audio`). Buttons with a press animation beyond a style swap: 3 (torpedo, pause, shop icon on purchase).

### 1c. Touch targets under 88 x 88 canvas px

| Control | Size | Short side | Where |
|---|---|---|---|
| Shop close ✕ | 56 x 56 | 56 | StarbaseShop.gd:326 |
| Shop BUY | 339.6 x 56 | 56 | StarbaseShop.gd:557 |
| LEADERBOARD / SETTINGS | 304.3 x 62.6 | 62.6 | StartScreen.gd:260, 266 |
| Language picker rows + BACK | 701.8 x 76 | 76 | StartScreen.gd:579 |
| Shop LEAVE | 360 x 76 | 76 | StarbaseShop.gd:474 |
| Cutscene SKIP | 179.5 x 79.9 | 79.9 | Cutscene.gd:218 |
| All OnlineUI / CoopLobbyUI buttons (34 call sites) and LineEdit | 701.8 (or 345) x 80 | 80 | OnlineUI.gd:65 `_btn_h()` = clamp(vh*0.06, 50, 80) |
| Co-op BACK TO SHOP | 360 x 84 | 84 | CoopShop.gd:226 |
| Settings rows (6) | 701.8 x 86 | 86 | StartScreen.gd:513 |
| Leaderboard name rows (tap to report) | one text line at 28 px, no minimum height (about 36 px, estimated) | about 36 | OnlineUI.gd:184 |

At or above 88: Start main buttons (92), Pause / Game over / Victory (92), Co-op CONTINUE (88), Pause circle (94.4), Torpedo (136.9), Fire wheel (236), shop icons (210).

---

## 2. Text sizes

Command: `grep -n "font_size\|draw_string" $F`, each dynamic expression evaluated at 816 x 1452, helper call sites resolved with `grep -n "_alert_label(\|_coop_result_label(\|popup(\|_label(\|_fit_banner(" $F`. One row per text element (a loop or a shared helper counts once per call site with its own size).

**98 text elements, 39 distinct sizes** (14 to 180 px). Font split: Rajdhani 55, Orbitron 42, Fredoka 1.

### 2a. Count per size

| Size | Count | Size | Count | Size | Count |
|---|---|---|---|---|---|
| 14 | 1 | 27 | 3 | 42 | 1 |
| 15 | 1 | 28 | 10 | 43 | 1 |
| 16 | 2 | 30 | 11 | 44 | 2 |
| 18 | 4 | 31 | 1 | 45 | 1 |
| 19 (shrinks to 11) | 1 | 32 | 4 | 48 | 3 |
| 20 | 3 | 33 | 3 | 53 | 1 |
| 21 | 2 | 34 | 1 | 54, 56, 58, 60, 64 | 1 each |
| 22 | 6 | 35 | 1 | 72 | 3 |
| 24 | 6 | 36 | 6 | 80, 81, 106, 180 | 1 each |
| 25 | 1 | 38 | 1 | | |
| 26 | 4 | 39 | 2 | | |
| | | 40 | 3 | | |

### 2b. Sizes per screen

| Screen | Sizes in use | Distinct |
|---|---|---|
| Boot loader / splash | 24, 28, 40, 81, 106 | 5 |
| Start | 24, 25, 28, 36 | 4 |
| Settings | 21, 30, 48 | 3 |
| Language picker | 30 | 1 |
| Leaderboard / name / challenge / last run (OnlineUI) | 22, 27, 28, 30, 31, 33, 36, 45, 48, 54 | 10 |
| Co-op lobby | 22, 27, 30, 33, 36, 39 (+ 33, 45 shared from OnlineUI) | 6 |
| HUD | 14, 18, 20, 21, 28 | 5 |
| Touch controls | 16, 27, 35, 43 | 4 |
| In play overlays and popups | 18, 22, 24, 28, 30, 32, 34, 35, 36, 38, 40, 44, 45, 48, 56, 60, 72, 180 | 18 |
| Pause | 20, 36, 72 | 3 |
| Game over | 26, 36, 40, 72 | 4 |
| Victory | 24, 26, 30, 36, 42, 80 | 6 |
| Shop | 15, 18, 19 (to 11), 22, 24, 26, 28, 32 | 8 |
| Co-op play / result / shop | 16, 18, 20, 26, 28, 30, 32, 36, 40, 58, 64 | 11 |
| Cutscene | 39, 53 | 2 |

Same role, different size: screen titles 45 (OnlineUI), 48 (Settings), 72 (Pause, Game over), 80 (Victory), 32 (Shop); button text 22, 25, 28, 30, 32, 33, 36; money 28 (HUD), 24 (shop); score 28 (HUD), 40 (Game over), 42 (Victory), 48 (Last run).

### 2c. Text under 30 px (44 elements)

| Size | File:line | Text | Screen |
|---|---|---|---|
| 14 | WeaponMeters.gd:126 | weapon level number under each meter | HUD |
| 15 | StarbaseShop.gd:544 | item description ("Restore the ship to full health." etc., 11 items) | Shop |
| 16 | MobileFireWheel.gd:172 | "L%d" weapon level in each wedge | Controls |
| 16 | net/PartnerShip.gd:67 | partner pilot name over the partner ship | Co-op |
| 18 | Main.gd:683 | "BEAT %s  %d" (friend challenge target) | HUD |
| 18 | Boss.gd:536 | boss name on the HP bar | In play |
| 18 | StarbaseShop.gd:402 | trader speech bubble (all trader lines) | Shop |
| 18 | net/RevivePod.gd:40 | "RESCUE %s" | Co-op |
| 19, down to 11 | StarbaseShop.gd:528, 757 | item name + "[LVL n/m]" (shrinks to fit the card) | Shop |
| 20 | Main.gd:672 | high score under the score | HUD |
| 20 | Main.gd:1475 | physics diag line "phys ... stalls ... ship n/n" | Pause |
| 20 | net/CoopShop.gd:198 | "%s: READY" / "%s: SHOPPING" partner strip | Co-op shop |
| 21 | StartScreen.gd:554 | "Anonymous play stats help balance the game. No name, no account, no ads. ID %s" | Settings |
| 21 | Player.gd:608 | P / B / M weapon marker beside the ship (30 while flashing) | HUD |
| 22 | StarbaseShop.gd:556 | "BUY  $%d" / "$%d" / "MAXED" / "HIRED" / "100%" | Shop |
| 22 | OnlineUI.gd:139 | "Tap a name to report it." | Leaderboard |
| 22 | net/CoopLobbyUI.gd:155 | "SKYBREAKER CO-OP" (QR card caption) | Co-op lobby |
| 22 | autoloads/Juice.gd:242 | "+%d" coin value under 30 | In play |
| 22 | Starbase.gd:63 | "★ SHOP (dash) TOUCH TO ENTER ★" | In play |
| 22 | Starbase.gd:147 | "SAFE TRAVELS" | In play |
| 24 | Boot.gd:154 | "DEEP SPACE CALL SIGN" | Boot loader |
| 24 | StartScreen.gd:291 | "★ BEST RUN  %d ★" | Start |
| 24 | StarbaseShop.gd:334 | "$" funds | Shop |
| 24 | ScorePopup.gd:79 | "+%d" score, reward under 25 | In play |
| 24 | autoloads/Juice.gd:237 | "REPAIR", "+1 TORPEDO" | In play |
| 24 | Main.gd:1588 | "HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT." | Victory |
| 25 | StartScreen.gd:260, 266 | "LEADERBOARD", "SETTINGS" | Start |
| 26 | Main.gd:1662 | "SECTOR %d REACHED" / "YOU KEEP $%d (HALF YOUR FUNDS)" | Game over |
| 26 | Main.gd:1587 | "VETERAN BONUS: $%d FOR YOUR NEXT RUN" | Victory |
| 26 | StarbaseShop.gd:458 | "PURCHASED!" message line | Shop |
| 26 | Main.gd:284 | "YOUR PARTNER CAN RESCUE YOU / YOU RETURN IN THE NEXT SECTOR" | Co-op |
| 27 | MobileControls.gd:392 | "TORP" | Controls |
| 27 | OnlineUI.gd:220 | "We review every report. Names reported by several players are removed automatically." | Report |
| 27 | net/CoopLobbyUI.gd:159 | "Your friend scans this with the phone camera, or opens CO-OP > JOIN WITH CODE and types the code." | Co-op lobby |
| 28 | Boot.gd:182 | "loading" | Boot loader |
| 28 | StartScreen.gd:180 | "%d SECTORS  ·  ONE SHIP  ·  BREAK THE SKY" | Start |
| 28 | Main.gd:640 | "$" money | HUD |
| 28 | Main.gd:662 | score | HUD |
| 28 | OnlineUI.gd:210 | leaderboard rows (#rank, name, score, S#) | Leaderboard |
| 28 | autoloads/Juice.gd:245, 250 | "POWER UP!", "FULL REPAIR!" | In play |
| 28 | StarbaseShop.gd:470 | "✕  LEAVE STARBASE" | Shop |
| 28 | Main.gd:358 | "PARTNER RECONNECTING...", "PARTNER LEFT THE RUN" | Co-op |
| 28 | Main.gd:401 | "SECTOR %d REACHED" | Co-op result |
| 28 | net/CoopShop.gd:225 | "BACK TO SHOP" | Co-op shop |

---

## 3. Fonts

Command: `cat scripts/autoloads/Fonts.gd`; `grep -n "custom_font" project.godot`; `grep -rno "Fonts\.\(HEADLINE\|SUBHEAD\|BODY\)" $F | awk -F: '{print $3}' | sort | uniq -c`; font tables read with fontTools.

| File | Family / weight in file | How it is used | Where |
|---|---|---|---|
| assets/fonts/Rajdhani-Medium.ttf | Rajdhani Medium (500), static, 1100 glyphs | project default (`[gui] theme/custom_font`) + `Fonts.BODY` | every Label/Button without a font override (55 of 98 text elements); `Fonts.BODY` explicitly 2x (Main.gd death subtitle, StartScreen language list) + WeaponMeters draw_string |
| assets/fonts/Orbitron.ttf | Orbitron, variable wght 400-900, default 400 | `Fonts.HEADLINE` and `Fonts.SUBHEAD` (same file, no weight set, so both render at 400) | 31 `Fonts.HEADLINE` + 3 `Fonts.SUBHEAD` references, plus `_headline()` in StarbaseShop (7 uses); 42 of 98 text elements |
| assets/fonts/Fredoka.ttf | Fredoka variable wght 300-700, wdth 75-125, default Light 300 | `Boot._make_brand_font()` FontVariation at wght 700 | Boot splash "SHIMONSTER" wordmark only; also in `Lang.GAME_FONTS` |
| assets/fonts/noto/NotoSans.ttf, NotoSansArabic, NotoSansHebrew, NotoSansThai, NotoSansDevanagari | trimmed subsets, OS/2 weight class 600 | fallbacks appended to all three game fonts (`Lang._install_fonts`) | all non-Latin text |
| assets/fonts/noto/NotoSansJP / KR / SC / TC | trimmed subsets, weight class 600 | CJK fallback; the current language's CJK font goes first | ja, ko, zh_CN, zh_TW |

Families loaded: 3 game families + 9 Noto fallback files = 12 TTF files. Weights actually rendered: Rajdhani 500, Orbitron 400, Fredoka 700, Noto 600. The comment in Fonts.gd says HEADLINE / SUBHEAD differ by "visual convention" only: same file, same weight. The shop BUY / item names / title use Orbitron, the shop close / LEAVE / description use Rajdhani; Pause title and buttons use Rajdhani while Game over title uses Orbitron.

---

## 4. Colours

Command: Python regex over the 21 UI files `StartScreen, Main, StarbaseShop, Starbase, OnlineUI, CoopLobbyUI, CoopShop, Cutscene, MobileControls, MobileControlsButton, MobileControlsPad, MobileControlsRing, MobileFireWheel, MobileJoystick, WeaponMeters, Boot, Juice, ScorePopup, RevivePod, PartnerShip, EscortMarker`: pattern `Color\(\s*num\s*,\s*num\s*,\s*num\s*(,\s*num)?\)`; families by HSV (value < 0.25 = dark, saturation < 0.15 = white/grey, then hue bands); clusters = greedy, every channel within +-0.05. No `Color.html` / hex strings exist in UI code (`grep -c "Color.html" $F` = 0).

Totals: **192 numeric Color literals, 86 distinct RGB, 111 distinct RGBA**; plus `Color.BLACK` x36, `Color.WHITE` x16.

| Family | Uses | Distinct RGB | Clusters (+-0.05) | Most used |
|---|---|---|---|---|
| Cyan / blue | 46 | 19 | 13 | (0.55,0.95,1.0) x18; (0.65,0.95,1.0) x7; (0.78,0.80,0.92) x4 |
| Gold / yellow / orange | 31 | 19 | 12 | (1.0,0.85,0.40) x11; (1.0,0.95,0.55) x2; (1.0,0.85,0.10) x2 |
| Near black / dark panel | 42 | 17 | 3 | (0,0,0) x22; (0.01,0.02,0.05) x4 |
| White / grey | 39 | 12 | 8 | (1,1,1) x25; (0.9,0.95,1.0) x2 |
| Green | 15 | 7 | 5 | (0.55,1.0,0.65) x8; (0.6,1.0,0.7) x2 |
| Red / pink | 12 | 6 | 5 | (1.0,0.45,0.45) x3; (1.0,0.55,0.55) x3; (1.0,0.30,0.25) x3 |
| Violet / magenta | 7 | 6 | 5 | (0.80,0.62,1.0) x2 |

Named palette constants are redefined per file (`grep -n "const COL_" $F`): `COL_CYAN` in 5 files (all 0.55,0.95,1.0), `COL_GOLD` in 4 files (all 1.0,0.85,0.40), `COL_GREEN` 2 files, `COL_RED` 3 files with **two different values** (StartScreen 1.0,0.55,0.55; OnlineUI and MobileControls 1.0,0.45,0.45), `COL_MUTED` 2 files (0.78,0.80,0.92 at a 0.9 vs 0.85), violet 2 files (0.80,0.62,1.0 vs Boot lavender 0.78,0.62,1.0).

### 4a. Same role, different colour

| Role | Variants | Values (file) |
|---|---|---|
| Full-screen dim / panel background | 11 | (0.04,0.06,0.12,0.78) Start panel; (0.01,0.02,0.05,0.96) Settings and OnlineUI; (0.01,0.02,0.05,0.98) Language; (0.01,0.02,0.05,0.82) Co-op result; (0.02,0.03,0.08,0.94) Victory; (0,0,0,0.72) Pause, Game over, Co-op wait; (0,0,0,0.94) Shop root; (0,0,0,0.45) Countdown; Shop panel = default theme Panel (no colour set); (0.03,0.06,0.12,0.85) shop banner; (0.02,0.05,0.10,0.85) co-op strip |
| Card / bubble / control fill | 5 | (0.06,0.14,0.22,0.92) shop button; (0.04,0.10,0.18,0.92) bubble; (0.10,0.22,0.28,0.75) co-op CONTINUE; (0.04,0.08,0.14,0.55) touch buttons; colour x0.25 at 0.53 menu buttons |
| Primary / confirm button | 4 | green (0.55,1.0,0.65) look A and B; cyan-fill C; dark cyan D; default grey B/E/F/G |
| Cyan accent | 7 | (0.55,0.95,1.0); (0.65,0.95,1.0) pause/warp/co-op; (0.70,0.95,1.0); (0.40,0.85,1.0,0.85) shop border; (0.30,0.75,0.95) shop pressed; (0.70,1.0,1.0) shop focus; (0.45/0.50,0.90,1.0) wheel / partner |
| Money / gold | 6 | (1.0,0.85,0.10) HUD money and shop funds; (1.0,0.85,0.40) gold UI; (1.0,0.86,0.30) coin popup; (1.0,0.85,0.30) JACKPOT / DESTROYED; (1.0,0.95,0.40) shop message; (1.0,0.82,0.29) scan frame |
| Warning / danger red | 5 | (1.0,0.30,0.25) GAME OVER, SHIP DOWN; (1.0,0.35,0.40); (1.0,0.45,0.45) and (1.0,0.55,0.55) red buttons; (1.0,0.42,0.36) wheel; RED ALERT band (0.25,0,0,0.72) |
| Muted body text | 5 | (0.78,0.80,0.92,0.85/0.9); (0.80,0.82,0.95); (0.75,0.85,0.95) shop desc; (0.85,0.92,1.0) game over info; (0.9,0.93,1.0) leaderboard rows |

---

## 5. Spacing and shape

Command: `grep -n "set_corner_radius_all\|corner_radius_\w* *=\|shadow_size\|set_border_width_all\|border_width_left\|content_margin\w* *=\|set_content_margin_all" $F`; `grep -n "add_theme_constant_override(\"\(separation\|h_separation\|v_separation\)\"" $F`; `grep -ho "add_theme_constant_override(\"outline_size\", [^)]*)" $F | sort | uniq -c`.

| Property | Values in use (count of style/site) |
|---|---|
| Corner radius | 18 (Start panel, 1); 14 (menu buttons look A x5 states, shop bubble); 8 (shop buttons x5 states, co-op CONTINUE x4 states); 22 (QR card, `side*0.06`); 0 (SKIP, every ColorRect panel and dim); default theme radius (B, E, F, G, L, shop Panel); circles (touch controls). **5 explicit radii + default theme + circles** |
| Border width | 3 (Start panel, look A, look C); 2 (look D, bubble); 8 (QR card); none (SKIP, ColorRect panels); drawn rings 4 / 2 / 2.5 (touch controls, ship marker) |
| Shadow | 12 (Start panel), 8 (look A), 6 (bubble), none elsewhere |
| Content margins (L/R, T/B) | 18 / 8 (look A); 14 / 8 (look D); 14 / 10 (bubble); 11 all (QR card); none set on C |
| Container separation | 18 (OnlineUI column, clamp(vh*0.014, 8, 18)); 12 (OnlineUI rows and actions, 2); 16 h / 18 v (shop grid); 6 (shop card); 14 (co-op result, victory); 13 (language list, bh*0.18); 0 (QR card) |
| Hand-placed gaps | 22 (Start button column), 24 (Settings, Pause, Game over), 12 (OnlineUI `_row`) |
| Screen side margin | 4% each side = 32.6 px (Start panel 0.92 width); 7% = 57 px (Settings, OnlineUI, Co-op lobby, Co-op result, Language); 3% + 30 px inner = 54.5 px (Shop); 178 px (Pause / Game over 460 px column); 5% = 40.8 px (Cutscene caption) |
| Text outline size | 6 (x11), 4 (x11), 5 (x7), 3 (x5), 8 (x4), 2 (x1), 10 (x1), computed 9 (Cutscene) and 6 (Boot letters): **9 values** |

---

## 6. Icons and symbols

Commands: `grep -n "func _draw" $F`; `grep -n "Polygon2D.new\|TextureRect.new\|Sprite2D.new\|TextureButton.new" $F`; non-ASCII strings: `grep -noP '"[^"]*[^\x00-\x7F][^"]*"' $F`.

| Icon | Method | Size on screen (canvas px) | Style family |
|---|---|---|---|
| Shop items x11 (repair, shield, phaser, beam, missile, torpedo, torpedo bay, warhead, thruster, energy cell, sidekick) | PNG 1024x1024 (assets/sprites/shop/buy*.png, upgradeshipspeed.png) | fitted in 339.6 x 210 | glossy painted illustration inside a chrome frame with blue lights |
| Trader portrait x4 stages | PNG 1024x1024 (shop/alien1-4.png) | fitted in 687 x 264 banner | cartoon sticker, thick dark outline |
| HUD logo | PNG 1024x1024 (ui/gamelogo.png) | about 120 tall | metallic star badge |
| Lives hearts x5 | Polygon2D, parametric curve (Main.gd:699) | about 26 wide | flat vector |
| Weapon meter glyphs x3 (phaser bars, beam column, missile capsule) | `draw_rect` / `draw_colored_polygon` (WeaponMeters.gd:140) | about 10 x 16 | flat vector, 1-5 px strokes |
| Pickups x8 (orb, coin with "$" front / star back, cross, bolt, torpedo, heart, sidekick, weapon change) | `_draw` (Pickup.gd:389-500) | radius 16-23 x1.375 = 22-32 | flat vector with twinkles and 3D spin squeeze |
| Pause | 2 ColorRect bars inside drawn circle (MobileControls.gd:621) | 11 x 36 bars in 94 circle | flat |
| Torpedo button | drawn circle + text "TORP" + "x%d" | 136.9 | drawn ring + text |
| Weapon selector | fire wheel wedges + letters "P", "B", "M" + "L%d" | 236 | drawn + text glyph letters |
| Ship weapon marker | `draw_circle` + `draw_arc` + letter P/B/M (Player.gd:600) | 34-48 diameter | drawn + text |
| Start panel corner brackets x4, divider diamonds x2 | ColorRect (StartScreen.gd:340, 205) | 28 x 4 arms, 8 x 8 | flat neon |
| Boot sparkles x8 | Polygon2D 4-point star (Boot.gd:289) | radius 3.5-6% of mascot height | flat |
| Scan frame corner brackets | `draw_line` (CoopLobbyUI.gd:313) | 98 px arms | flat |
| QR code | generated image, nearest filter | 375 | n/a |
| "★" | text glyph in 3 strings ("★ STARBASE SHOP ★", "★ BEST RUN %d ★", Starbase hint) | font size 22-32 | text |
| "✕" | text glyph, shop close and LEAVE | 32 / 28 | text |
| "·" | separator glyph in 6 strings | 18-30 | text |
| ">>" | SKIP | 39 | text |
| "$" | prefix in money texts | 22-28 | text |

Count per method: **PNG 4 kinds (17 files used in UI: 11 shop, 4 trader, logo, menu hero)**; **drawn in code 9 kinds** (hearts, meter glyphs, pickups x8 shapes, pause bars, circle buttons, wheel, ship marker, brackets/diamonds, sparkles); **text glyph 7** (★, ✕, ·, >>, $, P/B/M, L%d / x%d); **emoji 0**. Icon style families: 4 (painted framed illustration, cartoon sticker, flat drawn vector, plain text glyph).

---

## 7. Character and story art

Command: PNG headers read with Python `struct`; references: `grep -rlF "<file>.png" scripts project.godot export_presets.cfg`; style judged from contact sheets of 50 images (all 22 stills, 4 trader stages, 11 shop icons, ships, starbase, logos, mascot, menu art, boss1, enemy_grunt) viewed with the Read tool.

| File | Pixels | Shown where | Character | Style |
|---|---|---|---|---|
| assets/sprites/brand/shimmy_mascot.png | 512x512 | Boot splash above "SHIMONSTER" (Boot.gd:53) | Shimmy, purple fluffy monster with rainbow horns (studio mascot, named only in the file name) | soft plush, kawaii, white background cut-out |
| assets/sprites/ui/mainmenuphotoskybreaker.png | 1024x1024 | Start screen hero (StartScreen.gd:25) | the shop trader as a king in a red and ermine robe on a pile of money, "SKYBREAKER" sign above | cartoon sticker, saturated gold |
| assets/sprites/ui/mainmenuphoto.png | 1024x1024 | **not referenced** | same image with the sign reading "STARBREAKER" | same |
| assets/sprites/ui/menubgtablet.png | 1536x1024 | **not referenced** | none: storybook castle, rainbow, mushroom house | bright children's storybook |
| assets/sprites/ui/gamelogo.png | 1024x1024 | HUD top left (Main.gd) | none | metallic star badge |
| assets/sprites/ui/app_icon_1024.png, icon_bg_432, icon_fg_432 | 1024 / 432 | app icon only | none | star badge on blue |
| assets/sprites/shop/alien1..4.png | 1024x1024 | shop banner, one stage per purchase | unnamed alien trader (green frog-like, goggles, antennae) | cartoon sticker |
| assets/sprites/playership.png (+ banking left / right) | 1024x1024 | player ship | the player (never shown as a person in game sprites) | cartoon sticker, blue |
| assets/sprites/sidekickship.png (+ 2 banking) | 1024x1024 | sidekick | unnamed wingmate | cartoon sticker, orange |
| assets/sprites/boss1-7.png, finalboss.png | 1024x1024 | bosses | named in text only: HORNET QUEEN, IRON TORTOISE, HIVE MOTHER, CRYSTAL PRISM, VOID REAPER, THE SKYBREAKER, NULL ARCHON, THE HERALD | cartoon sticker (boss1 viewed) |
| assets/sprites/enemy_*.png (17) | 1024x1024 | enemies | none | cartoon sticker (grunt viewed) |
| assets/sprites/starbase.png | 1024x1024 | shop station in play | none | cartoon sticker |
| assets/cutscenes/*.png (22 stills) | 1024x1536 each | Cutscene beats (CutsceneData.gd), cover-scaled to 816x1452 | "you" (silhouette seen from behind in 7 stills), a dying pilot ("her"), a grandmother hologram (unnamed), "rewritten survivors" (4 silhouettes with glowing eyes), the Skybreaker creature | dark painterly realism, teal and orange, no outlines |
| assets/cutscenes/*.ogv (7 clips) | 720x1096, 24 fps; 10.0 s x2 (intro launch, ending), 6.0 s x5 | replace the still of the same beat | as above | image-to-video from the stills |
| docs and store art | not counted | store listings | n/a | n/a |

Findings in numbers:

- Named characters with a visible image: **0**. The player, the trader, the wingmate, the dying pilot and the grandmother have no name in any player-facing string; only bosses (8) and AI co-op partners (10 call signs, text only, AiPilot.gd:22) have names.
- Art style families across character and story art: **5** (cartoon sticker sprites, painted framed shop icons, dark painterly cutscenes, plush studio mascot, storybook landscape in an unused file).
- The player ship is blue in sprites (playership.png); the cutscene ship is a dark grey realistic fighter; the shop "shield" and "thruster" icons show an orange ship matching the sidekick, not the player.
- The Start screen hero image shows the trader, not the player or the ship.

---

## 8. Player-facing text and i18n

Commands: `python3 -c "import json;print(len(json.load(open('i18n/source.json'))))"` = 335 keys; `head -1 i18n/strings.csv` = keys + 20 language columns; `grep -c . i18n/tr/*.json`-style count per language (each JSON 335 entries, 334 non-empty); tr calls: regex `\btr\(\s*"..."` over `$F`; untranslated literals: string literals in `$F` with 2+ letters, not inside `tr(`, excluding print / telemetry / paths / theme names / node names, then checked against source.json.

| Measure | Count |
|---|---|
| Languages | 20 (en + 19: es, pt_BR, fr, de, it, ru, tr, pl, nl, ja, ko, zh_CN, zh_TW, ar, he, hi, id, th, vi) |
| Keys in i18n/source.json and strings.csv | 335 |
| Filled translations per language | 334 of 335 (all 19) |
| Keys listed in i18n/keys_*.txt | 317 (core 153, hud 49, multiplayer 115 lines) |
| `tr("literal")` calls in code | 240 (185 distinct keys), 0 missing from source.json |
| Literals shown without `tr()` but present as keys (translated by Godot auto-translate of node text, or `tr(var)` later) | 110 (24 sector names, 8 boss names, 22 cutscene captions, 36 trader lines, 22 shop item names and descriptions, 12 combo words, 7 co-op errors, 9 OnlineUI name errors) |
| Narration clips | 22 English + 22 in each of 19 language folders = 440 |

Player-facing strings that are not in the Lang table:

| File:line | Text | Note |
|---|---|---|
| Boot.gd:141 | "SKYBREAKER" | loader title, brand |
| Boot.gd:225 | "SHIMONSTER" | splash wordmark, brand |
| Main.gd:1473 | "ship %d/%d", "no ship" | pause diag line |
| PhysicsWatchdog.gd:100 | "phys %s  stalls %d  ticks %d/s", "STALLED" | pause diag line |
| net/AiPilot.gd:22 | VIPER, FALCON, ORION, NOVA, ECHO, TALON, ATLAS, LYNX, RAVEN, COMET (+ "Zoe.R" style names at :20) | AI partner names |
| net/AiPilot.gd:101 | " · AI" | suffix on labelled AI partner |
| StarbaseShop.gd:735 | "100%" | BUY button on full hull (no letters) |
| StarbaseShop.gd:322 | "✕" | close button glyph |
| net/CoopDevPilot.gd:121 | "SOLO" | dev tool only |

Hardcoded player-facing strings found: **9 sites**, of which 4 are brand / glyph and 2 are debug lines shown on the pause screen.

---

## 9. Sound effects

Command (durations and levels): `ffprobe -v error -show_entries format=duration -of csv=p=0 <f>` and `ffmpeg -nostats -hide_banner -i <f> -af volumedetect -f null -` (RMS = `mean_volume`, peak = `max_volume`, dBFS). References: `grep -n "AudioManager\.\(play\w*\|SFX_\w*\)" $F`, plus `PICKUP_SFX` / `EXPLOSION_SFX` tables in AudioManager.gd:84-110 and `fire_sfx` in Enemy.gd:14-17.

### 9a. SFX files

| File | Dur s | RMS dB | Peak dB | Played from |
|---|---|---|---|---|
| sfx/beamsound.mp3 | 3.00 | -10.5 | 0.0 | Player.gd:1135, EnemyBeam.gd:67 |
| sfx/coinpickup.mp3 | 1.00 | -36.1 | -8.2 | **unused** (only preloaded in `warm_assets`) |
| sfx/electric_powerup_zap.mp3 | 1.00 | -14.0 | 0.0 | **unused** (only in `warm_assets`) |
| sfx/fire1.mp3 | 2.00 | -22.2 | -3.6 | Enemy.gd:1090 (strafer types) |
| sfx/fire2.mp3 | 2.00 | -13.2 | 0.0 | Enemy.gd:1090 (dodger types) |
| sfx/fire3.mp3 | 2.00 | -18.2 | 0.0 | Enemy.gd:1090 (bomber types) |
| sfx/fire4.mp3 | 2.00 | -16.9 | 0.0 | Enemy.gd:1090 (tank types) |
| sfx/missilelaunch.mp3 | 3.00 | -9.2 | 0.0 | Player.gd:1045 |
| sfx/playershot1.mp3 | 2.00 | -22.2 | -7.5 | Player.gd:1048 |
| sfx/red_alert.mp3 | 2.03 | -9.1 | -1.9 | EnemySpawner.gd:504 (boss warning) |
| sfx/spaceship_exploding.mp3 | 1.00 | -12.9 | 0.0 | Player.gd:299 (death), Sidekick.gd:326, Torpedo.gd:177 |
| sfx/takingimpact.mp3 | 2.00 | -25.4 | -3.1 | Player.gd:270 (shield), :280 (hull) |
| sfx/torpedoexplosion.mp3 | 1.00 | -12.7 | 0.0 | Torpedo.gd:175 |
| sfx/torpedofire.mp3 | 2.00 | -11.1 | 0.0 | Player.gd:991 |
| arcade/coin_step_0..8.wav (9) | 0.57 each | -15.2 to -16.1 | -0.9 | Player.gd:414 via `play_pickup(&"coin")` |
| arcade/coin_big.wav | 0.86 | -12.7 | -0.9 | Player.gd:414 (value >= 30) |
| arcade/combo_up.wav | 0.65 | -10.8 | -0.9 | Juice.gd:126 (tiers 0-2, pitched) |
| arcade/combo_max.wav | 0.98 | -8.2 | -0.9 | Juice.gd:126 (tier 3) |
| arcade/explosion_small_1..4.wav | 0.38-0.51 | -9.8 to -10.3 | -0.9 | EnemyExplosion.gd:59 |
| arcade/explosion_medium_1..3.wav | 0.80-1.00 | -10.7 to -11.4 | -0.9 | EnemyExplosion.gd:59 |
| arcade/explosion_large_1..3.wav | 1.25-1.35 | -10.2 to -10.6 | -0.9 | EnemyExplosion.gd:59, Juice.gd:223 |
| arcade/explosion_boss.wav | 2.90 | -8.3 | -0.9 | Boss.gd:894, 925 |
| arcade/rock_break_1..3.wav | 0.29-0.38 | -10.6 to -10.7 | -0.9 | Asteroid.gd:199 |
| arcade/part_break.wav | 0.91 | -10.7 | -0.9 | BossPart.gd:128, Boss.gd:432 |
| arcade/power_phaser / beam / missile / generic.wav | 0.86 / 1.13 / 0.91 / 0.99 | -8.0 / -14.6 / -9.5 / -7.7 | -0.9 | Player.gd:378-399, Boss.gd:656 |
| arcade/weapon_change.wav | 0.48 | -12.9 | -0.9 | Player.gd:1311 |
| arcade/health_small / medium / full.wav | 0.79 / 0.87 / 1.08 | -10.9 / -10.1 / -9.1 | -0.9 | Player.gd:354, 361, 368 |
| arcade/torpedo_ammo.wav | 0.74 | -13.8 | -0.9 | Player.gd:404 |
| arcade/extra_life.wav | 1.03 | -8.1 | -0.9 | Player.gd:411, 421 |
| arcade/sidekick_join.wav | 1.03 | -7.2 | -0.9 | Player.gd:426 |
| arcade/shop_buy.wav | 0.86 | -14.8 | -0.9 | StarbaseShop.gd:783 |

Totals: 14 MP3 + 39 WAV = **53 SFX files, 51 played, 2 unused**. Levels: RMS spans -7.2 dB (sidekick_join) to -36.1 dB (coinpickup, unused); among played files -7.2 to -25.4 dB, an 18 dB range before the per-call volume (-10 to 0 dB, AudioManager tables and call sites). 10 MP3s peak at 0.0 dBFS; all 39 WAVs peak at -0.9 dBFS. 13 of 14 MP3s have whole-second durations (1.00 / 2.00 / 3.00), the WAVs do not.

### 9b. Player-visible events with no sound

Checked against every `AudioManager` call site above (none in StartScreen, OnlineUI, CoopLobbyUI, Main UI paths, Cutscene taps, Starbase).

| Event | Sound? |
|---|---|
| Any button tap (13 looks) | none |
| Open / close Settings, Language, Leaderboard, Name prompt, Co-op lobby | none |
| Pause open, resume | none |
| Countdown 3 / 2 / 1 / GO! (Main.gd:1325) | none |
| GET READY, sector name banner, WARPING TO SECTOR | none |
| SHIP DESTROYED text (explosion sound plays at the death itself) | text: none |
| Game over screen | none |
| Victory screen | none (flash only) |
| Shop open (dock) and close / SAFE TRAVELS | none |
| Purchase | shop_buy.wav |
| Cannot afford / maxed | none (button is disabled, the tap does nothing) |
| Trader speech line | none |
| Cutscene SKIP / tap to advance | none (narration and music change) |
| Language change, vibration toggle | none (vibration toggle buzzes) |
| Boss phase banner (66% / 33%) | none |
| Combo callout | combo_up / combo_max |
| Power-up (weapon level up) | power_* |
| Mini-boss arrival | none found (`red_alert` only in EnemySpawner boss warning) |
| Co-op: partner joined / left / ship down / rescue | none |

---

## 10. Music

Command: `ffprobe` as above; `grep -n "play_music\|crossfade_music\|BG_MUSIC\|CUTSCENE_MUSIC\|loop" scripts/autoloads/AudioManager.gd`; `grep -n loop assets/audio/music/*.import`.

| Track | Length | RMS / peak dB | Where it plays | Loop |
|---|---|---|---|---|
| music/basic-bg-music.mp3 | 90.04 s | -14.4 / 0.0 | from boot (`_boot_music`, deferred) through every screen: Start, all 24 sectors, bosses, shop, pause, game over, victory, co-op | yes, set in code (`AudioStreamMP3.loop = true`, AudioManager.gd `_boot_music` and `end_cutscene_music`); import file has `loop=false` |
| music/cutscene_mystery.mp3 | 68.00 s | -12.8 / -1.4 | under cutscenes only, crossfade 1.2 s in, 1.8 s back to the game track; ducked -9 dB while narration speaks | yes, set in code |

Music tracks: **2**. Game-track repeat: every **90 s**, the same track for menus, all 24 sectors, all bosses and the shop; a 20-minute session hears it about 13 times. Cutscenes are 3 beats (4 for intro) of 4-10 s, so the cutscene track does not loop inside one cutscene. Volume target -8 dB on the Music bus, fade-in 2 s.

---

## 11. Haptics

Command: `grep -n "haptic_\(tick\|light\|medium\|heavy\)()\|\.haptic(\|vibrate_handheld" $F`. Strengths from AudioManager.gd: tick 12 ms / 0.35, light 20 ms / 0.5, medium 45 ms / 0.75, heavy 95 ms / 1.0; a weaker buzz within 70 ms of another is dropped; off when SETTINGS > VIBRATION is off.

| Strength | Call sites | Events |
|---|---|---|
| tick | 1 (automatic, every `BaseButton.pressed`, AudioManager.gd `_on_node_added_for_haptics`) | every Button / TextureButton tap |
| light | 7: Cutscene.gd:390, Player.gd:271, Player.gd:432, Player.gd:1313, MobileControls.gd:593, MobileControls.gd:663, Juice.gd:131 | SKIP, shield hit, any pickup, weapon switch, wheel press, pause button, combo tier 0-1 |
| medium | 9: Player.gd:281, Player.gd:992, MobileControls.gd:437, StartScreen.gd:625, CoopLobbyUI.gd:303, Juice.gd:129, Juice.gd:134, Juice.gd:227, Juice.gd:262 | hull hit, torpedo fire, torpedo button, vibration switched on, QR code read, combo tier 2-3, heavy enemy kill (size 108+), each of 7 delayed boss-death blasts, big pickup |
| heavy | 3: Player.gd:300, Torpedo.gd:178, Juice.gd:203 | player death, torpedo blast, boss death |

Total explicit call sites: **19** (+1 automatic hook). Events with visual feedback and no haptic: ordinary enemy kill (screen shake, no buzz), boss phase banner, RED ALERT boss warning (red band flashes), countdown 3-2-1-GO, sector banner, warp, game over screen, victory screen (screen flash), shop purchase beyond the button tick (icon bounce, trader portrait bounce), PURCHASED! message, cannot afford, cutscene tap-to-advance, co-op partner events, score popups, extra life beyond the pickup light buzz (1UP! popup at 34 px uses the big-pickup medium).

---

## 12. UI animation

Command: `grep -n "create_tween\|tween_property\|set_trans\|set_ease" $F`; frame-driven fades: `grep -n "modulate.a *[-+]\?=\|modulate = \|\.scale *= " scripts/Main.gd scripts/StarbaseShop.gd scripts/Starbase.gd scripts/ScorePopup.gd`. No AnimationPlayer exists.

| Element | What moves | Duration | Easing | File:line |
|---|---|---|---|---|
| Boot mascot | scale in | 0.70 s | ELASTIC OUT | Boot.gd:217 |
| Boot wordmark letters | drop in (y) + fade, staggered | 0.35 s / 0.18 s | BACK OUT / linear | Boot.gd:252 |
| Boot "presents" | fade in after 1.15 s | 0.40 s | linear | Boot.gd:270 |
| Boot splash to loader | cross fade | `fade` (code) | linear | Boot.gd:329 |
| Start hero image | bob 6 px + breathe 1.2% scale | continuous | sine (`_process`) | StartScreen.gd:126 |
| Start menu out | whole layer slides up + tilts -0.06 rad | 0.55 s | BACK IN | StartScreen.gd:483 |
| Shop trader bubble | scale 0.85 to 1 + fade | 0.20 / 0.18 s | BACK OUT | StarbaseShop.gd:813 |
| Shop trader portrait | bounce 1.15 then 1.0 per purchase | 0.10 + 0.18 s | BACK OUT | StarbaseShop.gd:839 |
| Shop item icon | bounce 1.25 then 1.0 per purchase | 0.10 + 0.18 s | BACK OUT | StarbaseShop.gd:857 |
| Shop message line | fade out over its last second | `_msg_time_left` | linear (`_process`) | StarbaseShop.gd:278 |
| Starbase "SHOP" hint | fade in/out with distance; farewell fade + shrink | 0.9 s after 0.5 s | BACK IN | Starbase.gd:85, 159 |
| Touch buttons (torpedo, pause) | pop 1.18 then 1.0 | 0.07 + 0.12 s | linear | MobileControls.gd:816 |
| Fire wheel | wedge flash and glow | about 0.25 s decay | linear (`_process`) | MobileFireWheel.gd:110 |
| Countdown numbers | scale 1.5 to 1.0 each step | 0.35 s | BACK OUT | Main.gd:1332 |
| Sector banner | fade out in last second | 1 s | linear (`_process`) | Main.gd:819 |
| Warp label | fade | frame-driven | linear | Main.gd:1029 |
| SHIP DESTROYED / lives line | fade in | 0.5 s / 0.4 s | linear (`_process`) | Main.gd:1270 |
| RED ALERT band and title | flash 0.12 s up, 0.55 s down; root fade 0.4 s | as listed | linear | EnemySpawner.gd:508 |
| Boss phase banner | rise 50 px + fade | 1.4 s | linear | Boss.gd:486 |
| Score / pickup / combo popups | rise, tilt, overshoot scale, fade | 0.8-2.4 s | custom (`_process`) | ScorePopup.gd:56 |
| Screen flash | alpha to 0 | 0.45-0.6 s | OUT | Juice.gd:170 |
| Cutscene | Ken Burns scale 1.0 to 1.08 + 40 px pan per beat; cross fade 0.7 s; edge fade 0.55 s | beat length | linear | Cutscene.gd:314, 329, 415 |
| Music | fades 1.2-2.0 s, duck 0.4 s | | linear | AudioManager.gd |

UI tweens: **13 `create_tween` sites in UI code** (23 in all scripts incl. AudioManager); easings in use: ELASTIC OUT 1, BACK OUT 6, BACK IN 2, OUT 1, linear for the rest.

Screens whose elements just appear (no entry or exit motion): **Settings, Language picker, every OnlineUI screen (leaderboard, name prompt, report, challenge code, last run), every Co-op lobby screen, Pause, Game over, Victory (screen flash only), Shop panel itself (open and close), Co-op shop wait, Co-op result, Start screen entry (only the hero bobs)**: 9 screen groups. Button presses on all `Button` looks show a stylebox swap and no motion.

---

## Summary

| Item | Distinct variants | 3 most used |
|---|---|---|
| Button looks | 13 (5 on the Godot default theme) | A menu button (49 call sites), D shop BUY (11 buttons), B default pause button (6) |
| Button colours on look A | 5 hues, 2 different reds | gold, cyan, green |
| Touch targets under 88 px | 10 control groups (incl. 34 OnlineUI / co-op buttons at 80) | 80 px lobby buttons, 56 px shop BUY, 62.6 px LEADERBOARD / SETTINGS |
| Font sizes | 39 sizes across 98 text elements; 44 elements under 30 px | 30 (11), 28 (10), 22 / 24 / 36 (6 each) |
| Font families | 3 game (+9 Noto fallbacks); 4 rendered weights | Rajdhani 500 (55), Orbitron 400 (42), Fredoka 700 (1) |
| Colours | 86 distinct RGB / 111 RGBA in 192 literals; 11 dim/panel backgrounds, 6 money golds, 5 reds | (1,1,1) x25, (0,0,0) x22, (0.55,0.95,1.0) x18 |
| Corner radii | 5 explicit + default theme + circles | 14, 8, 18 |
| Text outline sizes | 9 | 6, 4, 5 |
| Icon methods | 4 (PNG, drawn, text glyph, emoji = 0) | drawn in code, PNG, text glyph |
| Art style families | 5 | cartoon sticker, painted framed icons, dark painterly cutscenes |
| Named characters with an image | 0 | n/a |
| Player-facing text | 335 keys x 20 languages; 240 tr() calls; 9 hardcoded sites | tr(), auto-translated node text, hardcoded brand / debug |
| SFX files | 53 (51 used, 2 unused); 0 UI sounds | coin steps (9), explosions (11 incl. rock), pickups (12) |
| Events with no sound | 17 listed in 9b | button taps, pause, countdown |
| Music tracks | 2; game track repeats every 90 s | basic-bg-music (everything), cutscene_mystery |
| Haptic call sites | 19 explicit + 1 automatic; 4 strengths | medium (9), light (7), heavy (3) |
| UI tweens | 13 sites; 9 screen groups with no motion | BACK OUT, linear, BACK IN |

---

<details>
<summary>Raw: every text element with size (98 rows)</summary>

| Size | Screen | Font | File:line | Text |
|---|---|---|---|---|
| 81 | Boot loader | Rajdhani | Boot.gd:142 | SKYBREAKER |
| 24 | Boot loader | Rajdhani | Boot.gd:154 | DEEP SPACE CALL SIGN |
| 28 | Boot loader | Rajdhani | Boot.gd:182 | loading |
| 106 | Boot splash | Fredoka 700 | Boot.gd:239 | SHIMONSTER (shrunk to 84% width) |
| 40 | Boot splash | Rajdhani | Boot.gd:263 | presents |
| 28 | Start | Orbitron | StartScreen.gd:180 | %d SECTORS · ONE SHIP · BREAK THE SKY |
| 24 | Start | Orbitron | StartScreen.gd:291 | ★ BEST RUN %d ★ |
| 36 | Start | Orbitron | StartScreen.gd:223-252 | NEW GAME / CONTINUE / CO-OP / EXIT |
| 25 | Start | Orbitron | StartScreen.gd:260,266 | LEADERBOARD / SETTINGS |
| 48 | Settings | Orbitron | StartScreen.gd:520 | SETTINGS |
| 30 | Settings | Orbitron | StartScreen.gd:531-560 | 6 setting buttons |
| 21 | Settings | Rajdhani | StartScreen.gd:554 | Anonymous play stats help balance the game... |
| 30 | Language | Rajdhani | StartScreen.gd:601 | 21 language names |
| 30 | Language | Orbitron | StartScreen.gd:610 | BACK |
| 45 | Online | Orbitron | OnlineUI.gd:56 | screen titles |
| 33 | Online | Orbitron | OnlineUI.gd:85 | all OnlineUI / CoopLobbyUI buttons |
| 30 | Online | Rajdhani | OnlineUI.gd:137,221,250,252,255,309,356 | body / status lines |
| 22 | Online | Rajdhani | OnlineUI.gd:139 | Tap a name to report it. |
| 33 | Online | Rajdhani | OnlineUI.gd:219,357,359 | report question / rank / challenge |
| 27 | Online | Rajdhani | OnlineUI.gd:220 | We review every report... |
| 31 | Online | Rajdhani | OnlineUI.gd:312 | challenge status |
| 48 | Online | Orbitron | OnlineUI.gd:355 | SCORE %s |
| 54 | Online | Orbitron | OnlineUI.gd:361 | challenge code |
| 28 | Online | Rajdhani | OnlineUI.gd:210 | leaderboard rows |
| 36 | Online | Rajdhani | OnlineUI.gd:114 | name / code input |
| 30 | Co-op lobby | Rajdhani | CoopLobbyUI.gd:57,126,162,181,185,227,247,387 | body / status lines |
| 36 | Co-op lobby | Rajdhani | CoopLobbyUI.gd:109,160 | CREATING YOUR ROOM / names |
| 22 | Co-op lobby | Orbitron | CoopLobbyUI.gd:155 | SKYBREAKER CO-OP (QR card caption) |
| 27 | Co-op lobby | Rajdhani | CoopLobbyUI.gd:159 | Your friend scans this with the phone camera... |
| 39 | Co-op lobby | Rajdhani | CoopLobbyUI.gd:348,386,399 | SEARCHING / NO PILOT FOUND / names |
| 33 | Co-op lobby | Orbitron | CoopLobbyUI.gd:325 | SKYBREAKER CO-OP (scan frame, draw_string) |
| 28 | HUD | Orbitron | Main.gd:640 | $ money |
| 28 | HUD | Orbitron | Main.gd:662 | score |
| 20 | HUD | Orbitron | Main.gd:672 | high score |
| 18 | HUD | Orbitron | Main.gd:683 | BEAT %s %d |
| 14 | HUD | Rajdhani | WeaponMeters.gd:126 | weapon level number |
| 21 | HUD | Orbitron | Player.gd:608 | P / B / M ship marker (30 while flashing) |
| 35 | Controls | Orbitron | MobileFireWheel.gd:173 | P / B / M wedge letters |
| 16 | Controls | Orbitron | MobileFireWheel.gd:174 | L%d level under wedge |
| 27 | Controls | Rajdhani | MobileControls.gd:392 | TORP |
| 43 | Controls | Rajdhani | MobileControls.gd:405 | x%d torpedo count |
| 56 | In play | Orbitron | Main.gd:785 | sector name banner (shrinks to fit) |
| 60 | In play | Orbitron | Main.gd:963 | WARPING TO SECTOR %d |
| 72 | In play | Orbitron | Main.gd:1229 | SHIP DESTROYED |
| 38 | In play | Rajdhani | Main.gd:1247 | %d LIVES REMAINING |
| 44 | In play | Orbitron | Main.gd:1309 | GET READY |
| 180 | In play | Orbitron | Main.gd:1319 | 3 / 2 / 1 / GO! |
| 30 | In play | Rajdhani | Boss.gd:477 | boss phase banner |
| 18 | In play | Rajdhani | Boss.gd:536 | boss name on HP bar |
| 30 | In play | Orbitron | EnemySpawner.gd:501 | RED ALERT |
| 48 | In play | Orbitron | EnemySpawner.gd:503 | boss warning text |
| 24 | In play | Rajdhani | ScorePopup.gd:79 | +score (reward under 25) |
| 30 | In play | Rajdhani | ScorePopup.gd:78 | +score (25-59) |
| 36 | In play | Rajdhani | ScorePopup.gd:76 | +score (60+) |
| 30 | In play | Rajdhani | Juice.gd:125 | combo callout tier 0 (35 / 40 / 45 for tiers 1-3) |
| 44 | In play | Rajdhani | Juice.gd:208 | DESTROYED! |
| 22 | In play | Rajdhani | Juice.gd:242 | +coin value (under 30; 30 px at 30+) |
| 24 | In play | Rajdhani | Juice.gd:237 | REPAIR / +1 TORPEDO |
| 28 | In play | Rajdhani | Juice.gd:245,250 | POWER UP! / FULL REPAIR! |
| 34 | In play | Rajdhani | Juice.gd:255 / Player.gd:412 | 1UP! / JACKPOT! |
| 32 | In play | Rajdhani | Juice.gd:258 | WINGMAN! |
| 22 | In play | Rajdhani | Starbase.gd:63 | ★ SHOP (dash) TOUCH TO ENTER ★ |
| 22 | In play | Rajdhani | Starbase.gd:147 | SAFE TRAVELS |
| 72 | Pause | Rajdhani | Main.gd:1437 | PAUSED |
| 36 | Pause | Rajdhani | Main.gd:1486 | RESUME / MAIN MENU / QUIT (also Game over, Victory) |
| 20 | Pause | Rajdhani | Main.gd:1475 | physics diag line |
| 72 | Game over | Orbitron | Main.gd:1638 | GAME OVER |
| 40 | Game over | Rajdhani | Main.gd:1651 | SCORE / NEW BEST! |
| 26 | Game over | Rajdhani | Main.gd:1662 | SECTOR %d REACHED / YOU KEEP $%d |
| 80 | Victory | Orbitron | Main.gd:1580 | VICTORY! |
| 30 | Victory | Rajdhani | Main.gd:1581,1584,1585 | ALL SECTORS CLEARED / TIME / DEATHS |
| 42 | Victory | Rajdhani | Main.gd:1583 | SCORE |
| 26 | Victory | Rajdhani | Main.gd:1587 | VETERAN BONUS: $%d FOR YOUR NEXT RUN |
| 24 | Victory | Rajdhani | Main.gd:1588 | HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT. |
| 32 | Shop | Orbitron | StarbaseShop.gd:310 | ★ STARBASE SHOP ★ |
| 32 | Shop | Rajdhani | StarbaseShop.gd:323 | ✕ close |
| 24 | Shop | Orbitron | StarbaseShop.gd:334 | $ funds |
| 18 | Shop | Rajdhani | StarbaseShop.gd:402 | trader speech bubble |
| 26 | Shop | Rajdhani | StarbaseShop.gd:458 | PURCHASED! message |
| 28 | Shop | Rajdhani | StarbaseShop.gd:470 | ✕ LEAVE STARBASE |
| 19 | Shop | Orbitron | StarbaseShop.gd:528,757 | item name (shrinks to 11 minimum) |
| 15 | Shop | Rajdhani | StarbaseShop.gd:544 | item description |
| 22 | Shop | Orbitron | StarbaseShop.gd:556 | BUY $n / MAXED / HIRED / 100% |
| 64 | Co-op play | Orbitron | Main.gd:272 | SHIP DOWN |
| 26 | Co-op play | Rajdhani | Main.gd:284 | YOUR PARTNER CAN RESCUE YOU... |
| 28 | Co-op play | Rajdhani | Main.gd:358 | PARTNER RECONNECTING / LEFT |
| 58 | Co-op result | Orbitron | Main.gd:397 | RUN COMPLETE / RUN OVER |
| 28 | Co-op result | Rajdhani | Main.gd:401 | SECTOR %d REACHED |
| 36 | Co-op result | Orbitron | Main.gd:411 | player rows |
| 30 | Co-op result | Orbitron | Main.gd:413 | TEAM %s |
| 32 | Co-op result | Orbitron | Main.gd:418 | CONTINUE |
| 20 | Co-op shop | Orbitron | CoopShop.gd:198 | partner strip (READY / SHOPPING) |
| 40 | Co-op shop | Orbitron | CoopShop.gd:216 | WAITING FOR %s... |
| 28 | Co-op shop | Orbitron | CoopShop.gd:225 | BACK TO SHOP |
| 16 | Co-op play | Rajdhani | PartnerShip.gd:67 | partner name over ship |
| 18 | Co-op play | Rajdhani | RevivePod.gd:40 | RESCUE %s |
| 53 | Cutscene | Orbitron | Cutscene.gd:138 | story caption |
| 39 | Cutscene | Rajdhani | Cutscene.gd:240 | SKIP >> |

</details>

<details>
<summary>Raw: colour clusters per family (all 21 UI files)</summary>

```
cyan/blue: 46 uses, 19 distinct rgb, 13 clusters
   18  (0.55,0.95,1)x18                          | StarbaseShop 5, Main 2, MobileControls 2, StartScreen 1
    8  (0.65,0.95,1)x7; (0.7,0.95,1)x1           | Main 7, CoopShop 1
    6  (0.78,0.8,0.92)x4; (0.8,0.82,0.95)x1; (0.75,0.85,0.95)x1 | Main 2, StartScreen 1, StarbaseShop 1, OnlineUI 1
    2  (0.85,0.92,1)x1; (0.8,0.95,1)x1           | Main 1, StarbaseShop 1
    2  (0.4,0.85,1)x2                            | StarbaseShop 2
    2  (0.1,0.22,0.32)x1; (0.1,0.2,0.3)x1        | StarbaseShop 1, MobileJoystick 1
    2  (0.45,0.9,1)x1; (0.5,0.9,1)x1             | MobileFireWheel 1, PartnerShip 1
    1  (0.55,0.55,0.65), (0.3,0.75,0.95), (0.7,1,1), (0.65,0.78,0.85), (0.3,0.9,1), (0.72,0.9,1)
gold/yellow/orange: 31 uses, 19 distinct rgb, 12 clusters
   11  (1,0.85,0.4)x11                           | Main 7, StartScreen 1, OnlineUI 1, MobileControls 1
    4  (1,0.85,0.35); (1,0.82,0.35); (1,0.85,0.3); (1,0.86,0.3) | Juice 2, Main 1, MobileFireWheel 1
    3  (1,0.95,0.55)x2; (1,0.9,0.6)x1            | Main, StarbaseShop, Juice
    2  (1,0.85,0.1)x2                            | Main, StarbaseShop
    2  (1,0.9,0.5); (1,0.93,0.45)                | Main, ScorePopup
    2  (1,1,0.85); (1,0.96,0.85)                 | StarbaseShop, Juice
    2  (1,0.75,0.25); (1,0.72,0.2)               | Juice, ScorePopup
    1  (1,0.95,0.4), (1,0.82,0.29), (1,0.55,0.15), (1,0.5,0.25), (1,0.6,0.25)
green: 15 uses, 7 distinct rgb, 5 clusters
   10  (0.55,1,0.65)x8; (0.6,1,0.7)x2            | Main 6, StartScreen 1, StarbaseShop 1, Starbase 1
    2  (0.6,1,0.5); (0.55,1,0.5)                 | MobileControls, MobileFireWheel
    1  (0.6,1,0.75), (0.4,1,0.6), (0.5,1,0.7)    | RevivePod
near-black/dark panel: 42 uses, 17 distinct rgb, 3 clusters
   27  (0,0,0)x22; (0.01,0.02,0.05)x4; (0,0.02,0.05)x1
   11  (0.04,0.06,0.12); (0.03,0.03,0.08); (0.02,0.03,0.08); (0.04,0.1,0.16); ...
    4  (0.06,0.14,0.22)x2; (0.04,0.1,0.18); (0.1,0.12,0.2)
red/pink: 12 uses, 6 distinct rgb, 5 clusters
    4  (1,0.45,0.45)x3; (1,0.5,0.5)x1            | MobileControls 2, OnlineUI 1, MobileControlsButton 1
    3  (1,0.55,0.55)x3                           | StartScreen, Main, StarbaseShop
    3  (1,0.3,0.25)x3                            | Main
    1  (1,0.35,0.4), (1,0.42,0.36)
violet/magenta: 7 uses, 6 distinct rgb, 5 clusters
    3  (0.8,0.62,1)x2; (0.78,0.62,1)x1           | StartScreen, CoopLobbyUI, Boot
    1  (1,0.35,0.85), (0.55,0.3,0.95), (0.42,0.22,0.78), (1,0.35,0.75)
white/grey: 39 uses, 12 distinct rgb, 8 clusters
   25  (1,1,1)x25
    4  (0.9,0.95,1)x2; (0.9,0.98,1); (0.9,0.93,1)
    3  (0.9,1,1)x2; (0.95,1,1)
    2  (0.85,0.85,0.95); (0.85,0.85,0.9)
    2  (0.55,0.55,0.62)x2
    1  (0.98,1,1.05), (0.5,0.5,0.55), (0.45,0.45,0.5)
```

</details>

<details>
<summary>Raw: 22 English narration clips (duration, RMS, peak)</summary>

| Clip | s | RMS | Peak |
|---|---|---|---|
| cutscene_00_intro_01_relay_station | 6.24 | -19.4 | -3.0 |
| cutscene_00_intro_02_signal_console | 4.34 | -20.0 | -4.0 |
| cutscene_00_intro_03_decoded_sigil | 1.49 | -19.0 | -3.9 |
| cutscene_00_intro_04_launch | 3.66 | -19.8 | -3.6 |
| cutscene_01_act1_01_pirate_dogfight | 3.21 | -19.6 | -2.9 |
| cutscene_01_act1_02_dying_pilot | 4.75 | -18.0 | -1.3 |
| cutscene_01_act1_03_drifting_wreckage | 0.99 | -21.5 | -7.7 |
| cutscene_02_act2_01_dead_colony | 2.95 | -18.3 | -0.4 |
| cutscene_02_act2_02_docking_tunnel | 4.39 | -19.0 | -2.4 |
| cutscene_02_act2_03_rewritten_survivors | 4.10 | -19.4 | -2.7 |
| cutscene_03_act3_01_hive_artifact | 3.47 | -19.5 | -4.1 |
| cutscene_03_act3_02_bugs_falling | 3.47 | -17.3 | -1.9 |
| cutscene_03_act3_03_skybreaker_awake | 2.82 | -21.7 | -3.8 |
| cutscene_04_act4_01_heart_chamber | 3.42 | -21.4 | -4.3 |
| cutscene_04_act4_02_grandmother_hologram | 3.92 | -19.5 | -4.0 |
| cutscene_04_act4_03_chamber_waking | 3.60 | -22.5 | -6.1 |
| cutscene_05_act5_01_empty_heart | 3.81 | -22.3 | -3.9 |
| cutscene_05_act5_02_skybreaker_rising | 4.08 | -20.9 | -4.8 |
| cutscene_05_act5_03_null_reach | 4.41 | -19.4 | -4.4 |
| cutscene_05_ending_01_skybreaker_falling | 2.98 | -24.8 | -8.7 |
| cutscene_05_ending_02_homeward | 3.60 | -19.4 | -2.3 |
| cutscene_05_ending_03_new_signal | 2.51 | -19.5 | -3.4 |

Narration RMS range: -17.3 to -24.8 dB (7.5 dB spread). The 19 localized folders (22 clips each) were not measured.

</details>

<details>
<summary>Raw: art files not referenced anywhere in code or export presets</summary>

Command: for every PNG under assets/sprites and assets/cutscenes, `grep -rqF "<name>.png" scripts project.godot export_presets.cfg` plus a name match in CutsceneData / Enemy / Boss.

- assets/sprites/ui/mainmenuphoto.png (1024x1024, "STARBREAKER" sign)
- assets/sprites/ui/menubgtablet.png (1536x1024, storybook castle)

</details>

<details>
<summary>What could not be determined statically</summary>

- Leaderboard row height (tap target) is estimated from the font size; no minimum height is set.
- Godot default-theme button and panel geometry (looks B, E, F, G, L and the shop Panel) comes from the engine, not project code; exact default margins were not measured.
- Sizes are for an 816 x 1452 viewport. On taller phones (stretch aspect `expand`) the height grows; values clamped in code stay the same, values tied to `vh` without a clamp (Start panel, OnlineUI title spacing) change.
- Hidden weapon buttons (MobileControls `_build_weapon_buttons`) exist in the tree but are set invisible; not counted as visible targets.
- Perceived loudness on a phone speaker (frequency weighting) was not measured; RMS and peak are full-band.

</details>
