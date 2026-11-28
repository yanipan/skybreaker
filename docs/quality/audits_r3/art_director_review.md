# Skybreaker art director review (round 3, 28/11/2026)

Reviewer role: art director (skills loaded: game-art-director, art-consistency, game-ui-design, character-design).

Limits, read first:
- I judged still frames only. No sound, no motion, no touch, no device. Anything about feel in motion is a guess.
- No personas were simulated. Where I say "a child will read X as Y", that is my judgement, not evidence.
- The story cutscene frames show a placeholder backdrop. I judged their caption panel, name tag and layout only. The new story art was judged from `docs/art/story/ref` and `docs/art/story/stills`.
- Evidence: contact sheets `docs/quality/after_r3/sheets/tall_1..11`, `small_6`, `tablet_6`, `tall-ja_1`, full frames `screens/tall/57`, `72`, `84`, motion stills `after/boss/tall/04_name_slam.jpg`, `after/rocks/stages_tall.png`, and the raw art in `assets/sprites`.

## Scores

| Area | Score /10 | One line |
|---|---|---|
| Consistency | 5 | Menus, Kai, Zibbo and the new icon set speak one cel language; the screen you play on speaks another. |
| Readability at phone size | 6 | HUD and buttons read well; bright background props and thin pickup icons fight the action. |
| Charm / identity | 7 | Kai key art and Zibbo carry real identity; it stops at the start screen and the shop. |
| Craft | 6 | Cel art is clean; asteroids, explosions and loader look like programmer art beside it. |
| **New story art** | **8** | Holds the Kai / Zibbo / start-art style well, Kai is on model, new cast belongs; fix Vex's borrowed cheek marks, Orbi's X eyes and Pepper's helmet. |

## Findings, most harmful first

Columns per finding: where, evidence, harm, fix, size, display-only, needs new art or code only.

### 1. Two art styles in one game: the cel menus vs the gritty painted play field
- Where: every gameplay frame (`tall_6` to `tall_10`), shop cards (`screens/tall/72_shop_top.jpg`), `assets/sprites/enemy_*.png`, `boss*.png`, `finalboss.png`, `shop/buy*.png`, `bg/*.png`.
- Evidence: Kai, Zibbo, the HUD, the buttons and `ui/icons_q/*.png` use the bible's look: navy outline, flat colour, one hard shade, top-left gloss. Enemies and bosses are dense, dark, painted "detailed mecha" renders with no navy outline. The shop shows painted square card icons (`buymissiles.png` etc.: rocket on galaxy, dome over ship) inside a card frame, while a matching cel set (`icons_q/missile.png`, `shield.png`, `beam.png`, `phaser.png`, `energy.png`, `repair.png`, `sidekick.png`, `speed.png`, `torpedo.png`) already exists and is not used there.
- Harm: the place the player spends 95% of the time looks like a different, more generic mobile shooter. The identity the start screen promises is not delivered in play. This is the most "AI-made" read in the game: the painted icons and enemies look like stock gacha and asset-store art.
- Fix: (a) shop cards: swap to the `icons_q` set, drop the inner square frame, show the icon at about 120 px on a 1290 wide screen. (b) enemies and bosses: add a 3 to 4 px `#0E1030` outline through a Godot canvas outline shader plus a light posterize, and lift their value one step so they sit closer to the cel look. (c) Long term: redraw enemies in cel style, starting with the five most common.
- Size: (a) quick, (b) medium, (c) large. Display-only: yes. (a) and (b) code only (icons exist); (c) new art. Note: the bible says in-play sprites never change; an outline shader keeps the sprite files untouched, so record it as a bible amendment.

