# Version M

## Logline, the idea underneath, the stakes, the story in 10 lines

**Logline:** When the sky cracks, the first pilot to reach the waking Skybreaker gets their shape drawn in stars over every home, every night. Kai, who flies alone because she is fast, races Captain Vex, who is faster, to keep his giant feathered hat out of her sky.

**The idea underneath:** being first alone is not the same as winning. (Never said in a line. The door says it by staying shut for two pilots who each came alone.)

**The stakes, as a 7 year old says it:** "If Vex wins, his big hat shines in our sky every night."

**The sky scoreboard (wordless):** two rings of stars in every sky. One is slowly drawing Vex's hat, one is drawing Kai's goggles. Every cutscene shows how full they are, so the player's sectors move the race. Vex is ahead almost all game.

1. A crack runs across the sky over Kai's home, a piece of sky lands on Orbi's head, and the race begins: the winner's shape will shine over every home, every night.
2. Vex is already first, and on his screen his hat is drawn in stars over Kai's home. Kai launches.
3. Kai beats Vex's Hornet Queen, but his hat is already half drawn in her sky. Pepper offers to guard her back; Kai says she is faster alone, and Pepper follows anyway.
4. At Zibbo's starbase Vex is first again, stuck in the window. Zibbo's toaster shows an old race: a blue ship and a red ship side by side at the giant's door. Kai decides blue won.
5. In the bug hive Kai gets stuck on Vex's shortcut and Pepper pulls her out, teasing. Kai lets her stay ("do not smile"). Her goggles are catching up in the sky.
6. The "moon" is the sleeping Skybreaker. Vex honks at it, is blown away by a snore, and his hat is one star from finished.
7. Kai relapses: "One more star, and Vex wins our sky." She tells Pepper and Orbi to wait and flies on alone.
8. Low point: at the heart door the Null Archon flattens Kai beside Vex. Both came alone, the door stays shut, and the giant starts falling back asleep.
9. The Archon offers Kai the win if she flies home alone. She refuses, calls Pepper (who came anyway) to tow Vex into the red slot, and goes in together. Vex's price: his hat beside her goggles, every night.
10. They shoot open the gold locks that pin the giant. The sky breaks open like an egg; over Kai's home shine her goggles, Pepper's scarf and Vex's hat, two stars too big. Vex: "Fine, we were both first. But next race, I am first!" One crack is still locked.

---


## Shooting script

### Rules for every still (read once)
- Arcade Cel style: one closed navy outline `#0E1030`, base colour + one hard shade + one white highlight, key light top-left, bright saturated colours, space navy `#1B1F4B`, cracks cyan `#35E0FF`. Faces fully lit. Nothing dark, grim or hurt. Squash gags are rubbery cartoon flattening; the character pops back.
- Portrait 2:3 (1024 x 1536). Top third = sky and the big thing; middle third = faces and action; **bottom third calm and low in detail** (floor, clouds, soft stars) for the caption. No face, hand or key object in the bottom third.
- **No words, letters, numbers, signs or symbols in any picture.** Vex's badge is a red disc with a cyan feather, nothing written.
- Real sprites composited, never redrawn: `playership.png` (Kai, blue), `sidekickship.png` (Pepper, orange). Vex flies his small round red pod with a clear bubble top.
- Kai on every image: skin `#A86B45`, three cheek strokes, goggles, headset on her left ear, star patch.
- **The sky scoreboard (new, one overlay set drawn once):** two rings of small stars that shine in every sky, high in the top third. One ring draws Vex's big feathered hat, the other Kai's round goggles. Lit stars are bright gold-white; unlit ones are faint dots. No numbers. Four states:
  - **S1:** hat half lit, goggles two stars.
  - **S2:** hat nearly full, goggles half.
  - **S3:** both one star short, flickering dim.
  - **S4:** both complete, the hat two stars too big, plus a new scarf shape.
