# Skybreaker boss bible, v0.1 (28/11/2026)

Status: DESIGN PROPOSAL. Nothing in the game reads this file and no game file was changed. Three concept bosses (Hornet Queen, Iron Tortoise, Null Archon) are drawn as a style test in `docs/art/bosses/concepts/` and shown on `docs/art/bosses/concept_sheet.jpg`; the other five wait for the owner's verdict on those.

Reads with: `ART_BIBLE.md` (how things are drawn, wins on line, shading and palette rules), `CHARACTER_BIBLE.md` (cast rules: friendly not grim, lines at most 7 words, never tease the player), `docs/story/STORY_RACE2.md` (locked story, section 5 says why each boss is fought), `docs/BOSS_DESIGNS.md` (engine pieces and older mechanic ideas), `scripts/Boss.gd`, `scripts/BossPart.gd`.

The problem today: the 8 in-game bosses are dark painted spider-mechs. Four share one template (boss3, boss4, boss5, finalboss: same legs, same thrusters, only the hue changes), three have skull faces (boss3 Hive Mother, boss5 Void Reaper, finalboss Skybreaker), and boss2 and boss6 have a single glowing eye. The story stills show the same bosses as cute cartoon characters with faces. The player meets one look in the cutscene and another in the fight. This bible makes them one character each.

---

## 1. Design rules for the set