### 2. Background props are as bright as the action, and they look like enemies and rocks
- Where: `tall_6` to `tall_10` (crystal cluster top left, blue planet mid screen), `tablet_6` (giant jellyfish over the control zone), `small_6` (`derelict_cruiser.png` top right), `after/boss/tall/04_name_slam.jpg` (wormhole ring and crystals).
- Evidence: `crystalline_shard_cluster.png` (hot pink and cyan), `bioluminescent_jellyfish.png`, `derelict_cruiser.png` and `crystal_sentinel_vortex.png` are drawn at full saturation and full value. The ice planet `ice_moon_aurora.png` has the same size and shape as the mega asteroid. On tablet the jellyfish fills a quarter of the screen behind the joystick and fire wheel. A hard-edged lighter navy band crosses every gameplay frame at about 55% height (`57_hud_midfight_pickups.jpg`, y about 1000).
- Harm: players aim at, or dodge, things that are not there. The cruiser reads as a big enemy. Enemy bullets (purple orbs) sit on purple and cyan props. The band reads as a seam.
- Fix: in code, put all `bg` props on one layer at 45 to 55% value, 30% less saturation and a small blur; cap their size at 35% of screen width; keep them out of the bottom 30% (control zone); fade the band edge over 200 px. Do not use cyan or red in props (those are hero and enemy colours).
- Size: quick. Display-only: yes. Code only.