- **Gold lock cores:** round gold padlock-like orbs (a shape, no keyholes with symbols) bolted to the giant's arms and chest, joined by thick glowing gold bars to the sky shell above.
- **The heart door:** round, with two openings side by side. One is shaped like Kai's blue ship, the other round like Vex's pod (this answers "why not Pepper?" in the picture).
- Clips: image-to-video from the still. No text, no lip sync, no new characters; ship sprites stay on model.
- Seconds = about 0.5 s per word plus 1.5 s, rounded up to the half second; clip beats at least the clip length (intro and ending 10 s, acts 6 s).

### INTRO (before sector 1, once) 4 beats

**i1** | `cutscene_00_intro_01_sky_cracks` | KAI | "Sky on your head, Orbi! The big race begins." | 6.0 s
Kai on the round landing deck of her home starbase at night, pointing up, other hand on her headset, a dry one-sided smirk, goggles up. Top third: navy sky with three or four bright cyan cracks running from star to star, like the first cracks in an eggshell. Middle: Orbi at her shoulder with a small curved piece of starry sky (navy, cyan edges, one bright star) sitting on its head like a hat, eye-lights crossed looking up at it. Far behind, tiny, the first racing ships streaking toward the cracks. Bottom: plain deck and railings. *The sky-cracks still being drawn; add the sky piece on Orbi and the tiny racers.*

**i2** | `cutscene_00_intro_02_orbi_legend` | ORBI | "Race to the Skybreaker! Stars shaped like the winner will shine over every home, every night." | 9.5 s
Orbi big in the middle, excited arc eyes, antenna blinking yellow, one fin pointing up, the other hugging its piece of sky with the one star. Top: above the home starbase, two empty rings of faint star dots wait to draw a shape; far away, the dark round shape of the giant, its visor lights flickering awake. Kai behind, one eyebrow up, starting to grin. Bottom: soft deck.

**i3** | `cutscene_00_intro_03_vex_on_screen` | VEX | "Captain Vex here, already first! My ships block you, and my hat shines over your home!" | 9.5 s
Vex on a big floating round screen in the sky (plain glowing frame, hanging a little crooked), boasting, cape swirled, huge hat with cyan feather, one arm sweeping toward the sky. Beside the screen, in the real sky, the hat ring has its first star lit. His red feather badge is stuck on the screen's corner; far behind, a wall of red raider ships across the sky lane. Kai from the front, arms folded, unimpressed; Orbi peeking. Bottom: deck, plain. *The Vex-on-a-screen still being drawn; add the one lit star in the hat ring and the badge.*

**i4 (clip)** | `cutscene_00_intro_04_kai_launch` | KAI | "Not over my home, Vex. Orbi, go, I will get there first!" | 10.0 s
Start-screen grammar: Kai bust pulling her goggles down, confident smirk; the blue ship rises behind her toward the biggest crack, the red ship wall small ahead; Orbi by her shoulder. Bottom: deck falling away, clouds. *The launch still being drawn, unchanged.*
**Clip:** slow push in as the goggles settle, and the blue ship climbs toward the crack and the red ships beyond it.

### ACT 1 (after sector 5) 3 beats

**a1_1** | `cutscene_01_act1_01_vex_practice_ship` | VEX | "Fine, that was only my practice ship. I am still first, Kai!" | 7.5 s
Opening gag: Vex in his red pod far ahead, hat over his eyes, nose in the air, slapping his red feather badge onto a floating piece of the popped Hornet Queen as if he won it. The yellow-and-orange Queen pops into puffs and sparkles; its little robot face floats off in a clear bubble, sulking. Top: the blue ship, small, behind him. Bottom: soft stars.

**a1_2** | `cutscene_01_act1_02_hat_in_sky` (new) | PEPPER | "Kai, look up, Vex's hat is already in our sky! You shoot ahead, I shoot behind." | 9.5 s
Over the home starbase, scoreboard S1: the hat ring half lit and glowing, the goggles ring with only two stars. Pepper's bust (big round orange helmet, teal scarf flying) pointing up at it with one arm and holding up two fingers with the other ("two of us"); the orange ship behind her. Kai beside her, frowning up at the hat, jaw set. Bottom: clouds.

