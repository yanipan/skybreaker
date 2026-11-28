# Boss concepts, art director review (28/11/2026)

Reviewer role: art director (skills game-art-director, character-design, art-consistency). Read: `ART_BIBLE.md`, `BOSS_BIBLE.md` (sections 1, 2, 4, 7), `concept_sheet.jpg`, the six concepts, the prompts in `prompts/`, `playership.png`, 8 enemy sprites, `boss1/2/6.png`, `all_stills_sheet.jpg`, and the code the bible cites (`Boss.gd`, `EnemyBullet.gd`, `Pickup.gd`, `Player.gd`).

Every judgement below comes from the pictures or from measurements, not from the bible's own verdicts. Mock-ups were built with a throwaway script and are not saved in the repo: each concept cut out of its navy background, scaled to its real `boss_size` on the 816 x 1452 field, with `playership.png` at its drawn size (118 units), six enemies at their rolled sizes, the five boss bullet styles in their code colours and radii, and gold coins. Also made: grayscale versions, a 96 px black silhouette lineup next to the old boss sprites, colour-share counts by hue, and each driver mood scaled to 160 px.

## Scores

| Item | Score | One line |
|---|---|---|
| Hornet Queen sprite | **6/10** | Best silhouette and charm, true to a1_1. Its yellow is the coin's yellow, the wings drifted to cream, the engine flames point the wrong way, and it is the least detailed object on the field. |
| Iron Tortoise sprite | **4/10** | Plates read as targets, but it has two faces, no dominant colour, a porthole hatch that looks like a window, misplaced parts, and a flat mid-grey value in grayscale. |
| Null Archon sprite | **5/10** | Most boss-like and best weak point, but it is a front elevation with a floor glow (wrong view), the eyes glow (breaks rule 5), the cyan is off palette, and its cyan matches the SPARK bullets. |
| Zuzu mood sheet | **8/10** | On model with a1_1, three moods read at 160 px. |
| Bolo mood sheet (v2) | **7/10** | Good grandpa. Orange ear disks copied from Zuzu, and he does not match the tortoise head on the ship. |
| Archon mood sheet | **6/10** | On model, but five-finger gloves, glowing eyes, a hover glow under a bust, and the moods live in the hands, which a bust crop cuts off. |
| **Direction as a whole** | **5/10** | The character direction (faces, drivers, gags, voices) is right. The sprite render register is wrong for the playfield, and three bible rules fail on the first three bosses. |

## What the images show, question by question

### 1. Style lock (outline, shading, palette, light)
- **Outline:** passes. Measured 11 to 19 px at 1254 px, about 0.9% of the long side (bible 0.7%), navy, closed. With the game's 3 px cel shader on top it will double, as section 4 already warns.
- **Shading steps:** mostly base, one shade, one highlight. Archon's slate uses 3 to 4 panel tones, so it is closer to the enemies than to Kai.
- **Light:** highlights are top-left on all three, but the shading is left-right symmetric (stripes, shell, fists). The bottom-right shade is weak everywhere. This is a generator habit, not a rule break.
- **Palette drift, sampled:** Hornet body `#FED026` (asked `#FFD93D`). Hornet wings came out warm cream `#E5C7B1` (asked "pale see-through white-blue"). Tortoise plates `#FE991B` (asked `#F2A03D`). Archon cyan `#00F8F9`, pure neon (bible cyan `#35E0FF`). Driver backgrounds `#2E2E75` / `#2A2D6C` instead of `#2B2F6B`, which will show a box edge on a flat frame.
- **AI tells:** perfect mirror symmetry, the same glossy sticker highlight on every part, rivets placed at random, the Hornet's engine flames pointing down (toward the front: the ship would fly backwards), the Tortoise's front plate melted into a curved band, a drill-like spike on its tail (rule 5 bans spikes as decoration), orange ear disks on the Tortoise's stone head that nobody asked for (carried over from Zuzu), and a gradient hover glow and neon bloom on the Archon (gradients are only allowed on glass and metal). Overall the three look like one generic "mascot sticker pack". The look is consistent, but it is the generator's house style more than Skybreaker's.

### 2. View
The playfield's language is a **true top-down plan view**: player ship, grunt, tank, bomber, shade, pulsar, hunter, jinker and the old bosses are all machines seen from straight above. In the concepts:
- **Hornet:** plan view for the body and wings, with the driver's face turned up to the camera. Works.
- **Tortoise:** plan view shell, with the head face turned up to the camera. Works.
- **Archon:** a front elevation. A ground-plane glow sits under it, its fists rest on a "floor", and the halo is drawn as a perspective ellipse. On the field it reads as a block standing at the bottom edge of a picture, not as something hovering over the player.

