# Version N

## Logline, controlling idea, the story in 10 lines

**Logline:** Once every thousand years a moon-sized machine wakes to break the sky open, and the winner gets stars shaped like them. Kai, who has never needed help, races the loudest cheater in the sky to get there first.

**Controlling idea:** You break the sky when you stop flying alone. (Never said in a line. The door says it by not opening.)

**The twist:** Vex wins the race. He gets there first and the giant's door will not open for him. It only opens for two ships, a blue one and a red one, flying in together. To finish, Kai has to turn down the prize for flying alone and ask her rival to fly with her.

1. A crack runs across the sky over Kai's home, a piece of sky with one star in it lands on Orbi's head, and the big race begins.
2. Orbi knows what it means: race to the waking Skybreaker, and the winner gets stars shaped like them.
3. Captain Vex shouts from every screen that his robot ships will block everyone, because he will be first. Kai launches.
4. Kai pops Vex's Hornet Queen; Vex sticks his red feather badge on the pieces anyway. Pepper offers to fly with Kai. Kai says no: "I am faster that way." Pepper follows anyway.
5. At Zibbo's starbase, Vex has come out of the wormhole first, right into Zibbo's window, wearing a piece of the beaten Iron Tortoise's shell as a hat. Zibbo, hanging by his stuck tongue, shows a toaster that also shows old races: one blue ship and one red ship. Kai thinks it means blue won.
6. In the bug hive, the Hive Mother sits on Vex's honey-stuck pod like an egg ("on purpose"). Kai gets a wing stuck too, and Pepper pulls her out. Kai lets Pepper stay.
7. Past the crystal sky, what looks like a moon is the Skybreaker, asleep. Vex honks at its nose and is blown away by a snore. Its guards wake up.
8. At the giant's heart door, covered in Vex's old badges, Vex has been first for three hours, flattened by the Null Archon each time he knocks. The door has a blue slot and a red slot. The Archon offers Kai the winner's stars if she flies home alone. She says "Keep your stars" and asks Vex to fly in with her. Vex: "Fine, together. But I shoot the first gold lock!"
9. The giant wakes, but its own gold locks hold the new sky shut, it cannot open them itself, and the locks fight back. Kai, with Vex riding in her wake, beats the angry Null Archon, the Herald and every lock.
10. "Every lock is open, Skybreakers. Now, break the sky!" The sky opens like an egg onto a bigger sky: stars shaped like Kai's goggles, Vex's hat and Pepper's scarf, and all the beaten bosses cheering in bubbles. Zibbo: "And still nobody fixed my window." Vex: "Fine, we won together. But next race, I am first!" One crack is still locked. (Play again: beat your time.)

**What "Skybreaker" and "break the sky" mean:** the sky is a shell. Behind it is a bigger sky nobody has seen. The Skybreaker is a friendly old machine made to break the shell open once in a thousand years, the way a chick breaks its egg. But the shell is held shut by gold lock cores on the giant's own arms and chest, built so that no single pilot could ever take the sky alone; the giant cannot open them itself. Only a blue ship and a red ship together can shoot them open. So the final fight is a rescue: the locks fight back, the giant strains against them, and when the last lock breaks, the giant can finally do its job. Breaking the sky is earned, and it is the best thing that can happen, so the start-screen line "24 SECTORS · ONE SHIP · BREAK THE SKY" is the race's goal. "ONE SHIP" is Kai's belief at the start; the story's joke is that one ship is never enough.

---


## Shooting script