**a1_3 (clip)** | `cutscene_01_act1_03_pepper_follows` | KAI | "Thanks, Pepper, but I am faster alone. Watch me pass his Iron Tortoise." | 8.0 s
Kai bust, chin up, dry smirk, a small "no thanks" wave. Behind and above: the blue ship climbing over a row of cosy domed moon towns toward red raider sprites and the huge armoured Iron Tortoise rising like a hill with a frown. Picture gag: the orange ship is already right on the blue ship's wing, keeping up perfectly; Pepper in her round window, finger on her lips, innocent. Bottom: soft clouds.
**Clip:** the blue ship banks and speeds up, and the orange ship copies every wiggle without falling back.

### ACT 2 (after sector 10) 3 beats

**a2_1** | `cutscene_02_act2_01_vex_in_window` | ZIBBO | "Friend, Vex came through the wormhole first. Right into my window!" | 7.0 s
Opening gag, best picture: inside Zibbo's cosy purple-and-green shop. Vex's red pod stuck nose-first through the big round window, starry space and a swirling cyan wormhole outside; Vex's legs kick in the air; on his head, a cracked plate of the beaten Iron Tortoise's shell worn like a helmet, his feather poked through a crack. A fresh red badge on the cracked glass. Zibbo stands calmly in front, polite smile, pink tongue, no teeth. Kai at the door, trying not to laugh. Through the window, small: the scoreboard (hat nearly full, goggles half, state S2). Bottom: shop floor, plain.

**a2_2** | `cutscene_02_act2_02_zibbo_toaster` | ZIBBO | "My toaster also shows old races. One blue ship, one red ship, side by side." | 9.0 s
Zibbo hangs over his counter by his long frog tongue, stuck to the top shelf, still smiling, proudly holding up a chunky shiny kitchen toaster toward Kai as if selling it. From its slots rises a glowing cyan hologram: the giant's round door, and two tiny ships at it, one blue, one red, **noses exactly level**. One piece of toast floats in the hologram. Kai leaning on the counter, one eyebrow up; Orbi beside her, hugging its spare star. *The "Zibbo with Kai at the starbase" still being drawn; the hologram rises from the toaster.*

**a2_3 (clip)** | `cutscene_02_act2_03_blue_wins` | KAI | "Blue looks in front, so blue won. I will too, starting with the bug hive!" | 9.0 s
Kai bust, goggles down, cocky grin; her thumb casually covering the red ship in the floating hologram (picture gag: the two ships are clearly level). Behind: the blue ship diving into a swirling cyan wormhole; deep inside, a warm gold glow and round bug shapes (the hive, next). The orange ship small, following. Bottom: clouds rushing.
**Clip:** the wormhole spins, the blue ship dives in, and the orange ship hurries in after it.

### ACT 3 (after sector 15) 3 beats

**a3_1** | `cutscene_03_act3_01_vex_honey` | VEX | "First into the Hive Mother's hive! I got stuck in her honey on purpose." | 8.5 s
Opening squash gag: a giant round golden hive wall. Vex's pod stuck in a huge shiny honey blob, and the Hive Mother, a big round fuzzy mother bug with soft happy eyes and tiny wings, sitting on it like a hen on an egg, squashing it into a rubbery oval with a proud, loving face. Vex leans out from under her, sticky, grinning, one finger up; hat glued upside down; his badge on the honey. Three small bugs stare at him. Bottom: soft golden haze.

**a3_2 (clip)** | `cutscene_03_act3_02_pepper_tow` | PEPPER | "Hold still, Kai! You are very fast for someone stuck to a wall." | 8.0 s
The blue ship stuck by one wing in a honey blob on the hive wall, on the same honey trail as Vex's shortcut; the orange ship pulling it free on a glowing cyan tow line. Middle: Pepper's bust, both hands on a lever, big pleased grin, scarf flying; Kai beside her, embarrassed, arms crossed. Background: the Hive Mother still sitting on Vex. Bottom: calm golden haze.
**Clip:** the tow line pulls, the honey stretches long and pops, and both ships shoot upward together.