**One view for the set:** plan view from above, with the face or cockpit glass the only part turned toward the camera (the classic cute-shooter rule). No floor, no ground shadow, no hover glow, no horizon. Archon needs a new sprite under this rule: a square slab seen from above, the halo as a flat ring around the top edge, the face plate on the lower edge, fists to the left and right pointing down the screen.

### 3. Menace, and the jump from the enemies
- **Size is enough.** At 320 to 420 units the bosses are 2.5 to 3x the tank (110 to 154) and 5x a grunt. Size alone says "boss".
- **Rendering inverts the hierarchy.** In every shooter the boss is the most detailed object on screen. In the mock-ups each concept has less surface detail than a 66-unit grunt. The Hornet reads as a toy floating above a war, and the Tortoise as a sticker. Only the Archon holds its own, because it is mostly gunmetal like the enemies.
- **Too cute for the top of the age range.** The kid panel already told us Kai was "too cute, make her older and cooler" (ART_BIBLE section 5). The Hornet is the cutest image in the project, and it is the first boss every player meets.
- **Should the 17 enemy sprites be redrawn? No, not as the default.** ART_BIBLE line 3 says the in-play sprites "are the style sheet and never change". Section 10 forbids redrawing the player ship, and the player ship is in the enemies' style (glossy, panelled, plan view). Redraw the enemies into the concept look and the player ship becomes the odd one out, the key art (which composites the real sprites) breaks, and every store screenshot has to be re-shot. The cheaper and more consistent fix is to move the **bosses** halfway: keep the face, driver, shape and dominant colour, and render the hull in the player ship's language (see finding 1).
- **If the owner still wants the full cartoon field,** it is one release, never half and half:
  1. Lift the player-ship lock in the ART_BIBLE in writing.
  2. Make one style frame with player ship v2, grunt, tank, jinker and Hornet v2 together, and test it in `BossShot.tscn`.
  3. Draw all 17 enemies plus SHARD, sidekick, starbase and the pickups that sit beside them into a parallel folder `assets/sprites_v2/`, in order of first appearance (grunt, dodger, swarmer, strafer, tank, bomber first: sectors 1 to 5).
  4. Draw the 8 bosses.
  5. Swap the folders in one commit.
  6. Re-shoot the store screenshots.

  Add a smoke-test check that fails when `assets/sprites/` mixes v1 and v2 (a manifest with a style tag per file). That is about 30 images on top of the boss plan's 46, plus the player-ship decision.

### 4. Weak points, bullets, coins
Test: the code's bullet colours and radii laid over each body at game size, also checked in grayscale.
- **Hornet:** magenta, cyan and purple read. The red-orange SHELL and ORB shots get lost on the orange stinger ring, the engine flames and the ear disks. **Gold coins nearly vanish on the yellow body:** coin `Color(1.0, 0.85, 0.20)` = `#FFD933` against the measured body `#FED026`. Coins scatter exactly over the boss when it dies, and the defeat gag throws "yellow pieces", so kids will chase debris. The weak point (orange ring at the stinger) reads as a gun muzzle more than as "shoot here".
- **Tortoise:** cyan and purple read on the green. SHELL and ORB shots melt into the amber plates. In grayscale the whole sprite is mid-grey, the same value as a bullet's glow, so it has the weakest value separation of the three. The plates work as targets because they are the code's amber target colour. The blue porthole hatch reads as a second cockpit, not as a target.
- **Archon:** the best bullet field (dark slate). Orange, purple and magenta pop, but **cyan SPARK shots disappear** on the cyan strips, eyes and lamp, and the bible gives it cyan square shots and a cyan beam on top. The chest lamp is the clearest weak point of the three: round, glossy, centred, at about (510, 759) in 1024 px against the beam origin at 819 (about 25 units off at size 420, acceptable).
- **Ahead in the set:** the moon-silver Void Reaper `#DCE3F5` will be the worst bullet background, because every boss bullet has a white core and a pale glow.

### 5. Silhouette collisions in the planned eight
In the 96 px lineup the new three are each distinct, and far clearer than the old seven, which are near-identical spiky blots. The planned set has three risks:
- **Hornet vs Hive Mother:** both bees, with a round body, antennae, wings and yellow in the stills (a1_1, a3_1). The lilac and the fringe only work in colour.
- **Tortoise vs Hive Mother:** the "hexagon dome" came out as a round blob with five bumps, so at 96 px it is a circle with lumps, which is also the Hive Mother's description.
- **Tortoise vs Skybreaker:** a round body with limbs around it. The Skybreaker's size (480) saves it in the fight, but not on a lineup or icon.

