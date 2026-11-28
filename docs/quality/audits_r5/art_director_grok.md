# Art director review, Skybreaker

Simulated personas are hypotheses, not evidence. Nothing below is a made-up player. It is what the still frames show.

Judged from still frames only. No sound, no motion feel, no touch. The game was not run.

Style checked against the locked Arcade Cel bible: navy outline `#0E1030`, hard cel shade, top-left light, night navy backgrounds, Kai and Zibbo costume rules, chunky icons.

Frames used: tall phone sheets `tall_1.jpg` through `tall_11.jpg`, tablet sheets `tablet_1.jpg` through `tablet_3.jpg`, story plates in `docs/quality/after/story`, boss talk frames in `docs/quality/after/boss/talk_*`, last-boss locks in `docs/quality/after/locks`, the first-run guide and fight frames in `docs/quality/after/final/after`, the AFTER halves of the art round sheets, and the HUD grids in `docs/quality/after/clarity2`. Hebrew, Japanese, and German menu sheets were included. Older pair sheets and older review files were not opened.

## Scores

| Area | Score / 10 |
|---|---|
| Character consistency | 6 |
| Palette | 6 |
| Type scale and spacing | 6 |
| Icon style | 6 |
| How much looks generic or machine-made (10 means none) | 5 |
| Bosses as a set | 5 |
| Story pictures in the game | 7 |
| Fight screen readability | 5 |

Character consistency is a 6. Kai holds together. Warm brown skin, cyan streak on the viewer's left, orange goggles, white headset, yellow star, three cheek strokes. That is true on the title art and on most story plates. Zibbo holds between the shop bust and the story plates (green, round, purple vest, brass goggles). The rest of the cast drifts. Orbi is a finned ball in the intro and a ball with arms and a yellow star in the toaster plate. Pepper is a girl in the story and a small orange craft on the pickup. Boss drivers often do not match the machine they sit on.

Palette is a 6. Menus, Kai, the player ship, coins-as-gold, and the cyan sky cracks sit in the locked set: navy, gold, cyan, Kai blue, threat red. Bosses add one strong hue each, which is fine when the outline stays navy. The regular enemy pack uses every neon at once. Some story rooms and the boot loader go lavender and daytime blue. The bible asks for night space.

Type scale and spacing is a 6. One rounded sans. Yellow titles, white body, black label on the gold button, navy panels. English, German, Hebrew, and Japanese menus mostly hold their boxes. Hebrew story puts the name tag on the right and mirrors the skip control. Japanese story wraps to four lines without leaving the box. The fight breaks the scale. A sector title, a boss name, a full-width bark, and a score all want the same top band. German and Hebrew weapon names on the fire wheel are tight but still inside the wedges.

Icon style is a 6. Shop icons and pickup bubbles share a circle, a dark rim, and a label pill. That matches the bible better than a glossy 3D set would. The coin does not. Three different drawings are all labeled COIN. The torpedo button, the shop rocket, and the pickup rocket are close but not one drawing. Pepper's pickup is not Pepper.

Generic or machine-made is a 5. The UI chrome looks decided. The story plates and the new bosses look like two batches from one generator each. Story faces share one eye recipe, one smile, and the same sparkle stars. Bosses share one front view: a face in the middle, guns to the sides, orange nozzles, flame stacks on top. The regular enemies look like a painted sprite pack from another game. Half the hero art still looks batch-made.

Bosses as a set are a 5. Eight talk-frame bosses plus the last-boss lock sequence. Silhouettes read at phone size, which is the hard part, and they share a template. Materials do not: fur, crystal, crescent station, horn, hex tank, wasp, gun brick, round red face. Drivers do not match four of the machines. The four gold locks on the Skybreaker are the best idea in the set. The score sitting on the body keeps the set from looking finished.

Story pictures are a 7. This is the strongest art in the game. Plates are full, captions sit in a steady box, speaker colors stay put (Kai blue, Vex red, Orbi gold, Zibbo green), and Hebrew and Japanese fit. Marks come off for bosses that do not match the fight, for a few bible breaks (teeth, glowing eyes), and for a sameness from plate to plate.

Fight readability is a 5. A quiet sector is clear. The player ship in its bubble, the shield bar, the health bar, and the fire wheel all read. A boss entrance does not. The top third is lives, score, boss, name, bark, and often a second callout. Pickup labels disappear under the sector title. Low-health red edge is a good signal. The gold locks read when the HUD is not on top of them.

## New bosses and the older enemy sprites

The new bosses clash with the older enemy sprites. The bosses are flat cel: thick dark outline, hard shade, one face, few colors. The older enemies are dense painted sprites: filigree, glows, skulls, crystal wings, many hues. They do not share outline weight, shading, or mood.