1. **Silhouette alone names it, at 96 px.** Fill the sprite black, shrink it to 96 px wide, put the 8 side by side: a 7 year old must name each one. Each boss owns one shape that no other boss uses (table below).
2. **One dominant shape, one dominant colour.** The dominant colour covers at least half of the painted area. No two bosses share a dominant hue. **Nobody uses the hero's sky blue `#2A9DF4`** or anything that reads as it.
3. **A visible driver.** Every boss has a cockpit bubble or a face where its driver sits, on the front half of the sprite (the half that points down the screen at the player), big enough to read the driver's mood at full boss size.
4. **A weak point a kid can see.** One glowing, glossy, round or bracketed spot that says "shoot here". It is a cartoon battery, lamp, plate or lock, never a body part of a creature (no eyes, no hearts as organs).
5. **Menace that is fun, never grim.** Frowns, bossy brows, puffed cheeks, folded arms. No skulls, no teeth, no fangs, no claws, no spikes as decoration, **no glowing eyes** (eyes are painted or are flat screen shapes like Orbi's), no red angry slits, no dripping, no cracks that look like wounds.
6. **Same Arcade Cel look as Kai, Vex and the stills.** One closed navy outline `#0E1030`, base + one hard shade + one white highlight per colour, light from the top-left, glossy gradients only on glass, lenses, metal and engine glow (`ART_BIBLE.md` sections 1 to 3).
7. **Match the stills.** The shape of each boss follows how the story stills already draw it (table in section 2). Where a still's colour breaks rule 2 (two bosses in the same yellow), the colour moves and the still is noted for a touch-up, never the other way round.
8. **Nobody is hurt.** Defeat = the ship pops into sparkles and parts; the driver floats off in a clear bubble, grumbling or cheering. It always ends in the e2 picture: every boss in a bubble, cheering.
9. **Bullets are signed.** Each boss's shots have their own colour and shape so a kid knows whose shot it is. **No round gold or yellow bullet** anywhere: that is the coin's shape and colour (Pickup.gd).
10. **No text, numbers or symbols in the art.** Badges are a red disc with a cyan feather, nothing written.

### The set at a glance

| # | Boss | Sector | Driver | Dominant shape | Dominant colour | Weak point |
|---|---|---|---|---|---|---|
| 1 | HORNET QUEEN | 4 (mini 6) | Zuzu, Vex's robot bee | big **X** of four wings | lemon yellow `#FFD93D` | orange ring at the stinger base |
| 2 | IRON TORTOISE | 8 (mini 10) | Bolo, Vex's old robot turtle | wide flat **hexagon dome** | moss green `#5FA84A` | 3 amber plates, then the gold centre hatch |
| 3 | HIVE MOTHER | 12 (mini 14) | Mimi, the Hive Mother herself | fuzzy **circle** with a fringe edge | lilac `#C58BEF` | honey-glow belly patch |
| 4 | CRYSTAL PRISM | 16 (mini 17) | Lumi, the living crystal | tall **diamond** | rose crystal `#FF8FD0` | the one facet with the face |
| 5 | VOID REAPER | 19 (mini 21) | Dusty, the grumpy sweeper | **crescent C** with a broom fan | moon silver `#DCE3F5` | star lamp on the crescent tip |
| 6 | NULL ARCHON | 22 (mini 23) | Archon, the door guard itself | perfect **square** with a ring on top | slate `#4E5470` | cyan chest lamp |
| 7 | THE HERALD | 24 (first) | Tuba, the alarm bird | long **horn / cone** | teal `#19B394` | the bell mouth (glows while it puffs) |
| 8 | THE SKYBREAKER | 24 (last) | the Skybreaker giant | giant **circle ringed by arms** | raider red `#D7263D` + gunmetal | 4 gold locks (it is the victim, not the villain) |

### How the eight read in a lineup

- **Shapes:** X, hexagon, fuzzy circle, diamond, crescent, square, cone, ringed giant. Only two are round (Hive Mother, Skybreaker); they differ in edge (fuzz against hard panels), size (380 against 480) and the Skybreaker's arms.
- **Colours around the wheel:** yellow, green, lilac, pink, silver-white, slate, teal, red. Light and dark alternate in fight order (light Hornet, mid Tortoise, light Hive, light Prism, very light Reaper, dark Archon, mid Herald, mid-dark giant), so back-to-back acts never look alike.
- **Size grows with the story:** 320, 360, 380, 360, 400, 420, 400, 480 game units (`Boss.boss_size`, screen is 816 wide).
- **Faces:** bossy (Zuzu), sleepy (Bolo), loving (Mimi), vain (Lumi), grumpy (Dusty), strict (Archon), panicky (Tuba), sleepy-kind (Skybreaker). No two moods repeat.

### Where the stills disagree with this set (touch-ups, low priority)

| Still | Shows | This bible | Fix |
|---|---|---|---|
| a3_1, a3_2 | Hive Mother golden-yellow | lilac fuzz, honey only as drips | recolour her fur in the two stills (same yellow as the Hornet otherwise); e2 already shows her lilac |
| a4_1, e2 | Void Reaper crescent in gold | moon silver crescent, straw broom stays | recolour the crescent (small figure in both) |
| e2 | Herald as a gold horn on wheels, Crystal Prism blue-violet | teal horn with brass bell; rose crystal (as in a3_3) | recolour the two bubbles |
| a1_3 | Tortoise shell grey with orange plates | moss shell, amber plates, grey head | e2 already has it green; recolour a1_3 shell rim only if the owner wants |
| archon sheet, a5_x | Archon eyes as bright glowing cyan bars | flat cyan screen eyes, same shapes, less glow | keep the stills, draw in-game art flatter |

---

## 2. The eight bosses

Positions below use the sprite as the game shows it: the **front points down the screen** at the player; "top" is the back of the boss.

### 2.1 HORNET QUEEN (sector 4, mini-boss sector 6)

- **Driver: ZUZU**, a small robot bee of Vex's crew. **Bossy, buzzy, sulky.** The robot bee who floats off in the bubble in a1_1.
- **What it wants:** to be Vex's best blocker, put across the lane so Vex's hat lights its first star (i3 red wall, a1_1). Vex later calls it "only my practice ship", which Zuzu hates.
- **Silhouette and shape language:** a round striped body with **four wide wings in a big X**; round head and two ball antennae at the back, a short round-tipped stinger cannon at the front pointing down. Circles (friendly) plus the X (busy, fast). No legs.
- **Palette:** lemon yellow `#FFD93D` (body), charcoal stripe `#2E2B3F`, stinger orange-red `#FF6B3D`. Wings pale see-through white-blue with navy outline.
- **Cockpit / face:** a clear round glass bubble on the middle of the back; Zuzu's grey face plate and yellow helmet show inside, looking down the screen.
- **Weak point:** the glowing orange-red ring around the stinger base (front centre).
- **Signature shots:** yellow-and-charcoal **striped stinger darts** (pointed, never round), fired in threes; the light spread becomes short orange stingers.
- **Entrance gag:** zooms in too fast, overshoots past its spot, brakes with a wing wobble and backs up into place; Zuzu salutes.
- **Phase-change gag (33%):** Zuzu pulls a tiny pair of goggles down, the wings blur into fast motion lines and two baby hornets (the escorts the phase already calls) buzz out of a hatch.
- **Defeat gag:** the wings pop off like petals, the body splits into yellow pieces and puffs (exactly a1_1), Zuzu floats away in a clear bubble, arms folded, sulking.
- **In the lineup:** the only X, the only yellow, the smallest boss. First impression of the boss family: it must be the cutest.

### 2.2 IRON TORTOISE (sector 8, mini-boss sector 10)

- **Driver: BOLO**, Vex's oldest crew robot, a small green robot turtle with a screen face (the turtle in the e2 bubble). **Slow, proud, sleepy.**
- **What it wants:** to be the wall nobody passes, a shell across the moon-town lane (a1_3: "Watch me pass his Iron Tortoise").
- **Silhouette and shape language:** a **wide, flat rounded hexagon dome**, wider than tall, four stubby legs at the corners, head poking out at the front (down), short tail at the back. Squares and hexagons: solid, heavy, stubborn.
- **Palette:** moss green `#5FA84A` (shell), amber `#F2A03D` (the three plates and the centre hatch), stone grey `#9AA0B4` (head, legs).
- **Cockpit / face:** the big tortoise head has a frown (as in a1_3, painted eyes, never glowing); Bolo sits in a small glass dome on top of the head, half asleep.
- **Weak point:** first the **three amber plates** (left flank, right flank, front above the head), already built as `BossPart` targets; once they are gone, the **gold centre hatch** on top of the shell.
- **Signature shots:** fat, slow **amber pebbles** with a dark band (the shell volley) and green-grey darts from the leg cannons. Heavy and readable, never fast.
- **Entrance gag:** slides in so slowly that the WARNING card has time to blink twice; the head pops out of the shell last, with a big yawn.
- **Phase-change gag (SHELL CRACKED, already in the game):** the plates clatter off, Bolo wakes with a start and the four legs paddle fast like a cartoon run; the tortoise is suddenly in a hurry.
- **Defeat gag:** the whole shell pops off like a lid and spins away; Bolo floats out in a bubble in a striped vest, hugging himself, "Brr", holding a shell tile.
- **In the lineup:** the only wide flat shape, the only green. The heaviest-looking boss.

### 2.3 HIVE MOTHER (sector 12, mini-boss sector 14)

- **Driver: MIMI**, the Hive Mother herself, a big fuzzy mother bug. **Loving, bossy, cuddly.**
- **What it wants:** she guards the honey shortcut Vex took and sits on every round thing as if it were her egg (a2_3, a3_1). She wants to keep the player safe in her nest, forever.
- **Silhouette and shape language:** a **big fuzzy circle** with a soft fringe edge, tiny round wings at the back, two curly antennae, short arms holding a round honey egg. All circles: safe and soft.
- **Palette:** lilac fuzz `#C58BEF`, honey `#FFB938` (drips, egg, belly glow), cream face `#FFF1D0`.
- **Cockpit / face:** she is her own ship; her big soft-eyed face is on the front, looking down, proud and loving (a3_1 face).
- **Weak point:** a round honey-glow patch on her belly, just under the face.
- **Signature shots:** lilac **pollen puffs** (soft round clouds with a darker centre, radial) and honey **teardrops** (pointed tops, never round coins) in the spread.
- **Entrance gag:** drops in from the top like a ball, bounces twice, fluffs her fur up and waves at the player.
- **Phase-change gag (33%):** she puffs up to look twice as fluffy, cheeks go pink, and she hugs her egg harder. Three tiny bugs pop up around her and stare (a3_1 detail).
- **Defeat gag:** she bounces like a deflating beach ball, shrinks with a soft puff, then floats in a bubble hugging her egg, still smiling.
- **In the lineup:** the only fuzzy edge, the only lilac. Softest boss.

### 2.4 CRYSTAL PRISM (sector 16, mini-boss sector 17)

- **Driver: LUMI**, a living crystal, the boss itself. **Vain, sparkly, smug.**
- **What it wants:** to fill the crystal sky with mirror copies of racers so they fly the wrong way and crash (a3_3). Above all, to be the prettiest thing in the sky.
- **Silhouette and shape language:** one **tall diamond** (a long gem standing on its point), with three thin shards floating around it. Triangles, but polished and pretty rather than spiky: every point is slightly rounded.
- **Palette:** rose crystal `#FF8FD0`, pearl facet `#F4F1FF`, ice facet `#7FE8FF`.
- **Cockpit / face:** one facet carries Lumi's face, smug with a small frown (a3_3); the mirror copies have no face.
- **Weak point:** the face facet, outlined by a glossy pearl rim.
- **Signature shots:** pink **diamond shards** (radial) and a **rainbow spark** spiral (each spark a different pastel). Shards are narrow diamonds, never round.
- **Entrance gag:** shards fly in from all sides and click together; the face facet clicks in last with a sparkle and a wink.
- **Phase-change gag (33%):** it spins on its point like a top, splits light into a rainbow fan and two face-less mirror copies slide out beside it.
- **Defeat gag:** it cracks into a shower of sparkles; Lumi (a small crystal) floats in a bubble, admiring itself in a shard.
- **In the lineup:** the only tall shape, the only pink.

### 2.5 VOID REAPER (sector 19, mini-boss sector 21)

- **Driver: DUSTY**, a little old robot janitor with a cap and a mop-like moustache. **Grumpy, tidy, tired.** The "grumpy crescent broom ship" of a4_1.
- **What it wants:** to keep the giant's doorstep clean, which means sweeping every racer off it (a4_1).
- **Silhouette and shape language:** a **crescent moon "C"** open to one side, with a long broom handle across it and a straw broom fan trailing behind. Curves with one long line: lazy, swishing motion.
- **Palette:** moon silver `#DCE3F5` (crescent), straw `#E8B04A` (broom), plum `#6A4C9C` (Dusty's cap, cockpit rim).
- **Cockpit / face:** a round porthole in the thick middle of the crescent with Dusty's grumpy face and cap.
- **Weak point:** a small star lamp on the lower tip of the crescent (the a4_1 still has a star there).
- **Signature shots:** straw-yellow **sweep crescents** (thin arcs flying flat, never round) and grey **dust puffs** in a spiral.
- **Entrance gag:** sweeps in from the side, brushing the background stars out of its way; the swish clears the screen of leftover enemy shots (picture only, no rule change).
- **Phase-change gag (33%):** Dusty spits on his hands (no spit drawn, just the pose), flips the broom to the big side and starts sweeping twice as fast.
- **Defeat gag:** the broom snaps and the bristles fly like confetti; Dusty sweeps himself into a bubble with a hand brush and floats off grumbling, still sweeping the bubble's inside.
- **In the lineup:** the only open shape (the C), the lightest colour.

### 2.6 NULL ARCHON (sector 22, mini-boss sector 23)

- **Driver: ARCHON**, the door guard itself, a living door press (story ref `archon_sheet.png`). **Strict, lonely, proper.**
- **What it wants:** to flatten anyone who comes to the heart door alone, and it fights when Kai turns down its offer (a5_1 to a5_4). Its rule is "one pilot only"; it learns at the end that the rule was wrong.
- **Silhouette and shape language:** a **perfect square block** with rounded corners, a **ring (halo) on top**, two huge square mitten fists at the sides. Squares: authority, rules, a door.
- **Palette:** slate `#4E5470`, deep slate `#2B2F45`, cyan `#35E0FF` (edge strips, halo, eye screens). Cyan is only a line colour here; the mass is slate.
- **Cockpit / face:** its face plate on the lower front: two wide rectangular screen eyes under one heavy brow plate, a flat line mouth. Flat screen shapes, never glowing slits.
- **Weak point:** a round glossy cyan chest lamp under the face, which is also where the beam comes out (`Boss._pattern_beam` offset is 30% of the size below the centre).
- **Signature shots:** cyan **square tiles** (small rounded squares, its shape), the cyan sweeping beam (already its signature), and spark spirals recoloured to cyan-white.
- **Entrance gag:** drops down from above like a door slamming shut, a dust ring puffs out, and the halo lands on its head a beat later.
- **Phase-change gag (33%):** the brow plate drops lower, both fists come up (a5_3), and its edge strips blink like a "closed" sign without words.
- **Defeat gag:** the block swings open like a door, Archon floats out in a bubble and smiles for the first time (e2: "finally smiling").
- **In the lineup:** the only square, the darkest boss.

### 2.7 THE HERALD (sector 24, first of the pair)

- **Driver: TUBA**, a small round alarm bird living in the horn's mouthpiece, like a cuckoo in a clock. **Jumpy, loud, loyal.**
- **What it wants:** to guard the gold locks; it honks and fires at anyone near them (a5_4, "perches on the biggest lock, honking").
- **Silhouette and shape language:** a **long horn**: narrow at the back (top), flaring into a wide round bell at the front (down), with two puffed-cheek bulges on the sides. A cone: it points and announces.
- **Palette:** teal `#19B394` (horn body), brass `#E9A83B` (bell rim, bands), alarm red `#FF5A5F` (one round light on top, Tuba's crest).
- **Cockpit / face:** Tuba pops out of a round hatch at the narrow end; the horn itself has a cheeky face with puffed cheeks just above the bell.
- **Weak point:** the bell mouth, which glows red-teal while the cheeks puff up before a volley.
- **Signature shots:** teal **sound rings** (hollow rings that grow a little as they fly) for the radial, and brass-orange homing darts (already orange in `_pattern_homing`).
- **Entrance gag:** a honk is heard before anything is seen, then the horn rises; Tuba pops out of the hatch, honks twice, and ducks back in.
- **Phase-change gag (33%):** the cheeks puff to twice their size and the alarm light spins.
- **Defeat gag:** the horn lets out a long sad deflating honk and folds like an accordion; Tuba pops out in a bubble, then toots happily (e2: "the Herald, tooting").
- **In the lineup:** the only cone, the only teal.

### 2.8 THE SKYBREAKER (sector 24, the finale)

- **Driver: the SKYBREAKER giant** itself (`skybreaker_sheet.png`). **Sleepy, huge, gentle.** It is not the enemy: its own gold locks pin its arms and fire on their own (a5_4).
- **What it wants:** to wake up and break the sky open. The player fights to free it (STORY section 5).
- **Silhouette and shape language:** a **giant round body ringed by long folded arms**, a wide visor of round lights, the round heart door with two openings on the chest. The largest boss, the only one with arms wrapped around itself.
- **Palette:** raider red `#D7263D` (panels), gunmetal `#5A6078` (body), gold `#FFC23D` (the locks and trim). Locked by the stills.
- **Cockpit / face:** the visor of round lights: sleepy half-moons while locked, a curved smile when free (e1). Never glowing eyes; they are lamp rows.
- **Weak point:** the **four gold lock cores** (two on the arms, one on each side of the heart door), joined by thick gold bars; turrets sprout from them in the last third (a5_4).
- **Signature shots:** the locks fire **red-gold bolts** (short capsules, red with a gold rim, never round gold balls). The giant itself fires nothing.
- **Entrance gag:** the visor flickers from snoring to awake, it yawns, then the locks glow and start firing; the giant looks embarrassed and gives a tiny sorry shrug.
- **Phase-change gag (THE LOCKS FIGHT BACK!, already the banner):** turrets sprout from the locks, the giant winces and pulls at the bars; the bars hold.
- **Defeat gag:** the last lock bursts into gold confetti (e1), the bars fall away, the visor curves into a smile, and one big hand cups the blue ship and the red pod side by side.
- **In the lineup:** the biggest, the only one with arms, the only red.

---

## 3. Voices

Rules (from `CHARACTER_BIBLE.md` rule 5 and 6, tightened): at most **6 words** per line, plain present or past tense, no idioms, no puns, no insults, **never tease the player's skill** (the life-lost line boasts about the boss or helps the player). Each driver has one verbal habit, like Vex's "first". Sounds such as "Bzz", "Hmmm", "Shoo" and "Honk" are sound words: translators use their own language's sound (Hebrew בזזז, Japanese ブーン), not a transliteration.

Line slots: 1 entrance, 2 taunt, 3 hit reaction, 4 phase 2, 5 second taunt, 6 player loses a life, 7 defeat, 8 ending (e2 bubble cheer).

### ZUZU (Hornet Queen)
- **Voice:** robot child, about 9, high and buzzy, fast, a bossy little captain. Reference word: **"bossy hall monitor"**. A light robot filter with a buzz under the voice.
- **Habit:** every line starts with **"Bzz!"**.
1. "Bzz! Hornet Queen ready! Lane closed!"
2. "Bzz! My stingers are super fast!"
3. "Bzz! Hey! My shiny wing!"
4. "Bzz! All wings, full speed!"
5. "Bzz! Captain Vex will love this!"
6. "Bzz! Did Captain Vex see that?"
7. "Bzz... Practice ship? Not fair!"
8. "Bzz! Hooray for the new sky!"

### BOLO (Iron Tortoise)
- **Voice:** old robot, about 70, very low and slow, long pauses, warm. Reference word: **"sleepy grandpa"**.
- **Habit:** every line starts with a long **"Hmmm."**
1. "Hmmm. Nobody passes the Tortoise."
2. "Hmmm. My shell is very thick."
3. "Hmmm. That tickles a little."
4. "Hmmm! Shell gone! Now I hurry!"
5. "Hmmm. Slow, but very strong."
6. "Hmmm. Strong shell wins again."
7. "Hmmm. No shell. I feel cold."
8. "Hmmm. Slowly... hooray!"

### MIMI (Hive Mother)
- **Voice:** warm mother, about 45, mid-low, soft and loud at once, doting. Reference word: **"doting auntie"**.
- **Habit:** calls everyone **"little egg"**.
1. "Hello, little egg! Come sit!"
2. "Every round thing is my egg!"
3. "Oof! Gently, little egg!"
4. "Now I hug harder, little egg!"
5. "Little egg, time for a nap."
6. "Safe in my nest, little egg."
7. "Oh! My little egg flew away!"
8. "Fly well, my little egg!"

### LUMI (Crystal Prism)
- **Voice:** teen, about 15, high, sing-song, bright, pleased with itself. Reference word: **"vain pop star"**. A faint glassy shimmer on the voice.
- **Habit:** **says one word twice**, like an echo in a mirror.
1. "Look, look! Shiny, shiny me!"
2. "Which one is real? Me, me!"
3. "My shine! My shine! Scratched!"
4. "More mirrors! More, more!"
5. "So pretty. Pretty, pretty me."
6. "The mirror wins! Wins, wins!"
7. "Cracked, cracked. Still pretty, pretty."
8. "Shine, shine! A new sky!"

### DUSTY (Void Reaper)
- **Voice:** old janitor, about 60, gravelly, mid pitch, low energy, sighs a lot. Reference word: **"grumpy janitor"**.
- **Habit:** says **"Shoo!"** in every line.
1. "Shoo! This doorstep is clean!"
2. "Shoo, shoo! No ships here!"
3. "Ow! Shoo! I just swept there!"
4. "Big broom time! Shoo!"
5. "Shoo! Wipe your wings first!"
6. "Shoo! Clean doorstep again. Good."
7. "Shoo... Fine. I sweep somewhere else."
8. "Shoo! Hmph. Nice party, though."

### ARCHON (Null Archon)
- **Voice:** adult, deep, flat and slow, every word the same weight, like reading a sign. Reference word: **"strict doorman"**. Light metallic echo.
- **Habit:** starts with **"Rule one:"**, and it is always rule one.
1. "Rule one: one pilot only."
2. "Rule one: alone. Always alone."
3. "Rule one: no hitting the door!"
4. "Rule one: I press harder!"
5. "Rule one: two is too many."
6. "Rule one: please wait outside."
7. "Rule one... was wrong?"
8. "New rule: everybody comes in!"

### TUBA (The Herald)
- **Voice:** small bird, about 8, very high, fast, out of breath, panicky but happy. Reference word: **"car alarm"**.
- **Habit:** **"Honk!"** in every line.
1. "Honk! Honk! The locks! Danger!"
2. "Honk! Nobody touches the locks!"
3. "Honk?! My bell! Honk!"
4. "Honk honk honk! Big alarm!"
5. "Honk! I am very, very loud!"
6. "Honk! Lock safe! Good job, Tuba!"
7. "Hooonk... Okay. Alarm off."
8. "Honk! Happy honk! Honk!"

### THE SKYBREAKER (giant)
- **Voice:** huge, very low, slow, yawning, kind; it speaks to the pilots like small children it likes. Reference word: **"sleepy giant"**. Big room echo.
- **Habit:** calls the pilots **"little stars"** (or "little star").
1. "Little stars... the locks... help me!"
2. "My locks shoot alone. Sorry!"
3. "Yes! That lock is looser!"
4. "The locks fight back! Hold on!"
5. "So sleepy... hurry, little stars."
6. "Up again, little star!"
7. "Free! Thank you, little stars!"
8. "Now, little stars, break the sky!"

Note: Skybreaker line 8 mirrors the locked e1 caption on purpose. Translators: "little stars" is a warm name for the pilots, not a size; Lumi's doubled words stay doubled in every language.

Name check (Hebrew, Arabic, Japanese, Spanish): Zuzu, Bolo, Mimi, Lumi, Dusty, Archon, Tuba, Skybreaker are all two syllables or one clear word, written easily in every script (ズズ, ボロ, ミミ, ルミ, ダスティ, アルコン, チューバ). "Pip" was rejected for the Herald (sounds like a toilet word in Hebrew and Spanish) and "Toot" (a rude word in English). None repeats an AI call sign in `AiPilot.gd`.

---

## 4. Production constraints, read from the code

Shared for every boss:
- **Sprite:** one PNG, transparent, square **1024 x 1024**, the boss centred (the Sprite2D is centred on the boss origin), front pointing down. The game scales the longest side to `boss_size` (`Boss._build_sprite`), so a non-square canvas changes the size on screen. Mini-bosses show the same art at 78% (`MINI_SIZE`).
- **Hitbox, must NOT change:** a rectangle of 85% x 75% of `boss_size` around the centre (`hit_half = boss_size * (0.425, 0.375)`), except the Tortoise (below). In 1024 px art that is the centre **870 x 768 px**: the painted body must fill that box so hits look fair, and nothing important (driver, weak point) may sit outside it.
- **Shots spawn on a ring** at 45% of `boss_size` from the centre (`_spawn_bullet`): the art needs no muzzle at any exact place, but cannons should sit on the outer edge, not in the middle.
- **Cel shader:** every boss sprite gets `cel_sprite.gdshader` with a 3 px outline (`Boss.cel_material`). New art already has its navy outline: try the shader at 0 to 1 px before shipping, or the outline doubles.
- **Phase logic, must NOT change:** phases at 66% and 33% (`Boss.phase_for`), escorts and banners in `_on_phase_up`, mercy cut, sector HP points, co-op HP. A phase-2 sprite variant (optional) is a texture swap only.
- **Bullet colour:** today all bosses share the same bullet styles and colours (`EnemyBullet.Style` defaults: DART magenta, SHELL red-orange, SPARK cyan, PLASMA purple, ORB orange). The signed shots in section 2 need a per-boss `color_override` (exists) and, for new shapes (stripes, rings, squares, diamonds), new draw code. That is code: listed in section 6 as needing a yes.
- **Driver portraits:** like Kai's moods, **512 x 512 on flat `#2B2F6B`**, bust, three-quarter, looking at the viewer (`assets/sprites/pilot/kai_portrait_*.png`, shown through `SbKit.portrait`). Three moods: taunt, hit, defeated. The defeated portrait doubles as the bubble cut-out for the in-fight defeat gag (cut out on magenta per `ART_BIBLE.md` section 8).
- **Comm window frame:** one shared frame design (round window, navy rim, small speaker grille shape, no text) in 8 tints, one per boss dominant colour, 256 px, so the player sees whose voice it is before reading.

| Boss | `Type` | Sprite file (today) | On screen (units, of 816 wide) | Mini | Separate parts (`BossPart`) | Must NOT change | Art files to produce |
|---|---|---|---|---|---|---|---|
| HORNET QUEEN | BOSS1 | `boss1.png` | 320 (39%) | 250 | none | hitbox 272 x 240 units; drift speed; teaching-fight stats | `boss1.png`, opt. `boss1_p2.png`; `boss_zuzu_taunt/hit/defeated.png`; `boss_zuzu_bubble.png`; frame tint |
| IRON TORTOISE | BOSS2 | `boss2.png` | 360 (44%) | 281 | **yes**: 3 plates (`plate_l` -74,-6; `plate_r` 74,-6; `plate_f` 0,74; half 38 x 34) + 4 leg turrets (`turret_ul` -118,-104; `turret_ur` 118,-104; `turret_ll` -128,96; `turret_lr` 128,96; half 30), units at size 360. Core hitbox only 92 x 92 at the centre | all 7 part positions and boxes, the core box, the amber target colour and brackets (CLAUDE.md "Shielded boss cores"), the shell rule | `boss2.png` with plate and leg spots at these 1024-px points: plates L (302,495), R (722,495), F (512,722), each about 216 x 193; turrets UL (176,216), UR (848,216), LL (148,785), LR (876,785), each about 170 px; core hatch at (512,512) about 262 px. Parts are drawn in code today; part art (optional): `boss2_plate.png` (mirror for L/R), `boss2_plate_front.png`, `boss2_turret.png`, `boss2_turret_broken.png`, `boss2_shell_off.png` (soft body after SHELL CRACKED). Bolo x3 moods, bubble, frame tint |
| HIVE MOTHER | BOSS3 | `boss3.png` (skull) | 380 (47%) | 296 | none | hitbox 323 x 285 | `boss3.png`, opt. p2; Mimi x3, bubble, tint |
| CRYSTAL PRISM | BOSS4 | `boss4.png` | 360 (44%) | 281 | none | hitbox 306 x 270 (a tall diamond must still fill a wide box: put the floating shards at the sides) | `boss4.png`, opt. p2; Lumi x3, bubble, tint |
| VOID REAPER | BOSS5 | `boss5.png` (skull) | 400 (49%) | 312 | none | hitbox 340 x 300 (the C must be filled by the broom fan so the open side is not a free hole in the box) | `boss5.png`, opt. p2; Dusty x3, bubble, tint |
| NULL ARCHON | ARCHON | `boss6.png` (falls back to a tinted `boss5.png`) | 420 (51%) | 328 | none | hitbox 357 x 315; beam origin 30% of size below the centre = the chest lamp at about (512, 819) in 1024 px; beam width 64 units | `boss6.png`, opt. p2; Archon x3, bubble, tint |
| THE HERALD | HERALD | `boss7.png` (falls back to a tinted `finalboss.png`) | 400 (49%) | n/a | none | hitbox 340 x 300 (the cone is narrow at the back: the cheek bulges fill the box sides); homing darts leave at +-35% x, +25% y | `boss7.png`, opt. p2; Tuba x3, bubble, tint |
| THE SKYBREAKER | FINAL | `finalboss.png` (skull) | 480 (59%) | n/a | none today; the 4 locks are a gameplay proposal (section 6) | hitbox 408 x 360, the banner "THE LOCKS FIGHT BACK!" | `finalboss.png` with the 4 gold locks painted on, opt. p2 (locks with turrets); giant x3 moods (sleepy-sorry, wince, freed smile), frame tint; if section 6.8 is approved: `final_lock.png`, `final_lock_broken.png`, `final_bar.png` |

---

## 5. Production plan, in order of impact

Each boss = 1 ship sprite + 3 portraits + 1 bubble cut-out (+ 1 optional phase-2 sprite). Drivers without a model sheet get one first (3 views on magenta) so every later image has a master reference, as `ART_BIBLE.md` section 12 requires.

| Step | What | Why first | Images (final) |
|---|---|---|---|
| 0 | **Owner verdict** on the 3 concepts in `concept_sheet.jpg` | locks the style before 50 more images | 0 |
| 1 | HORNET QUEEN final + Zuzu (sheet, 3 moods, bubble) | first boss every player meets (s4 and s6), and the a1_1 face is already loved | 6 |
| 2 | HIVE MOTHER + Mimi | skull face today; boss of the act with the biggest story still (a3_1) | 6 |
| 3 | VOID REAPER + Dusty | skull face today | 6 |
| 4 | THE SKYBREAKER (giant with locks painted on) + 3 moods | skull face today on the last fight; today the player shoots the giant the story says to free | 5 (8 with lock parts) |
| 5 | IRON TORTOISE + Bolo (+ optional part art) | the sector 8 quit point; parts already work in code, art must sit on them | 6 (11 with parts) |
| 6 | NULL ARCHON + Archon moods | has a model sheet already, quickest | 5 |
| 7 | CRYSTAL PRISM + Lumi | | 6 |
| 8 | THE HERALD + Tuba | seen once, in the finale | 6 |
| 9 | Comm frame (1 design, 8 tints) | after the portraits exist | 1 |
| 10 | Optional phase-2 sprites | nice, not needed | 8 |
| 11 | Stills touch-ups (section 1 table) | consistency, low priority | 4 to 5 edits |

**Rough counts:** about **46 final images** without options (8 sprites, 24 portraits, 6 driver sheets, 8 bubble cut-outs from the defeated portraits, frame), **about 62** with phase-2 sprites and part art. With the redo rate of the story rounds (about 1.5 generations per final), plan for **70 to 95 generations** and about 2 working days of generation plus checking. Voices: 64 English lines (8 x 8) first; 20 languages = 1,280 clips through the same TTS pipeline as the narration (`narration_tts.mjs`), with 8 voices to cast.

Every new sprite goes in only after the checks of `ART_BIBLE.md`: beside its master, beside `playership.png` at its on-screen size, the 96 px black silhouette lineup of all 8, and a look in `BossShot.tscn`.

---

## 6. Making each fight MECHANICALLY unique (gameplay, needs the owner's yes)

**Nothing in this section is approved.** Art and voices above work without any of it. Each idea follows the rules of `BOSS_DESIGNS.md` (telegraph 0.8 s or more, always a free lane, no control hijacking) and reuses the engine pieces that exist (`BossPart`, core shield, `EnemyBeam`, escorts, homing, fused shells).

| Boss | What exists today | One signature mechanic |
|---|---|---|
| HORNET QUEEN | drift, aimed darts + light spread, escorts at 66/33% | **Stinger dive:** in the last third the stinger ring flashes and an arrow marks one lane for 1 s, then she dives down that lane and flies back up. Teaches "watch, then dodge" on the first boss. |
| IRON TORTOISE | 3 shielding plates, 4 leg turrets, SHELL CRACKED (the only multi-part boss) | **Shell spin:** when the shell cracks, it pulls in and spins across the top of the screen like a puck for 3 s, bouncing off the sides (no shots), then pops out with the soft body open. A clear "now hit it" window. |
| HIVE MOTHER | radial 8, aimed burst, spread | **Egg hatch:** she lays 2 to 3 round eggs that drift down slowly; any egg not shot in 4 s hatches into swarmers (Spawnwell rules). Missiles and the beam become the smart pick. |
| CRYSTAL PRISM | radial 12, spiral, aimed burst | **Mirror copies:** at 66% two face-less copies appear and move with it; copies take hits but shatter into slow harmless sparkles. The real one is the one with the face, which teaches looking for the driver. |
| VOID REAPER | spiral, radial 10, plasma fan | **Broom sweep:** a telegraphed sweep arc (the "rotating laser arm" primitive) crosses the screen with one gap the player must slip through; between sweeps it fires nothing, so the fight breathes. |
| NULL ARCHON | spiral, radial 14, sweeping telegraphed beam (its own) | **Door press:** a square shadow marks where the player is; 1 s later the Archon slams down there and stays low for 2 s with its chest lamp open for double damage. Risk and reward on one move. |
| THE HERALD | plasma fan, radial 12, homing darts | **Puff and honk:** before each volley its cheeks puff for 1 s and the bell glows: hits on the bell in that window do double damage and cancel the volley. Rewards timing. |
| THE SKYBREAKER | radial 16, spiral, shell volley, homing in the last third; "THE LOCKS FIGHT BACK!" banner | **Free the giant:** the 4 gold locks become `BossPart`s with `shields_core` (the Tortoise rule), so the giant itself takes no direct damage; each lock that breaks frees a limb on screen and removes its turret. This makes the fight say what the story says (section 5 of the story: "shoot them to free it"). Highest-impact idea. |

Optional text change, also needs a yes: replace the shared "ENRAGED!" phase-2 banner with one line per boss in its own voice (for example "ALL WINGS!", "SHELL GONE!", "RULE ONE!"), 6 new translation keys.

---

## 7. Concept test (28/11/2026)

Files in `docs/art/bosses/concepts/`, prompts in `docs/art/bosses/prompts/`, overview `docs/art/bosses/concept_sheet.jpg` (per boss: today's sprite, the new top-down concept, the driver mood sheet). The verdict and the notes from the look-through are below.

Engine: ChatGPT image generation through `art.mjs`, one job at a time, references uploaded each time (old sprite for footprint only, the story still or model sheet for the look). Six images plus one redo. The chain script is `prompts/run_chain.sh`; the sheet is rebuilt with `~/.venvs/qshot/bin/python docs/art/story/tools/boss_concept_sheet.py` (newest version per boss, or `tortoise_driver=v1` to pick one).

| File | Prompt | Refs | Verdict |
|---|---|---|---|
| `hornet_sprite_v1_1.png` | `hornet_sprite.txt` | `boss1.png`, a1_1 | **Keep.** On style, matches the a1_1 bee, X of wings reads at 96 px, Zuzu visible in the dome, stinger ring reads as the target. Note: the cockpit took the place of the head, so the antennae sit on the body; fine. |
| `tortoise_sprite_v1_1.png` | `tortoise_sprite.txt` | `boss2.png`, a1_3 | **Keep as concept, fix layout in the final.** Shell, plates, hatch, leg cannons, frowning head and Bolo in his dome all read. The parts sit higher than the code's part boxes: in 1024 px, left plate about (245,408) against the code's (302,495), front plate (506,572) against (512,722), hatch (512,343) against (512,512), upper leg cannons about 70 px too far out. The final must shrink the head and move the shell down so the amber plates land on the `BossPart` boxes (section 4). |
| `archon_sprite_v1_1.png` | `archon_sprite.txt` | `boss6.png`, `archon_sheet.png` | **Keep.** Same robot as the sheet, square plus ring at 96 px, chest lamp at about (512,760) in 1024 px (code beam origin 819: close). Drawn front-on rather than from above, like today's sprites; eye-screens glow more than rule 5 wants: tone down in the final. |
| `hornet_driver_v1_1.png` | `hornet_driver.txt` | a1_1 | **Keep.** Clearly the a1_1 robot bee; three moods read; defeated pose is the a1_1 bubble. |
| `tortoise_driver_v1_1.png` | `tortoise_driver.txt` | e2 | **Rejected.** Grey robot with a dark band over the eyes (read as a bandit mask), did not match the green driver in the sprite's dome, hit mood too close to taunt. |
| `tortoise_driver_v2_1.png` | `tortoise_driver_v2.txt` | tortoise sprite v1, hornet driver v1 | **Keep.** Green grandpa turtle with mustache and orange headphones, matches the dome driver; hit is a big comic jolt; defeated = shell popped off, shivering in the bubble. |
| `archon_driver_v1_1.png` | `archon_driver.txt` | `archon_sheet.png` | **Keep with notes.** On model; first smile in the bubble works. Hands came out as five-finger gloves, not the sheet's mittens; eyes glow. Fix both in the final. |

How well the style holds: all six sit in Arcade Cel (navy outline, flat cel colour, top-left light) and next to each other look like one game, far closer to the stills than to today's painted sprites. Open risk: the new sprites are much brighter and flatter than the enemies (`enemy_*.png`); check one new boss in `BossShot.tscn` beside the raiders before approving all 8, and decide whether the cel shader outline stays on.

Privacy note for the art pipeline: `art.mjs` also saves a `*_page.png` screenshot of the ChatGPT window, which shows the owner's chat list. Those were moved out of this folder; `docs/art/story/raw/` still holds 41 of them from earlier rounds.