**a3_3** | `cutscene_03_act3_03_crystal_sky` | KAI | "Fine, you can stay, and do not smile. Next, the Crystal Prism!" | 7.5 s
Top two thirds: a crack opening onto a shining world of pink and pale-blue crystal spires. On the tallest, the Crystal Prism, a big smug crystal with a frowning face, firing beams, a row of mirror copies of Kai's ship in its faces, all flying the wrong way. High in the sky, scoreboard S2: Kai's goggles half drawn beside the nearly full hat, closing in. Middle: Kai pointing ahead, not looking at Pepper; Pepper beside her, grinning hugely anyway. Bottom: soft clouds.

### ACT 4 (after sector 19) 3 beats

**a4_1 (clip)** | `cutscene_04_act4_01_giant_found` | ORBI | "Kai, that is not a moon. That is the Skybreaker, and it is still asleep!" | 9.0 s
Hook: the giant fills the upper sky like a moon: round gunmetal body, red panels, gold trim, a visor of round lights flickering dimly like dreaming, long arms folded, fingertips drawing cyan cracks in its sleep. Dark gold lock cores on its arms and chest. On its chest a big round heart door, closed. Small blue and orange ships for scale. Bottom-right, small: the beaten Void Reaper, a grumpy crescent broom ship, sulkily sweeping sparkles off the crystal doorstep, a Vex badge on its handle. Middle-left: Kai, small, wide eyes, grin. Bottom: low crystal spires. *The "moon-sized Skybreaker found" still being drawn; add the dark locks and the small Reaper.*
**Clip:** slow push toward the giant as it breathes in its sleep, and one fingertip twitches and draws a new crack.

**a4_2** | `cutscene_04_act4_02_vex_snore` | VEX | "First again, Kai! Wake up, big one, and give the winner his stars!" | 8.0 s
Close on the giant's huge rounded visor. Vex's tiny red pod at it, Vex leaning out with a little horn; a red badge already on the giant's nose. A huge soft puff of snore air (cyan swirl lines) blows the pod away spinning; his hat flies off the other way. Above, the hat ring is one star from full (S3 for the hat, goggles still a few short). Kai's and Pepper's ships hold steady, small. Bottom: gunmetal hull, plain.

**a4_3** | `cutscene_04_act4_03_kai_goes_alone` (new) | KAI | "One more star, and Vex wins our sky. Wait here, both of you, I am faster alone." | 10.0 s
Cliffhanger: Kai bust in her cockpit, goggles down, eyes on the almost finished hat above, worried and set (not cold). Behind her, her blue ship shooting off alone across the giant's body toward the heart door, past rows of round guard robots lighting up orange and turning toward her. On a ledge: Pepper's orange ship stopped, Pepper with arms folded and a knowing little grin (she will follow), Orbi beside her hugging the spare star, blinking. Far ahead, the square Null Archon at the heart door. Bottom: plain hull.

### ACT 5 (after sector 21) 4 beats

**a5_1** | `cutscene_05_act5_01_both_flat` (new) | VEX | "Welcome to first place, Kai. Three hours of this, and now the giant is going back to sleep!" | 10.5 s
The low point, and a squash gag. The giant round heart door, shut, covered in dozens of red badges, the lower ones faded pink and peeling. Its two openings (ship-shaped and round) dark. The Null Archon, a huge square frowning door guard like a living door press, sits pressed down on the floor in front of it. Under its edge, side by side and rubbery flat: Vex, waving cheerfully, hat flat, feather drooping; and Kai, flat too, her goggles askew, eyes looking back the way she came, where no friend is. Their two ships parked apart. Above: the giant's visor dimming in a big slow yawn, the cracks starting to close, scoreboard S3 (both shapes one star short, flickering). Bottom: plain hull floor.