You can see both languages in one frame. `docs/quality/after/locks/tall/02_two_locks_broken.png` puts the round red Skybreaker next to a flaming painted ship and a purple crystal. The title screen does it too. `docs/quality/after_r5/screens/tablet/04_start_first_launch.jpg` puts cel Kai and the cel blue ship next to small painted escorts. The full enemy set is `docs/quality/after/artround/after/tall/04_enemy_lineup_hero_partner.jpg`.

The AFTER half of `docs/quality/after/artround/sheet_tall_boss.jpg` still shows a flaming many-limbed ship in the boss slot. The named last boss in the locks frames is the round red Skybreaker. If that flaming ship is still spawned anywhere, it is a third design. It is grim, it has glowing mass, and it should not ship.

Is the clash acceptable to ship? As a queued art debt, yes. As a finished look, no.

The new bosses are the right direction. They read faster than the old pack, and they sit closer to the locked bible. Holding the whole free game for a full enemy redraw is the wrong call. The old enemies still read as targets. Ship with the enemy pass written down as the next art job.

Two things on the new art are not acceptable to ship as they are. The score and the lives panel sit on the boss, so the thing you shoot is partly hidden. Hive Mother is a furry ape face while her driver is a bee. Those are small fixes on the new work. Do them before release. Leave the broader enemy redraw for the next pass.

## Ranked findings

### 1. Two art languages in one fight

Frame: `docs/quality/after/locks/tall/02_two_locks_broken.png`. Also `docs/quality/after/artround/after/tall/04_enemy_lineup_hero_partner.jpg` and `docs/quality/after_r5/screens/tablet/04_start_first_launch.jpg`.

Harm: The hero, the ship, and the new bosses are cel. The things you shoot most of the time are a painted pack with glowing eyes and grim shapes. The bible forbids grim lighting and glowing eyes. The first screen already shows the split.

Fix: Keep the new boss outline and the three-tone cel. Redraw the enemy set to that outline (`#0E1030`), one shade and one highlight, no skulls, no glowing irises. Until that pass, do not spawn the flaming many-limbed ship from the AFTER boss sheet.

### 2. Score and lives cover the boss

Frame: `docs/quality/after/boss/talk_tall/01_boss1_entrance.jpg` (white score drawn on the wasp). Also `docs/quality/after/locks/tall/01_start_four_locks.png` (dark score pill still on the right turret, lives panel on the left shoulder). Hebrew makes the same overlap: `docs/quality/after/boss/talk_tall-he/04_boss3_entrance.jpg`.

Harm: The face, the shell plates, and the gold locks are the targets. The HUD sits on them. The bark bar is full width, so the top third is lives, score, sprite, name, and dialogue at once.

Fix: Shrink every boss so the whole sprite sits under the lives panel and the score pill, with a clear gap. Use one score treatment, the dark pill, never raw white type on the art. Make the bark a one-line chip under the health bar, and remove it when the first shot is fired.

### 3. Story bosses are different characters from the fight bosses

Frames: `docs/quality/after/story/1290x2796/05_cutscene_01_act1_01_vex_practice_ship.jpg` (cute yellow bee) against `docs/quality/after/boss/talk_tall/01_boss1_entrance.jpg` (black wasp battleship). `docs/quality/after/story/1290x2796/07_cutscene_01_act1_03_pepper_follows.jpg` (animal turtle) against `docs/quality/after/boss/talk_tall/02_boss2_entrance.jpg` (hex tank with a mustache). `docs/quality/after/story/1290x2796/21_cutscene_06_ending_01_locks_open.jpg` (sleeping round station, no gold locks) against `docs/quality/after/locks/tall/01_start_four_locks.png` (face with four gold locks).

Harm: The picture the story promised is not the fight. A player cannot point at the Hornet Queen, the Iron Tortoise, or the Skybreaker and say it is the one they just saw.

Fix: One model sheet per boss. Paint the story plate from the fight sprite. For the Skybreaker, show the same four gold locks in the story, closed and then open. For the Hornet Queen, use the fight wasp, not a second bee. For the tortoise, use the hex tank, not a second animal.

### 4. Three coins, and Pepper is a drone

Frame: `docs/quality/after/artround/after/tall/05_pickups.jpg`.

Harm: Three drawings are labeled COIN: a gray disc, a gold star coin, and a blue sparkle disc. The bible says the coin is one round gold shape with a stamped star, so it never reads as the star icon. Pepper's pickup is an orange craft. In the story Pepper is a girl in an orange cap (`07_cutscene_01_act1_03_pepper_follows.jpg` shows Kai talking to her, and the shop calls the sidekick Pepper). The icon and the person do not match.

Fix: One gold star-stamped coin, in two sizes only. Recolor the blue and gray drops so they are not labeled COIN, or remove those labels. Draw Pepper's pickup as her helmet and orange cap at 48 px, same outline as the shop icons.

### 5. Hive Mother breaks the boss set

Frame: `docs/quality/after/boss/talk_tall/04_boss3_entrance.jpg`.

Harm: Fur, a soft edge, and an angry ape face. The driver chip is Mimi, a small bee. No other boss uses fur. The face reads grim next to the cel tanks. The driver and the machine look unrelated.