### 3. Bosses are grim, and four of them are the same design recoloured
- Where: `assets/sprites/boss3.png`, `boss4.png`, `boss5.png`, `finalboss.png` (and `boss6.png`); seen in `89_boss_shell_plates`, `90_miniboss`.
- Evidence: boss3, boss5 and finalboss have demon-skull faces with glowing eyes. boss3, boss4, boss5 and finalboss share one spider-claw template; boss3 (orange) and finalboss (orange) are nearly the same picture. Character bible rule 4: "Friendly, not grim... no skulls, no glowing-eyed people". Vex is meant to be the comic face of the raiders.
- Harm: for 8 to 13 year olds this is the scariest art in the game and it fights the story tone (Vex's "my best ship!"). The finale does not look like a finale because the player has already met that shape twice.
- Fix: redraw boss3, boss5 and finalboss in the cel style with Vex's raider language (red, gunmetal, gold trim, a hat or feather motif) and a distinct silhouette each; no faces, a core or cockpit instead. Until then, keep them as they are; do not tint.
- Size: large. Display-only: yes. New art.

### 4. Asteroids and explosions are programmer art
- Where: `after/rocks/stages_tall.png`, `58_hud_combo_callout`, `63_torpedo_blast`, `87_boss_destroyed`, `99_ship_destroyed_lives_left`.
- Evidence: rocks are flat beige polygons with black crack strokes and a grey halo, no navy outline, no shade or highlight. Explosions are flat tan and brown discs with brown squares; the torpedo blast is a flat yellow disc with a grey blob.
- Harm: the two most frequent "reward" pictures (kills and torpedo blasts) look muddy and unfinished next to the glossy coin and Kai. Brown is not in the palette.
- Fix: rocks: `#0E1030` outline, warm grey base plus one hard shade bottom-right and one highlight top-left, cracks glow cyan `#35E0FF` at stage 3 (ties to the sky-crack motif). Explosions: palette only (white core, `#FFD23F`, `#FF8A1F`, navy smoke at 40% alpha), no brown, round chunks instead of squares.
- Size: medium. Display-only: yes. Code only (drawn in code).

### 5. Pickups use thin line icons in a different style from the icon set
- Where: `screens/tall/57_hud_midfight_pickups.jpg`.
- Evidence: weapon, beam, shield and health pickups are thin-stroke white glyphs (about 40 px on 1290) inside glowing rings. The coin pickup is good. The shop and HUD use chunky glossy icons.
- Harm: at phone size the four kinds blur together; colour alone tells them apart, which fails the bible's "shape before colour" rule and colour-blind players.
- Fix: draw the `icons_q` PNG inside each pickup disc at about 70% of its diameter; keep the ring colour.
- Size: quick to medium. Display-only: yes. Code only.

### 6. Enemies wear the hero's colours
- Where: `enemy_beamer.png`, `enemy_splitter.png`, `enemy_strafer.png` (cyan and ice blue), co-op frames `35`, `36`.
- Evidence: bible: hero side is sky blue plus orange, raiders red plus gunmetal. Three enemies are cyan or pale blue, close to `playership.png` and the cyan shots.
- Harm: friend or foe confusion, worse in co-op where a partner ship also flies.
- Fix: hue-shift those three into the red / magenta family with a modulate or a palette shader.
- Size: quick. Display-only: yes. Code only.

### 7. Type scale and contrast drift
- Where: `55_hud_sector1_start`, `70_sector2_entry`, `129_boss_sector_banner` (Title Case "Sector 1: First Contact"), `99_ship_destroyed_lives_left` ("2 LIVES LEFT" grey), `68_warp_sector_complete` ("COINS THIS SECTOR" small grey), `78_resume_countdown` ("SAFE TRAVELS" small green), result cards `47`, `48`, `104` ("Reached sector 3" grey).
- Evidence: every other heading is UPPERCASE; sector banners are Title Case. Secondary lines are about 22 to 26 px tall on a 1290 px screen in mid grey on navy.
- Harm: looks like two UI systems; the grey lines are hard to read on a phone in daylight.
- Fix: one type scale with four sizes (title, heading, body, caption), all UPPERCASE in the game UI, caption minimum about 30 px at 1290 wide, secondary text `#B9C3E0` or lighter (no mid grey).
- Size: quick. Display-only: yes. Code only.

### 8. Thirty-plus menu screens are the same template with no character
- Where: `tall_2` to `tall_5` (leaderboard, challenge code, co-op, errors, results).
- Evidence: each is a navy card, yellow title, yellow or blue buttons. Only the leaderboard empty state and game over show a small Kai coin. Errors use a stock warning triangle and a wifi glyph.
- Harm: generic. It reads like a UI kit, and the cast the bible builds (Orbi, Pepper) never shows up here.
- Fix: Orbi bust on errors and loading ("Kai, no signal"), Pepper on co-op screens, Vex on the challenge-code screen. The sheets in `docs/art/story/ref` already give the poses; cut them out.
- Size: medium. Display-only: yes. Needs art cut from existing sheets plus code.

### 9. Boot loader breaks the night-space rule
- Where: `03_boot_loader_title` (`tall_1`).
- Evidence: a lavender flat cloud bank, light purple sky, the ship with a semi-transparent second copy beneath it. Bible 8: "Start screen is night space, dark navy, never daytime blue."
- Harm: the first frame after the splash looks like a different game and the ghost copy looks like a bug.
- Fix: reuse the key art plate (`round2/keyart/plate.png`) with the sky-crack motif and the real ship; remove the duplicate.
- Size: quick to medium. Display-only: yes. Code only (plate exists).

### 10. Starbase sprite has English text baked in
- Where: `assets/sprites/starbase.png`, frame `71_starbase_arrival`.
- Evidence: the word "SHOP" and an X are painted on the station. Bible 10 forbids text in images; the game ships in 20 languages.
- Harm: English on the play field for 19 languages; also the most AI-looking sprite (spiky, cluttered).
- Fix: paint out the sign (a coin or a frog-head emblem instead).
- Size: quick. Display-only: yes. New art (small edit).

### 11. Boss sprite sits on top of the score
- Where: `84_boss_fight_bar`, `after/boss/tall/04_name_slam.jpg`.
- Evidence: the boss is drawn over SCORE and BEST, which are dimmed or covered.
- Harm: small, but it looks unplanned.
- Fix: HUD on a layer above enemies, or keep the boss's top edge below the HUD band.
- Size: quick. Display-only: yes. Code only.

### 12. HUD details that are busy at phone size
- Where: `57`, `84`.
- Evidence: the ship sits in a pale bubble with a "P" chip, orange pips and two bars under it; the fire wheel wedges are olive and moss green, outside the palette; "SHIELD" and "HEALTH" text is printed inside the thin bars with an outline.
- Harm: the hero ship is about 95 px tall on a 1290 screen and is crowded by marks; the muddy wedges lower the polish.
- Fix: drop the bubble fill to 15% alpha; move "P" into the wheel only; wheel wedges in palette tints (blue `#2A9DF4`, yellow `#FFD23F`, green `#5BC94A`) at 35% value; labels beside the bars, not inside.
- Size: quick. Display-only: yes. Code only.

### 13. New story art: small model breaks
- Where: `docs/art/story/stills/cutscene_00_intro_03_vex_on_screen.png`, `cutscene_00_intro_01_sky_cracks.png`, `docs/art/story/ref/pepper_sheet.png`, `vex_sheet.png`.
- Evidence and fix:
  - Vex has three short cheek strokes, Kai's identity mark (bible 4). Remove them from Vex in the sheet and the still.
  - Orbi has X eyes in still 1. Kids read X eyes as knocked out or dead. Use the happy-arc or round eyes from the Orbi sheet. The starry cap is not on the sheet; keep it only if it is a one-off joke for that line.
  - Pepper wears a cream cap-like helmet with headphones and a ball-tipped antenna. The bible asks for a big round helmet 1.3 times her head and a long scarf tail; the antenna and headset copy Kai's silhouette. Make the helmet round and oversized, remove the antenna, lengthen the scarf.
  - Vex's hat is about 1.3 times his head, not twice. Enlarge it; the hat is his whole silhouette.
  - Kai in the stills has fuller, wavier hair and a weaker top tuft than `kai_full_still.png`. Push the spiky tuft back.
  - Archon's halo reads as an angel. A flat ring or antenna crown would keep "cold machine" without the religious read.
- Size: medium. Display-only: yes. New art (regenerations from the sheets).

### 14. Publisher splash uses a look the bible forbids
- Where: `01_boot_splash_mascot`, `assets/sprites/brand/shimmy_mascot.png`.
- Evidence: soft 3D plush render without outline (bible 10 lists "outline-free soft 3D").
- Harm: low; it is the publisher brand and plays for under 2 seconds.
- Fix: none required. If a cel version of the mascot exists for other products, use it here.
- Size: quick. Display-only: yes. New art (optional).

## New story art verdict
8/10. The two stills and five sheets hold the start-screen style: the same navy outline weight, flat cel shade, top-left light, palette and face construction. Kai is on model in both stills (goggles up, headset on her left ear with the cyan ball, cyan streak on the viewer's left, star patch, orange collar tabs, white cuffs, warm brown skin, blush strokes, five fingers). Orbi, Vex and Archon belong to the same world and have strong silhouettes. Pepper is the weakest fit (finding 13). The backgrounds use lighter lines and less saturation as the bible asks. Once it is in, the story art will be the best-crafted part of the game, which makes finding 1 even more visible.

## Already good: do not touch
- Start screen key art (`ui/keyart_start.png`) and the SKYBREAKER logo with the star: the strongest identity asset in the game.
- Kai portraits (`pilot/kai_portrait_*.png`) and `kai_full_still.png`: on model, readable at 60 px on the game over and victory cards.
- Zibbo set (`shop/keeper_idle/happy/sorry.png`): charming, no cash imagery, reads at shop size.
- The `ui/icons_q` set: one consistent language; use it more, not less.
- Button colour roles: yellow primary, blue secondary, red leave or destructive, navy outline secondary. Keep them everywhere.
- The rounded UPPERCASE UI font, and the Japanese fallback that keeps the same weight (`tall-ja_1`).
- Story caption panel: speaker chip in each character's colour (KAI blue, ORBI yellow, VEX red, PEPPER orange, ZIBBO green) and a matching panel border.
- `playership.png` and `sidekickship.png`: clean, readable, and the colour anchor for the whole cast.
- Coin pickup and coin icon (gold, stamped star), the victory card with the gold frame and three stars.
- The guide callouts (yellow outline box plus arrow): clear and in style.