### Rules for every still (style A, Arcade Cel; read once)
- Portrait 2:3 (1024 x 1536). One closed navy outline `#0E1030`; base + one hard shade + one white highlight; key light top-left; bright saturated colours; space navy `#1B1F4B`, cracks cyan `#35E0FF`. Faces fully lit. **No text, letters, numbers or symbols in any image** (Vex's badge is a red disc with a cyan feather, nothing written). Nothing dark, grim or hurt; no weapon pointed at anyone; squash gags are rubbery cartoon flattening, the character pops back.
- Top third = sky and the big thing; middle third = faces and action; **bottom third calm and low in detail** (floor, clouds, soft stars) for the caption. No face, hand or key object in the bottom third.
- The one thing that tells the beat must read at 360 px wide.
- Real sprites are composited, never redrawn: `playership.png` (Kai, blue), `sidekickship.png` (Pepper, orange). **Vex's ship is his small round red pod with a clear bubble top** (one design, drawn once from his sheet, reused in every still).
- **The gold lock cores:** round gold padlock-like orbs (a shape, no keyholes with symbols), each bolted to the giant's arms and chest and joined by thick glowing gold bars to the sky shell above. Same design in a5_4, the final boss look, and e1.
- Check Kai on every image: skin `#A86B45`, three cheek strokes, goggles, headset on her left ear, star patch.
- Clips: image-to-video from the still; no text, no lip sync, no new characters; ship sprites must stay on model.

### INTRO (before sector 1, once) 4 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| i1 | `cutscene_00_intro_01_sky_cracks` | KAI | Sky on your head, Orbi! The big race begins. | 6.0 |
| i2 | `cutscene_00_intro_02_orbi_legend` | ORBI | Race to the Skybreaker! Win stars shaped like you. | 6.0 |
| i3 | `cutscene_00_intro_03_vex_on_screen` | VEX | Captain Vex here! My ships will block you all, and I will be first! | 8.5 |
| i4 (clip) | `cutscene_00_intro_04_kai_launch` | KAI | Not tonight, Vex. Orbi, let's go, I will get there first! | 10.0 |

- **i1 (whoa + joke, the goal):** Kai on the round landing deck of her home starbase at night, pointing up, other hand on her headset, a dry one-sided smirk, goggles up. Top third: navy sky with three or four bright cyan cracks running from star to star, like the first cracks in an eggshell. Middle: Orbi floating at her shoulder with a small curved piece of starry sky (navy, cyan edges, ONE bright star in it) sitting on its head like a hat; Orbi's eye-lights crossed, looking up at it. Far behind, tiny, the first racing ships already streaking toward the cracks. Bottom: plain deck and railings. *Reuses the sky-cracks still being drawn; add the sky piece on Orbi and the tiny racers.*
- **i2:** Orbi big in the middle, excited arc eyes, antenna blinking yellow, one fin pointing up, the other fin hugging the piece of sky with its one star (Orbi carries this spare star all game). Top: far away, the faint dark round shape of the giant, its visor lights flickering awake; beside it three round empty rings of stars waiting for pictures. Kai behind, one eyebrow up, starting to grin. Bottom: soft deck.
- **i3 (joke):** Vex on a big floating round screen in the sky (plain glowing frame), boasting, cape swirled, huge hat with cyan feather, one arm sweeping; his red feather badge stuck on the corner of the screen. Tiny and far behind, the dark silhouette of the giant with cyan cracks at its fingertips. Kai from the front, arms folded, unimpressed smirk; Orbi peeking. The screen hangs a little crooked. *Reuses the "Vex waking the giant" drawing; add the badge; rename the file.*
- **i4:** start-screen grammar: Kai bust pulling her goggles down, confident smirk; the blue ship sprite rises behind her toward the biggest crack; Orbi by her shoulder. Bottom: deck falling away, clouds. *Reuses the launch still.*
- **i4 clip (10 s):** slow push in as the goggles settle; the ship rises up the frame, engine glowing; the cracks shimmer.

### ACT 1 (after sector 5) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a1_1 | `cutscene_01_act1_01_vex_practice_ship` | VEX | My Hornet Queen! Fine, that was only my practice ship. | 6.5 |
| a1_2 | `cutscene_01_act1_02_pepper_offer` | PEPPER | Kai, wait for me! Two ships can do more than one! | 7.0 |
| a1_3 (clip) | `cutscene_01_act1_03_pepper_follows` | KAI | Thanks, Pepper, but I fly alone. I am faster that way. | 7.0 |

- **a1_1 (joke):** Vex in his red pod, hat slipped over his eyes, nose in the air, still slapping his red feather badge onto a floating piece of the popped Hornet Queen as if he had won it. Around him the yellow-and-orange Hornet Queen pops into puffs and sparkles; its little robot face floats off in a clear bubble, sulking. Top: the blue ship sprite flying past. Bottom: soft stars.
- **a1_2:** Pepper's bust, big round orange helmet, teal scarf flying, waving one arm high, big hopeful grin; the orange ship sprite behind her. Kai to one side, half-turned away, hand on her headset. Bottom: clouds.
- **a1_3 (visual joke + next obstacle):** Kai bust, front, chin up, dry smirk, a small "no thanks" wave. Behind and above: the blue ship flying up alone toward red raider sprites over a row of cosy domed moon towns, and beyond them the huge armoured Iron Tortoise rising like a hill with a frown (next boss). Right behind the blue ship, tucked into its engine trail, the orange ship sprite sneaking along; in a little round window, Pepper with a finger on her lips. Bottom: soft clouds.
- **a1_3 clip (6 s):** the blue ship climbs toward the moon towns; the orange ship slips in behind it and copies every wiggle; camera pushes up.

### ACT 2 (after sector 10) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a2_1 | `cutscene_02_act2_01_vex_in_window` | ZIBBO | Friend, Vex came through the wormhole first. Right into my window! | 7.0 |
| a2_2 | `cutscene_02_act2_02_zibbo_toaster` | ZIBBO | My toaster also shows old races. One blue ship, one red ship. | 7.5 |
| a2_3 (clip) | `cutscene_02_act2_03_blue_wins` | KAI | Blue and red, like me and Vex? Then blue won, and I will too! | 8.5 |

- **a2_1 (joke, best picture; Iron Tortoise payoff):** inside Zibbo's cosy purple-and-green shop. Vex's red pod is stuck nose-first through the big round shop window, starry space and a swirling cyan wormhole outside; Vex's legs kick in the air, and on his head, instead of his hat, a cracked plate of the beaten Iron Tortoise's shell worn like a helmet, his feather poked through a crack (his hat is on the floor). A fresh red feather badge is stuck on the cracked glass. Zibbo stands calmly in front of it, holding a gadget, polite smile, pink tongue, no teeth. Kai at the door, trying not to laugh. Bottom: shop floor, plain.
- **a2_2 (setup + two gadget gags):** Zibbo hangs over his counter by his long frog tongue, stuck to the top shelf, feet off the floor, still smiling and proudly holding up a chunky shiny toaster toward Kai as if selling it. From the toaster's two slots rises a small glowing cyan hologram: the giant machine opening a round door, and at the door two tiny ships side by side, one blue, one red. One piece of toast floats in the hologram. Kai leaning on the counter, one eyebrow up; Orbi beside her, hugging its spare star, eye-lights wide. *Reuses the "Zibbo at the starbase with Kai" still: Zibbo now hangs by his tongue and the hologram rises from a toaster; composite the two tiny ships (blue ship sprite and Vex's red pod) into the hologram.*
- **a2_3:** Kai bust, goggles down, cocky grin, one thumb pointing at herself. Behind: the blue ship diving into a round swirling cyan wormhole; deep inside it, a warm gold glow and tiny round bug shapes (the hive, next). The orange ship small, still following. Bottom: clouds rushing.
- **a2_3 clip (6 s):** the wormhole spins; the blue ship dives in; the orange ship hurries in after it; camera pushes through the ring into gold light.