Also: Herald teal `#19B394` and Tortoise moss `#5FA84A` are close in grayscale, and Archon's cyan trim sits next to Herald teal on the colour wheel.

### 6. Driver mood sheets
- **Zuzu** matches the bubble bee in a1_1 (grey face plate, yellow helmet, ball antennae). At 160 px all three moods read at once.
- **Bolo** reads at 160 px (mustache, droopy brows, dizzy stars). He shares Zuzu's orange ear disks, which the prompt asked for, so the cast is starting to look the same. He does not match the stone-grey frowning head on his own ship.
- **Archon** matches `archon_sheet.png` and a5_2 in shape. The stills draw it bulkier, with round shoulders. At 160 px the moods are carried by the hands (stop palm, fists, wave), and a "bust cut at mid-chest" crop (section 4) removes them, leaving taunt and hit separated only by eye shapes.
- All three are front views (spec: three-quarter) and on slightly wrong backgrounds. Usable at comm size: Zuzu yes, Bolo yes, Archon only if framed to include the hands.

### 7. Bible rules and section 4 constraints
- **Rule 2 (dominant colour at least half the painted area) fails on all three:** measured Hornet yellow about 44%, Tortoise green 22% (green, grey and amber all about 22%), Archon slate 44%. The rule is not being produced, and nothing checks it.
- **Rule 3 (driver readable at full boss size) fails on the Tortoise:** Bolo's face is about 12 units on screen.
- **Rule 5 (no glowing eyes) fails on the Archon,** and the bible itself writes "cyan eye screens" into the prompt, which the generator always renders as neon.
- **Section 4 sprite spec vs pipeline:** the spec says 1024 transparent; the pipeline makes 1254 px RGB on navy `#1B1F4B`, a background only about 55 RGB steps from the navy outline. Glows (Archon halo, hover glow) are baked onto navy and will leave dark fringes on the bright sector backgrounds. The prompt asks for 85% fill; the results fill 98% (Archon's alpha box is 2 to 311 of 313 px), so the cel outline will touch the canvas edge, and size on screen will vary boss to boss.
- **Section 4, Tortoise parts:** asking an image generator to put three plates and four turrets on exact pixel points (302,495), (722,495)... will not converge. The bible's own measurement shows a 90 to 170 px miss on the first try.
- **Section 4, hitbox "must not change":** fine for the three tested, which are box-like. It forces the diamond, crescent and cone to be padded out with shards and broom fans, which is rule 1 (one dominant shape) fighting the hitbox. That trade needs an owner decision, not an art workaround.
- **Reference order:** sprites were made before their driver sheets, and the player ship was never uploaded as a reference, even though ART_BIBLE section 12 says every new in-play asset is checked beside it. The one driver made before its sprite with a sprite reference (Bolo v1) failed; v2 worked once the sprite was the reference.
- **Rule 1 test ("a 7 year old names each one"):** nobody can run it at the desk. Replace it with the scripted 96 px lineup plus three kids from the existing kid panel.

## Findings, ranked, each with a fix

1. **The bosses are rendered in a different game from the playfield.** Fix: a "mecha-cel" bridge, not an enemy redraw. Upload `playership.png` as reference 1 on every boss sprite job, and the approved boss master as reference 2 once one exists. Add to the prompt: *"Render the hull like the first reference image: a machine seen from straight above, gunmetal panels with panel lines, engine nozzles, bolts and armour edges, about the same detail per square inch as the first reference. The character lives in the face or cockpit; the body is a warship in the boss's colour."* Bible rule 6 gets the line: "Hull detail density at least that of `playership.png`; the boss is the most detailed object on screen."
2. **Mixed camera.** Fix, as a new bible rule: "All boss sprites are plan view from straight above, front pointing down. Only the face or cockpit glass turns toward the camera. No floor, no ground shadow, no hover glow, no horizon; engine flames point UP the picture (to the back)." Redo the Archon sprite: *"a square slab seen from straight above, its face plate on the lower edge tilted up toward the camera, the halo a flat ring hovering over the top edge, two mitten fists at its left and right sides pointing down the picture."*
3. **Hornet yellow is coin gold.** Fix: body yellow to a paler lemon `#FFE45C`, charcoal stripes at least 45% of the body, wings forced pale white-blue (*"wings pale icy white-blue #DDEBFF, see-through, no cream, no yellow"*). Defeat debris in charcoal and wing white, never yellow. Bible rule 9 gains: "No boss body colour within 25 hue degrees and 15% lightness of coin gold `#FFD933`, unless stripes break it up." Check in `PickupShot.tscn` beside a gold coin.
4. **Body colours swallow the shared bullets.** Fix, as a bible rule with a script check: "At least 70% of a boss's painted area differs from every bullet it fires by 40 or more hue degrees or 30% lightness." The signed-shot colour is chosen against the body, not the other way round. Concretely: Archon shots go orange-white or magenta, not cyan (its beam can stay cyan with a white core). Tortoise never fires SHELL or ORB red-orange over its amber plates (use purple pebbles). The Void Reaper gets a dark cockpit band and dark bullets with no pale glow. The Hornet's stinger ring moves from orange to cyan so it stops matching its own shots and flames.
5. **Two faces on the Tortoise, unreadable driver.** Fix, as a bible rule: "One face per boss. Either the ship is the character, or the driver sits in a cockpit at least 25% of the sprite width. Never both." Tortoise v2: the head IS Bolo (mustache, droopy brows, green skin), and the glass dome and porthole are removed. Weak-point hatch: *"a round amber lock plate with a keyhole-free bolt ring, not glass, not a window"*.
6. **Part positions cannot be hit by prompt.** Fix: generate the Tortoise shell **without** plates and turrets (*"plain moss-green hexagon shell, no plates, no cannons, smooth flanks"*). Draw the plates and turrets as separate sprites (`boss2_plate*.png`, `boss2_turret*.png`, already listed as optional) that `BossPart` places at the code positions. This also gives the SHELL CRACKED gag real art. Same rule for any future multi-part boss, including the Skybreaker's locks.
7. **Rule 2 and the size rule are unmeasured, so they drift.** Fix: replace "covers at least half" with "dominant hue is the largest hue group, at least 35% of painted pixels excluding outline, no other hue over 25%". Add a check script (cut-out, crop to alpha box, pad to 1024 with the body at exactly 88% of the long side, hue shares, 96 px lineup) that runs on every candidate before a human looks at it.
8. **Background, glows and cut-out.** Fix: generate sprites on flat `#FF00FF` per ART_BIBLE section 8, except the Crystal Prism and Hive Mother (pink and lilac), which go on flat `#00FF00`. Prompt: *"no glow, no bloom, no light halo around anything; glowing parts are flat bright colour with a white highlight"*. Engine glow and lamp pulse are added in code (additive sprite or `modulate`), as the bullets already do. Driver sheets: recolour the background to exactly `#2B2F6B`, or cut them out.
9. **Silhouette collisions ahead.** Fix before drawing:
   - Hive Mother: no wings visible from above and antennae folded flat, so her silhouette is a pure fuzzy disc. Reference her fringe as *"a scalloped cloud edge"* so it survives at 96 px.
   - Tortoise: *"six straight sides with clear corners, a hexagon you could cut with scissors"*.
   - Herald: move the teal toward blue-green `#14A6B8` and away from moss.
   - Run the 96 px lineup with every new boss against the drawn ones, and a 3-kid blind naming test before the set is locked.
10. **Generator bleed and broken face rules on the drivers.** Fix:
    - Every new driver gets one prop no other cast member has (Zuzu keeps the ear disks; Bolo gets a knitted cap or round spectacles, not headphones).
    - Archon eyes: *"matte pale blue-grey screen eyes #9EB4C8 with dark navy pupils, not lit, no glow"*, together with the mitten line from the sheet: *"two-part mitten hands, one thumb, no fingers"*.
    - Driver sheets: *"three-quarter view, chest up, both hands raised near the face so the gesture stays inside a square bust crop"*.
    - Make each driver sheet **before** its sprite and use it as the sprite's driver reference.

## Verdict

**Go on with named changes, but not to the other five yet.** The character layer (drivers, moods, gags, the one-character-per-boss story fix) is approved as a direction. The sprite layer is not.

Gate before the remaining five bosses:
1. Amend the bible with findings 1, 2, 3, 4, 5, 7 and 8.
2. Make Hornet v2 (mecha-cel, new yellow, pale wings, flames up, cyan ring) and Archon v2 (plan view, matte eyes, non-cyan shots), both from `playership.png` as reference 1.
3. Make Tortoise v2 as a plain shell plus separate part sprites.
4. Put Hornet v2 in `BossShot.tscn` beside real enemies, coins and boss bullets, with the cel shader at 0 and at 1 px.
5. Get the owner's verdict on that screenshot, not on the concept sheet.

The enemies stay as they are unless the owner decides otherwise. If they decide to redraw, the one-release order in question 3 applies.
