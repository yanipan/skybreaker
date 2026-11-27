# First-session walkthrough: timeline (baseline, 27/11/2026)

Plain record of one first session on the current working tree (branch quality-pass, uncommitted tree as it stood on 27/11). No design advice.

## How it was recorded

- Fresh install: private HOME, user data dir `.../qa_home_B/Library/Application Support/Godot/app_userdata/Skybreaker`, deleted before the launch. Real save folder not touched.
- Godot 4.6.3 editor binary, debug run, on the Mac (M-series, 3024x1964 Retina screen). Borderless window asked for 1179x2556; macOS gave **1178x2556** (odd pixel widths are not possible at 2x scale), so every frame is 1178x2556. Canvas 816 wide.
- Entry: `scenes/tools/quality/QWalk.tscn` sizes the window, mounts the observer, then opens the real `Boot.tscn`. Audio driver Dummy (silent; narration lengths still drive slide timing).
- Touch overlay: a desktop debug run hides `MobileControls` (it shows only when `OS.has_feature("mobile")`). The driver set its `force_visible` flag at node creation so the phone layout (fire wheel, TORP, stick, pause) is on screen. Desktop has no safe area, so HUD and buttons sit at the canvas edges.
- Debug builds stay offline (`Online.online_ok()` is false), so the first-launch pilot-name prompt that a store build shows was NOT shown here. The CO-OP button shows in debug (local lobby URL).
- All play input is real touch events (`InputEventScreenTouch` / `InputEventScreenDrag` through `Input.parse_input_event`): finger 0 steers, finger 1 holds the fire wheel. Menu taps are touch press + release on the button centre.
- Clock: `t` = seconds on the engine clock since the process started (the engine clock starts about 0.1 s after the OS process). `game` = seconds of unpaused play inside the run. Engine.time_scale was never changed by the driver.
- Interruptions not caused by the player: the Mac window lost focus 4 times (other apps on the machine), and the game paused itself each time (`Main._notification`, APPLICATION_FOCUS_OUT). The driver tapped RESUME within about 1 s. These are marked "focus pause" below and are test noise.
- Raw data: `events.jsonl` (every event), `texts.jsonl` (first time each text was on screen, digits folded), `frames.jsonl` + `frames/` (460 JPEG frames), `sheets/` (16 contact sheets).

## Launch to first gameplay

| t (s) | What was on screen | Text shown (exact) |
|---|---|---|
| 1.98 | Publisher splash (mascot) | "SHIMONSTER" (letter by letter), "presents"; loader under it: "SKYBREAKER", "DEEP SPACE CALL SIGN", "loading" |
| 4.29 | Splash faded, SKYBREAKER title card with loading dots | "loading", "loading.", "loading..", "loading..." |
| 5.85 | Start screen, first interactive frame (NEW GAME present and tappable) | "24 SECTORS  ·  ONE SHIP  ·  BREAK THE SKY", buttons "NEW GAME", "CONTINUE" (greyed, disabled), "CO-OP", "EXIT", "LEADERBOARD", "SETTINGS" |
| 1.98 to 4.29 | First tap possible: the splash accepts a tap anywhere (skips it). Not tapped in this session. | |
| 8.97 | Tap 1: NEW GAME. Menu slides up and away (0.55 s), one black frame at the scene switch | |
| 9.86 | Intro cutscene, slide 1 (gameplay HUD already built behind it) | "Earth orbit. 03:47 UTC.\nA signal from a dead colony.", "SKIP  >>" |
| 17.04 | Slide 2 | "Forty years of silence.\nAnd one word, repeating." |
| 22.46 | Slide 3 | "SKYBREAKER." |
| 26.36 | Slide 4 (launch clip) | "You're the only pilot close enough.\nLaunch." |
| 36.95 | First gameplay frame (slides end on their own, 27.1 s of intro) | Banner "Sector 1: First Contact"; HUD "$0", "SCORE 0", "BEST 0", "TORP", "x1" |