**a5_2** | `cutscene_05_act5_02_archon_offer` | NULL ARCHON | "Blue pilot, fly home alone. Only your stars will shine, never his." | 7.5 s
Kai popped back into shape, in her ship. The Archon, huge and square, leans down toward her alone; above its hands floats her goggles shape in stars, complete and glowing, while Vex's hat shape fades beside it. Behind it, a small round side exit glows open, sized for one blue ship. Kai looking at the stars, tempted for one second. Vex small behind, popped back, watching. The two dark door openings above. Bottom: plain hull floor.

**a5_3** | `cutscene_05_act5_03_kai_refuses` | KAI | "Keep your stars. Pepper, tow Vex to the red slot, and we go in together!" | 9.0 s
Kai pushing the floating goggle stars back toward the Archon with one flat hand, dry smirk, head turned back, pointing at the round opening. Swooping in from behind: Pepper's orange ship (she came anyway), Orbi riding on top waving its spare star, her cyan tow line already hooked to Vex's pod and pulling it toward the round opening. Vex surprised, hat pushed back. A small thought cloud (pictures only) over Kai: the toaster hologram of the two level ships. The Archon frowning harder, fists clenching. Bottom: plain floor.

**a5_4 (clip)** | `cutscene_05_act5_04_locks_fight` | VEX | "Fine, but my hat shines beside your goggles, every night. And I shoot the first gold lock!" | 10.0 s
Cliffhanger: Vex slapping Kai's hand in a high five, big grin, a fresh badge aimed at the nearest lock. Both openings light up, the blue ship and the red pod in them nose to nose, level. Above, the giant wakes: visor lights open warm and hopeful, but its huge arms are pinned by its own glowing gold lock cores, joined by thick gold bars to the cracked sky shell. The locks sprout turrets and fire bright shots; the Herald, a long horn-shaped ship with puffed cheeks, perches on the biggest lock, honking; the Null Archon rises in front of the door, fists up. Pepper's orange ship just behind. Bottom: soft pale-lilac clouds.
**Clip:** the high five, both openings glow, the giant pulls at the gold bars and they hold, and the ships dive at the Archon and the first lock.

### ENDING (after sector 24) 3 beats

**e1** | `cutscene_06_ending_01_locks_open` | SKYBREAKER | "Every lock is open, Skybreakers. Now, break the sky!" | 6.0 s
Hook: the giant free, the gold locks bursting into gold confetti, the bars falling away, its visor lights curved like a smile. One huge hand palm up with the blue ship and the red pod side by side, noses level, the orange ship just above; the other hand reaching up to the sky shell, where one long bright crack opens. Kai and Vex bust-size in front, both looking up, matching grins.

**e2** | `cutscene_06_ending_02_sky_opens` | ZIBBO | "Friend, a whole new sky! And still nobody fixed my window." | 7.0 s
The sky breaks open like an eggshell onto a bigger, brighter sky of pink and teal planets. Scoreboard S4 over Kai's home starbase: her goggles, Pepper's long scarf, and Vex's hat, two stars too big, side by side. Orbi clipping its spare star onto Pepper's orange ship. All beaten bosses float in clear bubbles, cheering: Hornet Queen, Iron Tortoise, Hive Mother, Crystal Prism, Void Reaper, Null Archon (finally smiling) and the Herald (tooting). Kai looking up at the too-big hat with a grudging smirk. Front: Zibbo at his starbase window, calm, holding his toaster, the window still taped over in a pod-shaped hole. Bottom: soft starry navy.

**e3 (clip)** | `cutscene_06_ending_03_next_race` | VEX | "Fine, we were both first. But next race, I am first!" | 10.0 s
Vex's red pod already zooming toward a far new planet, Vex leaning back, pointing at himself, a badge flying from his hand. Kai bust in front, goggles down, dry smirk, leaning forward to chase, one hand waving Pepper up beside her. At the far edge of the new sky, one small crack still glows shut with a little gold lock on it. Zibbo small in a corner, waving the toaster. Bottom: soft stars.
**Clip:** the pod zips off first, Kai pulls her goggles down, and the blue and orange ships rise after it together toward the locked crack.