Fix: Redraw as a hex metal hive in the same line weight as the Hornet Queen. Put a bee face in the center, the same face as the Mimi chip, scaled up. Drop the fur.

### 6. Boss barks stay in English, and one line vanishes

Frames: `docs/quality/after/boss/talk_tall-ja/11_final_entrance.jpg` (Japanese HUD, English line "Little stars... the locks... help me!"). `docs/quality/after/boss/talk_tall-he/04_boss3_entrance.jpg` (Hebrew boss name and HUD, English line "Hello, little egg! Come sit!"). `docs/quality/after/boss/talk_tall/09_defeat_gag.jpg` (muted purple line on the orange burst).

Harm: The talk window is the new boss feature. In the two non-English fights checked here, the sentence the driver says is still English. On the defeat burst the reply is the wrong color for the background, so the joke does not read. Story captions do not have this problem. Hebrew and Japanese story boxes are translated and they fit.

Fix: Run the boss lines through the same strings as the story. Keep the speaker name in the locale, or keep a proper name and translate only the sentence. Draw bark text in white on a solid navy panel. Do not lay type on the explosion.

### 7. The controls guide is two pictures at once

Frame: `docs/quality/after/final/after/tall/01_controls_guide.jpg`.

Harm: The yellow callouts are clear and they point at the right controls. Behind them the start screen is still visible: Kai, the ship, the sector line, a best-run number. The guide looks unfinished, and the ghost art fights the labels.

Fix: Put the guide on a flat `#1B1F4B` plate. Keep the yellow boxes, the ship chip, the wheel, and the torpedo chip. Drop the faded menu art.

### 8. Fight text stacks through the pickups

Frame: `docs/quality/after/final/after/tall/04_busy_fight_layers.jpg`.

Harm: "Sector 1: First Contact" is a large white line drawn through the pickup labels. PHASER, BEAM, and the sector name cannot be read together. The torpedo coach arrow also covers the ship. One frame is doing three jobs.

Fix: Show one banner at a time. Park pickup labels below the banner, or hide the sector line once a pickup is on screen. Keep the coach arrow off the ship sprite. Shorten the sector line to the sector number while icons are in the top half.

### 9. Story plates break the character rules they otherwise follow

Frames: `docs/quality/after/story/750x1334/09_cutscene_02_act2_02_zibbo_toaster.jpg`. `docs/quality/after/story/1290x2796/17_cutscene_05_act5_01_both_flat.jpg`. Same toaster plate at `docs/quality/after/story/1290x2796/09_cutscene_02_act2_02_zibbo_toaster.jpg`.

Harm: Zibbo's open mouth reads as white teeth plus a pink tongue. The bible allows a pink tongue only, no teeth. Orbi in that plate has arms and a yellow star. In the intro he is a ball with a visor and side parts. The act 5 plate gives the giant a face with glowing cyan eyes, which the bible forbids, and that face is not the fight Archon (`talk_tall/08_archon_entrance.jpg` is a gray gun brick with a green lamp).

Fix: Repaint Zibbo's mouth as one dark shape and a pink tongue. Lock Orbi as a ball with two side fins, no arms, no star. Repaint the act 5 eyes as flat cel with two white highlights, and use the fight Archon head so the rival matches the boss.

### 10. The tablet title button cuts Kai

Frame: `docs/quality/after_r5/screens/tablet/04_start_first_launch.jpg`.

Harm: On the tall phone, Kai's pose sits above the button. On the tablet the gold NEW GAME button crosses her waist and EXIT covers her legs. The hero pose is the point of the title art. The tablet crop hides it. The same tall plate is being scaled instead of reframed.

Fix: Make a tablet framing. Keep Kai's head, goggles, star, and boots fully visible. Place the ship beside her with a gap. Put NEW GAME and EXIT in the bottom band, clear of both figures.

## What already holds

Kai's costume is stable on the title art, the pause chip, the shop-adjacent portraits, and most story plates. Skin stays in the warm brown range the bible asked for. Menus are one system across the tall phone and the tablet, and German, Hebrew, and Japanese buttons mostly fit. The gold locks on the last boss tell the player what to shoot: four gold, then two, then the face clear. Flat rocks in the AFTER art round match the ship. Shop icons in the AFTER shop sheet are one family.

The publisher splash (`tall_1.jpg`, frame `01_boot_splash_mascot`) is a purple plush and a different product. That is fine for one card. The loader behind it (`03_boot_loader_title`) is a softer daytime sky and a gray ship. Bring that card back to night navy and the real player ship when the title art is reframed.

## Limits

Still frames only. Sound, shake, and touch were not judged. Boss lines were checked in English, Hebrew, and Japanese, not in all 20 languages. Finger counts and exact skin hex were judged by eye on the frames, not by sampling pixels. The flaming boss on the art round AFTER sheet may be a leftover capture. It is called out above so it is not missed if it is still in a sector.