- Taps from launch to gameplay: **1** (NEW GAME). Time from launch to gameplay without tapping SKIP: **36.9 s**, of which the intro is 27.1 s.
- Text that explained a control at any point in the whole session: **none**. No text mentioned dragging, the fire wheel (P / B / M), TORP, the stick panel at bottom right, or the pause button. The only control words seen were the cutscene "SKIP  >>", the shop's "★ SHOP — TOUCH TO ENTER ★", and the boss line "BEAM +2! HOLD IT ON THE BOSS".
- Default fire mode is HOLD: the ship fires only while a finger is on the fire wheel.

## Run 1: naive (drags the ship only)

Wanders the ship around the lower half with one finger, 520 canvas px/s, never touches the wheel.

| t (s) | game (s) | Event |
|---|---|---|
| 36.95 | 0.0 | Gameplay starts, "Sector 1: First Contact" |
| 40.35 | 3.4 | First enemy on screen |
| (never) | | First shot fired: **the ship never fired in run 1** |
| 45.08 | 8.2 | First damage |
| 46.45 | 9.5 | Focus pause (test noise), RESUME tapped at 47.31 |
| 47.45 | 9.6 | First kill credited (enemy rammed by the ship; no shot was fired). Popup "+10" |
| 47.46 | 9.6 | First pickup collected (money, dropped by that ram kill) |
| 84.63 | 46.8 | First death. "SHIP DESTROYED", "2 LIVES REMAINING"; sector restarts at 89.74 with "Sector 1: First Contact" again |
| 121.36 | 81.0 | Second death, "1 LIFE REMAINING" |
| 157.04 | 114.1 | Third death, "GAME OVER" under "SHIP DESTROYED" |
| 162.03 | 116.5 | Game over card: "GAME OVER", "NEW BEST!  326", "SECTOR 1 REACHED\nYOU KEEP $13 (HALF YOUR FUNDS)", buttons "PLAY AGAIN", "MAIN MENU" |

Totals: 116.5 s of play, 3 deaths, 21 kills credited (all by ramming), 5 pickups, 26 damage events, score 326, never left sector 1.

## Run 2: knows the fire wheel, clumsy

Holds the P wedge 3.5 s, lets go 1.2 s, repeats; re-aims under the nearest enemy only every 0.75 s at 430 px/s; no dodging.

| t (s) | game (s) | Event |
|---|---|---|
| 165.15 | | Tap 3: PLAY AGAIN (no intro, no menu) |
| 165.32 | 0.0 | Gameplay starts. Fire wheel pressed at 0.13 s, first shot 0.17 s |
| (not measured) | | First enemy on screen: enemies from run 1 stayed visible behind the game over card, so the detector had already fired; see frames |
| 168.44 | 3.3 | First kill |
| 170.77 | 5.6 | First pickup on screen |
| 173.03 | 7.9 | First damage |
| 173.40, 198.41, 268.80 | 8.2, 32.3, 99.2 | Focus pauses (test noise) |
| 183.57 | 17.4 | First pickup collected |
| 187.60 | 21.5 | First combo callout "x3 SWEET!" |
| 225.08 | 58.1 | "JACKPOT! +$11" |
| 227.05 | 60.0 | Sector 1 cleared: "WARPING TO SECTOR 2" |
| 228.79 | 61.7 | "Sector 2: Hornet's Nest" |
| 250.40 | 83.4 | First death |
| 272.71 | 102.2 | Second death |
| 302.26 | 129.2 | Pickup word "REPAIR" |
| 319.73 | 146.7 | Third death |
| 324.69 | 149.1 | Game over card: "NEW BEST!  1167", "SECTOR 2 REACHED", "YOU KEEP $81 (HALF YOUR FUNDS)" |

Totals: 149.1 s of play, 3 deaths, 61 kills, 15 pickups, 25 damage events, score 1167. No starbase appeared.

## Run 3: competent simple autopilot

Holds P the whole time, predicts enemy shots and side-steps, keeps off enemy bodies, collects pickups, flies into the starbase, buys the cheapest affordable item on screen, leaves. 1700 px/s finger. Did not use torpedoes.