**Translator notes:**
- **"first"** is the same single word every time (he ראשון, ar الأول, ja 一番, zh 第一). "Both first" uses it too (he שנינו ראשונים, ja 二人とも一番).
- **"first place"** is the normal race term.
- **"every night"** and **"never his"** are literal.
- **"side by side"** means next to each other, level.
- **"slot"** is the opening in the door (a hole shaped for a ship), not a coin slot.
- **"tow"** is pull with a line.
- **"toaster"** is an ordinary kitchen toaster (he טוסטר, ar محمصة خبز, zh 烤面包机, ja トースター).
- **"stuck to a wall"** is literal (honey).
- **"do not smile"** is literal.
- **"Stars shaped like the winner"** is a constellation in the winner's shape, never a word for photo.
- **Genders:** Kai and Pepper are girls, Vex is a boy, and Orbi and the Skybreaker are neutral.

---


## Setups and payoffs, running gags

| Setup | Where | Payoff | Where |
|---|---|---|---|
| The winner's shape shines over every home, every night | i2 | Vex's price: his hat beside her goggles, every night | a5_4, e2 |
| Vex's hat begins in the sky over Kai's home | i3 | The scoreboard fills every cutscene; the hat ends two stars too big beside her goggles | a1_2, a2_1, a3_3, a4_2, a5_1, e2 |
| Kai: "I will get there first!" | i4 | "Fine, we were both first." | e3 |
| Kai: "I am faster alone" | a1_3 | Relapse: "I am faster alone" again, and it gets her flattened | a4_3, a5_1 |
| Pepper follows although told no | a1_3 still | She follows again after a4_3 and makes the climax possible by towing Vex | a5_3 |
| Pepper offers a job: "You shoot ahead, I shoot behind" | a1_2 | Pulls Kai off the honey; tows Vex to the round opening | a3_2, a5_3 |
| Toaster hologram: blue and red ships, noses level | a2_2 | The door's two openings; both ships nose to nose; "both first" | a5_3 thought cloud, a5_4, e1, e3 |
| Kai misreads it: "Blue looks in front, so blue won" | a2_3 | Blue and red arrive level and win together | a5_4, e3 |
| The giant asleep, dark gold locks on its arms | a4_1 | The locks pin it and fire; shooting them is a rescue | a5_4, e1 |
| The giant yawning back to sleep (the clock) | a5_1 | Wakes when both openings light | a5_4 |
| Orbi's piece of sky with one star | i1 | Clipped on Pepper's ship; Pepper's scarf in the stars | e2 |
| One crack still locked | e3 | The next race | play again |

**Running gag 1, Vex's "first" (spoken), with Vex really ahead:** "already first" (i3) → "still first" after losing his Queen (a1_1) → first through the wormhole, into the window (a2_1) → first into the hive, sat on "on purpose" (a3_1) → "First again", one star from winning, blown away by a snore (a4_2) → "Welcome to first place", flat at a shut door (a5_1) → his price includes the first gold lock (a5_4) → "we were both first", then claims the next race (e3). He wins every leg of the race; he loses only the thing a single racer cannot win.

**Running gag 2, Zibbo's window:** Vex lands in it (a2_1) → still taped over in a pod-shaped hole: "And still nobody fixed my window." (e2).

**The feather badge (wordless):** on the screen (i3), the Queen piece (a1_1), the window (a2_1), the honey (a3_1), the Reaper (a4_1), the giant's nose (a4_2), the door buried in old faded badges (a5_1), one aimed at a lock (a5_4), one thrown at the new planet (e3).

Not a gag but a device: the sky scoreboard (four overlay states). Orbi's spare star is a prop with one payoff (e2), not a running gag. Squash gags happen twice as story events (a3_1, a5_1). No other recurring gags.

**Concrete reasons to play again:** "next race" = a new run; the victory card shows TIME and says Vex wants a rematch (section 6); one crack is still locked (e3).

---