### ACT 3 (after sector 15) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a3_1 | `cutscene_03_act3_01_vex_honey` | VEX | First into the Hive Mother's hive! I got stuck in her honey on purpose. | 8.5 |
| a3_2 (clip) | `cutscene_03_act3_02_pepper_tow` | PEPPER | Hold still, Kai, I will pull you free! Two ships can do more than one. | 9.0 |
| a3_3 | `cutscene_03_act3_03_crystal_sky` | KAI | Okay, okay, you can stay. Now, past the Crystal Prism! | 6.5 |

- **a3_1 (squash gag, Hive Mother's face):** a giant round golden hive wall. Vex's pod stuck in a huge shiny blob of honey, and the Hive Mother, a big round fuzzy mother bug with big soft happy eyes and tiny wings, sitting on top of the pod like a hen on an egg, squashing it into a rubbery oval with a proud, loving face. Vex leans out from under her, sticky, grinning proudly, one finger up; his hat glued upside down on his head; his red badge stuck on the honey. Three small cartoon bugs stare at him. Bottom: soft golden haze.
- **a3_2 (turn):** the blue ship sprite with one wing stuck in a honey blob on the hive wall; the orange ship pulling it free on a glowing cyan tow line. Middle: Pepper's bust, both hands on a lever, big determined grin, scarf flying; Kai beside her, surprised and a little embarrassed. In the background, the Hive Mother still sitting on Vex. Bottom: calm golden haze.
- **a3_2 clip (6 s):** the tow line pulls, the honey stretches long and pops; both ships shoot upward together; Pepper's scarf whips.
- **a3_3 (whoa, next boss):** top two thirds: a crack in the sky opening onto a shining world of pink and pale-blue crystal spires. On the tallest spire, the Crystal Prism, a big smug crystal with a frowning face, firing beams of light, and in its shiny faces a row of mirror copies of Kai's ship, all flying the wrong way. Middle: Kai and Pepper side by side; Kai rolling her eyes with a smile, one hand waving "fine"; Pepper punching the air. Bottom: soft clouds.

### ACT 4 (after sector 19) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a4_1 (clip) | `cutscene_04_act4_01_giant_found` | ORBI | Kai, that is not a moon. That is the Skybreaker, and it is still asleep! | 9.0 |
| a4_2 | `cutscene_04_act4_02_vex_snore` | VEX | First! Wake up, big one, the winner is here! | 6.0 |
| a4_3 | `cutscene_04_act4_03_guards_wake` | KAI | Its guards are waking up, and they do not like racers! Pepper, Orbi, stay close. | 9.0 |

- **a4_1 (whoa):** the giant fills the upper sky like a moon: round gunmetal body, red panels, gold trim, a visor of round lights flickering dimly like dreaming, long arms folded around itself, fingertips drawing cyan cracks in its sleep. Round gold lock cores sit on its arms and chest, dark for now. On its chest a big round door, closed. Small blue and orange ships for scale. Bottom-right, small: the beaten Void Reaper, a grumpy crescent-shaped broom ship, sulkily sweeping sparkles off the giant's crystal doorstep, a red Vex badge stuck on its handle. Middle-left: Kai, small, wide eyes, excited grin. Bottom: low crystal spires. *Reuses the "moon-sized Skybreaker found" still; add the dark lock cores and the small Reaper.*
- **a4_1 clip (6 s):** slow push toward the giant; it breathes slowly in its sleep; one fingertip twitches and draws a new crack.
- **a4_2 (joke):** close on the giant's huge rounded visor. Vex's tiny red pod hovers at it, Vex leaning out with a little horn; a red feather badge already stuck on the giant's nose. A huge soft puff of snore air (cyan swirl lines) blows the pod away spinning; his hat flies off the other way. Kai's blue ship and Pepper's orange ship hold steady, small. Bottom: gunmetal hull, plain.
- **a4_3 (hook):** Kai bust, goggles down, focused, one hand out to her side as if keeping friends close. Behind her, across the giant's gunmetal body, rows of round guard robots light up orange one by one, frowning, turning their guns toward the racers; far behind them the square Null Archon at the heart door. Pepper and Orbi close at her shoulders. Bottom: plain hull.

### ACT 5 (after sector 21) 4 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a5_1 | `cutscene_05_act5_01_vex_waiting` | VEX | I have been first for three hours, and it still will not open! | 8.0 |
| a5_2 | `cutscene_05_act5_02_archon_offer` | NULL ARCHON | Blue pilot, fly home alone, and the winner's stars are yours. | 7.0 |
| a5_3 | `cutscene_05_act5_03_kai_refuses` | KAI | Keep your stars. Blue and red, like the toaster, so Vex, fly with me! | 8.5 |
| a5_4 (clip) | `cutscene_05_act5_04_locks_fight` | VEX | Fine, together. But I shoot the first gold lock! | 6.0 |

- **a5_1 (squash gag, Null Archon's face, badge payoff):** the giant round heart door, huge and shut, covered from edge to edge in dozens of red feather badges, the lower ones faded pink and peeling (all his earlier tries). Sitting on top of the door: the Null Archon, a huge square frowning door guard like a living door press, just slammed down; Vex lies flat as a pancake under its edge, rubbery and unhurt, his pod parked beside him, his hat flat too, the feather drooping. Kai, Pepper and Orbi arriving, small, puzzled. Bottom: plain hull floor.
- **a5_2 (the temptation):** the Null Archon, huge, square and frowning like a living door press, leans down from the heart door toward Kai alone. Above its hands floats a glowing picture made of stars in the shape of Kai's goggles, offered to her; behind it, a small round side exit glows, open for one blue ship only. Kai in her ship, looking at the stars, tempted for one second. Behind her, small: Vex in his pod, popped back into shape, Pepper, and Orbi holding its spare star, all watching. The door's two slots, one blue, one red (dark), are visible above. Bottom: plain hull floor.
- **a5_3 (the refusal and the ask):** Kai turned away from the floating goggle stars, pushing them back toward the Null Archon with one flat hand, a dry smirk; her other hand held out to Vex. Pepper's orange ship is already towing Vex's sulking red pod toward the red slot on her cyan tow line, Pepper winking. Vex surprised, hat pushed back. The Archon behind them, frowning harder, its fists clenching (the next fight). Bottom: plain floor.
- **a5_4 (whoa, cliffhanger, the threat):** Vex slapping Kai's hand in a high five, big grin, a fresh red badge in his other hand aimed at the nearest lock. Above them, the red slot lights up and the giant wakes: its visor lights open warm and hopeful, but its huge arms are pinned by its own gold lock cores, glowing and bolted to its arms and chest, joined by thick gold bars to the cracked sky shell above. The locks sprout gun turrets and fire bright shots; the Herald, a long horn-shaped ship with puffed-out cheeks, perches on the biggest lock, honking; the Null Archon rises in front of the door, fists up. In front: Kai's blue ship nose-up, Vex's red pod tucked in her engine trail, Pepper's orange ship just behind. Bottom: soft pale-lilac clouds (bright, not gloomy).
- **a5_4 clip (6 s):** the high five; the red slot glows; the giant pulls at the gold bars and they hold; the lock turrets swing toward the ships and fire; the blue ship with the red pod in its trail dives toward the Null Archon and the first lock.

### ENDING (after sector 24) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| e1 | `cutscene_06_ending_01_locks_open` | SKYBREAKER | Every lock is open, Skybreakers. Now, break the sky! | 7.0 |
| e2 | `cutscene_06_ending_02_sky_opens` | ZIBBO | Friend, a whole new sky! And still nobody fixed my window. | 7.0 |
| e3 (clip) | `cutscene_06_ending_03_next_race` | VEX | Fine, we won together. But next race, I am first! | 10.0 |

- **e1:** the giant free: the gold lock cores burst into gold confetti, the gold bars fall away, its visor lights curved like a smile. It holds one huge hand out palm up; on its palm the blue ship and the red pod side by side, the orange ship hovering just above. With the other hand it reaches up to the sky shell, where one long bright crack is opening. Middle: Kai and Vex bust-size in front of their ships, both looking up, matching grins. *Uses the Skybreaker sheet's "heart back" open-hand pose, plus the broken locks.*
- **e2 (whoa + deadpan + everyone is fine):** the sky breaks open like an eggshell: big curved pieces float away as sparkles, and behind it a bigger, brighter sky of pink and teal planets and gold stars. Three new star pictures shine there: round goggles, a big feathered hat, and a long flying scarf (Pepper's). Below them Orbi clips its spare star onto Pepper's orange ship and spins; Pepper waves her scarf. All the beaten bosses float in their clear bubbles in the new sky, cheering and waving: Hornet Queen, Iron Tortoise, Hive Mother, Crystal Prism, Void Reaper, Null Archon (finally smiling) and the Herald (tooting). Front: Zibbo at his starbase window, calm and polite, holding his toaster, the round window behind him still taped over in a pod-shaped hole; Kai cheering. Bottom: soft starry navy.
- **e3 (hook, last line):** Vex's red pod already zooming toward a far new planet, Vex leaning back, waving and pointing at himself, a red badge flying from his hand toward the planet. Kai bust in front, goggles down, dry smirk, leaning forward to chase; Orbi spinning, Pepper revving. At the far edge of the new sky, one small crack still glows shut, a little gold lock on it (the next race). Small in a corner, Zibbo waving the toaster. Bottom: soft stars.
- **e3 clip (10 s):** the pod zips off first; the badge sticks to the planet; Kai pulls her goggles down; the blue and orange ships rise after it toward the new planets; camera pushes into the new sky.

---


## Setups and payoffs, running gags

| Setup | Where | Payoff | Where |
|---|---|---|---|
| "Win stars shaped like you" (the rule as told: one winner) | i2 | One winner is not enough: the door will not open for one; the Archon's offer of the winner's stars is refused | a5_1, a5_2, a5_3 |
| A piece of sky with one star falls on Orbi | i1 | Orbi carries it all game and clips it on Pepper's ship: Pepper's own reward | i2, a2_2, a5_2 stills, e2 |
| The cracks look bad | i1 | The sky breaks open like an egg (it was good) | e1, e2 |
| Vex: "I will be first!" | i3 | First for three hours at a locked door; "I shoot the first gold lock!"; last line "next race, I am first!" | a5_1, a5_4, e3 |
| Vex's red feather badge on things he "won" | i3, a1_1, a2_1, a3_1, a4_1, a4_2 | The heart door already covered in his old faded badges; one aimed at the first lock; one thrown at the new planet | a5_1, a5_4, e3 |
| Iron Tortoise ahead like a hill | a1_3 still | Vex wearing a cracked piece of its shell as a hat | a2_1 still |
| Kai: "I will get there first!" / "I am faster that way" | i4, a1_3 | "Keep your stars... so Vex, fly with me!" (she gives up the solo prize) | a5_3 |
| Pepper follows in secret | a1_3 still | Pepper pulls Kai out of the honey; Pepper tows Vex to the red slot; Pepper's scarf in the stars | a3_2, a5_3 still, e2 |
| Pepper: "Two ships can do more than one" | a1_2 | Proved: "I will pull you free! Two ships can do more than one." | a3_2 |
| Zibbo's toaster shows one blue ship and one red ship | a2_2 | "Blue and red, like the toaster" | a5_3 |
| Kai misreads it: "Then blue won" | a2_3 | Blue and red win together | a5_3, e1 |
| Vex lands in Zibbo's window | a2_1 | "And still nobody fixed my window." (the hole still taped over) | e2 |
| The giant asleep, dark gold lock cores on its arms | a4_1 | The locks hold the sky shut and fight back; shooting them frees the giant | a5_4, e1 |
| Vex honks a horn at the giant | a4_2 | The Herald, a horn ship, honks back as the locks' alarm | a5_4 |
| Bosses fought all game | every act | All of them cheering in bubbles in the new sky | e2 |
| Three empty rings of stars | i2 | Goggles, hat and scarf made of stars in the new sky | e2 |
| "ONE SHIP" on the start screen | start | One ship is never enough; "Skybreakers" is said to two pilots | e1 |
| One crack still locked at the edge of the new sky | e3 still | The next race (play again) | next run |

**Running gag 1, "first!" (Vex), six times, each with a new layer:** a boast (i3) → first through the wormhole, into a window, wearing a Tortoise shell hat (a2_1) → first into the Hive Mother's hive, sat on "on purpose" (a3_1) → first to wake the giant, blown away by a snore (a4_2) → first for three hours, flattened at a locked door (a5_1) → his price for teaming up: "I shoot the first gold lock!" (a5_4) → reversal: he shares the win, then claims the next race (e3).

**Running gag 2, the red feather badge (Vex), wordless:** on the screen (i3), the Hornet Queen piece (a1_1), Zibbo's window (a2_1), the honey (a3_1), the Void Reaper (a4_1), the giant's nose (a4_2) → payoff: the heart door already buried in his old faded badges (a5_1) → one aimed at the first lock (a5_4) → one thrown at the new planet (e3).

**Running gag 3, Zibbo's calm about his shop:** the window (a2_1) → hanging by his stuck tongue, still selling the toaster that also shows old races (a2_2) → payoff: "And still nobody fixed my window." (e2).

**Running gag 4, Orbi's spare star, wordless:** lands on Orbi's head (i1) → hugged in i2, a2_2, a5_2 → clipped on Pepper's ship (e2).

**Pepper's rule, twice:** an offer Kai refuses (a1_2) → proof (a3_2). Never a third time.

**Squash gags (rubbery, nobody hurt):** the Hive Mother sitting on Vex's pod like an egg (a3_1); the Null Archon pressing Vex flat at the door (a5_1).

**Bosses stay real opponents in the fights:** the Tortoise, Prism and Archon frown and fire in the stills; the Archon fights because Kai refuses it; the locks and the Herald fire back. Only after the last lock breaks do they appear cheering in bubbles (e2).

**Concrete reasons to play again:** "next race" = a new run; the victory card shows TIME, and Vex's rematch line sends the player at it (section 7); one crack is still locked (e3).

---