| t (s) | game (s) | Event |
|---|---|---|
| 327.82 | | Tap 7: PLAY AGAIN |
| 327.94 | 0.0 | Gameplay starts; fire 0.07 s, first shot 0.12 s |
| 331.01 | 3.2 | First kill; first pickup on screen |
| 336.43 | 8.6 | First pickup collected |
| 353.44 | 25.6 | First damage |
| 387.89 | 60.0 | "WARPING TO SECTOR 2"; 389.6 "Sector 2: Hornet's Nest" |
| 413.14 | 85.3 | Starbase on screen: "★ SHOP — TOUCH TO ENTER ★" |
| 414.34 | 86.5 | Pickup word "POWER UP!" |
| 424.18 | 96.3 | Shop opens (funds $189): "★ STARBASE SHOP ★", "FUNDS: $189", "What would you like to buy today?", 12 items with name, one-line description and "BUY  $n" (list in texts.jsonl), "✕  LEAVE STARBASE" |
| 426.79 | | Tap: BUY $80 (HULL REPAIR, cheapest). Shopkeeper: "You and I, we are going to be great friends.", "PURCHASED!"; the repair button then reads "100%" |
| 428.91 | | Tap: LEAVE. "GET READY" + countdown, "SAFE TRAVELS", "GO!" at 431.67 |
| 463.84 | 128.1 | "WARPING TO SECTOR 3"; 465.54 "Sector 3: Crosswinds" |
| 494.98 | 159.2 | "RED ALERT", "METEOR FIELD AHEAD" |
| 497.98 | 162.2 | Second shop (funds $197): "Step right up — credits in, firepower out!". BUY $80 tapped again, LEAVE |
| 529.96 | 186.4 | First death (sector 3) |
| 566.05 | 219.9 | Third shop (sector 3 replayed, funds $144). Cheapest affordable was "BUY  $140" (TORPEDO REFILL), scrolled below the visible list; the tap landed on the "LEAVE STARBASE" bar, the shop closed, funds stayed $144 |
| 610.71 | 258.8 | "WARPING TO SECTOR 4"; 612.46 "Sector 4: Carpet Run" |
| 638.34 | 286.3 | First boss on screen: "HORNET QUEEN", "BEAM +2! HOLD IT ON THE BOSS" |
| 641.65 | 289.6 | Second death |
| 664.09 | 309.5 | "+1 TORPEDO" |
| 670.66 | 316.0 | Third death |
| 675.63 | 318.4 | Game over card: "NEW BEST!  2127", "SECTOR 4 REACHED", "YOU KEEP $211 (HALF YOUR FUNDS)" |
| 678.74 | | Tap: MAIN MENU |
| 678.83 | | Start screen opens with a last-run card: "RUN OVER", "SCORE  2,075", "Reached sector 4", "Not ranked: this run started offline.", "CLOSE"; footer "★ BEST RUN  2127 ★" |

Totals: 318.4 s of play (under the 8 min cap), 3 deaths, 102 kills, 60 pickups, 35 damage events, score 2127, 3 shop visits, 2 purchases.

## Facts noticed while recording (no advice)

- Session taps in total: 13 (1 NEW GAME, 2 PLAY AGAIN, 4 RESUME after focus pauses, 5 in shops of which one meant for BUY hit LEAVE, 1 MAIN MENU).
- A run never ended in a "quit": all three ended in game over; the 8 min cap was not reached.
- The game over card of run 3 says 2127; the start screen's RUN OVER card for the same run says "SCORE  2,075".
- Enemies, shots and coins of the finished run stay visible and moving behind the GAME OVER card.
- The CONTINUE button is shown greyed out on a first launch.
- A debug text line appears on the pause screen under its buttons: "phys ok  stalls 0  ticks 60/s  ship 1/1" (debug build; not checked in a release build).
- At 1178x2556 the starfield background shows a horizontal edge at about half height and a lighter band below it (visible in every play frame).
- Log: 3 engine errors `Condition "!is_inside_tree()" is true` (node.cpp:902 `can_process`), each at a PLAY AGAIN / MAIN MENU scene change. No SCRIPT ERROR lines.

## Not verified

- Store build behaviour on a phone: name prompt on first launch, safe area insets, haptics, real audio, phone frame rate.
- Exact first-enemy time for runs 2 and 3.
- Whether a pickup counted as "collected" was always collected (counted when a pickup left the tree within 110 px of the ship).
