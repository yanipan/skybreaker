# Skybreaker story, final: "The Sky Race"

Status: writing only, 27/11/2026. Nothing in the game reads this file yet. This is the final version: `STORY_V3.md` with the steals from the three-story panel (`PANEL_THREE_STORIES.md`) merged in. It replaces V2 and the old story in `scripts/CutsceneData.gd`. Working files: `V3_PITCHES.md` (premise, pitches), `STORY_V3.md` (history).

Structure kept exactly as the code has it: 7 cutscenes, same triggers (intro once before sector 1; after sectors 5, 10, 15, 19, 21; ending after 24), beats 4, 3, 3, 3, 3, 4, 3 (23: act 5 has one extra beat, so Vex can answer Kai), one clip per cutscene, tap to skip. CutsceneData reads plain arrays, so the extra beat needs no structural code change.

---

## 1. Logline, controlling idea, the story in 10 lines

**Logline:** Once every thousand years a moon-sized machine wakes to break the sky open, and the first pilot to reach it becomes a picture made of stars. Kai, who has never needed help, races the loudest cheater in the sky to get there first.

**Controlling idea:** You break the sky when you stop flying alone. (Never said in a line. The door says it by not opening.)

**The twist:** Vex wins the race. He gets there first and the giant's door will not open for him. It only opens for two ships, a blue one and a red one, flying in together. To finish, Kai has to ask her rival to fly with her.

1. A crack runs across the sky over Kai's home, and a piece of sky falls on Orbi's head.
2. Orbi knows what it means: the Skybreaker is waking, and the winner of the race to it gets a picture made of stars.
3. Captain Vex shouts from every screen that his robot ships will block everyone, because he will be FIRST. Kai launches.
4. Kai pops Vex's Hornet Queen; Vex sticks his red feather badge on the pieces anyway. Pepper offers to fly with Kai. Kai says no: "I am faster that way." Pepper follows anyway.
5. At Zibbo's starbase, Vex has come out of the wormhole first, right into Zibbo's window. Zibbo's toaster (it also shows old pictures) shows the last race: one blue ship and one red ship. Kai thinks it means blue won.
6. In the bug hive, the Hive Mother sits on Vex's honey-stuck pod like an egg ("on purpose"). Kai gets a wing stuck too, and Pepper pulls her out. Kai lets Pepper stay.
7. Past the crystal sky, what looks like a moon is the Skybreaker, asleep. Vex honks at its nose and is blown away by a snore. Its guards wake up.
8. At the giant's heart door, covered in Vex's old badges, Vex has been first for three hours, flattened by the Null Archon each time he knocks. The door has a blue slot and a red slot, just like the toaster's picture. Kai asks her rival to fly in with her. Vex: "Fine, but I go through the door FIRST!"
9. The giant wakes, but its own gold locks hold the new sky shut, and it cannot open them itself. "Shoot my gold locks, and set the sky free!" Kai, with Vex riding in her wake, fights past the Herald and the locks.
10. Every lock is open: "Now, break the sky!" The sky opens like an egg onto a bigger sky. Zibbo: "And still nobody fixed my window." Vex: "Fine, we won together. But next race, I am FIRST!" (Play again: beat your time.)

**What "Skybreaker" and "break the sky" mean:** the sky is a shell. Behind it is a bigger sky nobody has seen. The Skybreaker is a friendly old machine made to break the shell open once in a thousand years, the way a chick breaks its egg. But the shell is held shut by gold lock cores on the giant's own arms and chest, built so that no single pilot could ever take the sky alone; the giant cannot open them itself. Only a blue ship and a red ship together can shoot them open. So the final fight is a rescue: the locks fight back, the giant strains against them, and when the last lock breaks, the giant can finally do its job. Breaking the sky is earned, and it is the best thing that can happen, so the start-screen line "24 SECTORS · ONE SHIP · BREAK THE SKY" is the race's goal. "ONE SHIP" is Kai's belief at the start; the story's joke is that one ship is never enough.

---

## 2. Cast

All lines follow the character bible rules (no idioms, no puns, no teasing the player's skill, no money talk). Every character has one fixed comic manner and nobody borrows another's.

### Kai (hero, the player)
- **Role:** the best young pilot of her home sky, 12 to 14. The race is her chance to prove it.
- **Want:** be first to the Skybreaker, alone.
- **Flaw (misbelief):** "If I need help, I am not really the best." She is a little like Vex ("I will get there first!"), and she does not see it.
- **Arc:** refuses Pepper (a1_3) → is pulled out of the honey by Pepper (a3_2) → lets her stay (a3_3) → asks "stay close" (a4_3) → asks her rival to fly with her (a5_2).
- **Comic manner:** dry, confident, understated; the one-sided smirk. She opens the story with a dry line (i1).
- **How she talks:** short, sure, a little cocky; never mean.
  - "Orbi, a piece of the sky just fell on you."
  - "Thanks, Pepper, but I fly alone. I am faster that way."
- **Voice casting:** girl, sounds 12 to 13, warm, quick, a grin in the voice; dry rather than loud.

### Captain Vex (rival, leader of the red robot raiders)
- **Role:** the cheater who really is fast. He sends his "best ships" to block every racer and takes every shortcut. Every shortcut punishes him on screen (window, honey, snore, a flattening door guard), so cheating never looks like it works.
- **Want:** his name in the stars, first and alone. Underneath: to be Kai's equal.
- **Flaw:** he has to be first at everything, even being stuck.
- **Comic manner:** exaggerated boasting, then claims the disaster was on purpose. **Wordless mark:** a round red badge with his cyan feather on it (no letters), slapped on everything he says he "won".
- **How he talks:** big, theatrical, about himself; always admits a good fight.
  - "Captain Vex here! My ships will block you all, and I will be FIRST!"
  - "First into the bug hive! I got stuck in the honey on purpose."
- **Voice casting:** boy, sounds 15 to 16 trying to sound grown up; booming, then squeaky when things go wrong; leans on the word "FIRST" (stressed, not shouted).

### Pepper (best friend, the orange sidekick ship)
- **Role:** Kai's best friend, 11. Kai says no to her, and she follows anyway: that is why the orange sidekick ship can join you from the shop and the pickup. At the climax she is the one who tows Vex's sulking pod to the red slot.
- **Want:** fly next to Kai. Be right about it.
- **Flaw:** a little too happy to be right.
- **Comic manner:** cheerful stubbornness; says her one rule twice, and the second time it is proved.
- **How she talks:** fast, bright, starts with "Kai".
  - "Kai, wait for me! Two ships can do more than one!"
  - "Hold still, Kai, I will pull you free! Two ships can do more than one."
- **Voice casting:** girl, sounds 10 to 11, bright and fast, a laugh close to the surface.

### Orbi (robot helper, mission control)
- **Role:** the ball-shaped robot who flies with Kai. Knows the old stories; says the big reveals. Never recaps what the player just did.
- **Want:** Kai safe, and the race done properly.
- **Flaw:** believes the legend exactly as told ("the winner"), so Orbi is wrong about the rule too.
- **Comic manner:** calm understatement in front of huge things, even with a piece of sky on its head.
  - "The Skybreaker wakes! The winner gets a star picture."
  - "Kai, that is not a moon. That is the Skybreaker, and it is still asleep!"
- **Voice casting:** gender-neutral, light, kind and precise; a soft shimmer in post; a short beep before each line (sound only).

### Zibbo (frog trader at the starbase)
- **Role:** keeps the pit stop on the race road (the shop). Has seen races before; his toaster, which also shows old pictures, holds the only picture of the last one.
- **Want:** happy pilots and an unbroken window.
- **Flaw:** too calm; tells the most important clue as if it were a toaster feature.
- **Comic manner:** deadpan, polite understatement while things crash into his shop. Gets the last word in the ending.
  - "This toaster shows the last sky race. One blue ship, one red ship."
  - "Friend, a whole new sky! And still nobody fixed my window."
- **Voice casting:** male, jolly uncle about 50, round warm vowels, slow, a chuckle.

### The Skybreaker (the giant, final boss)
- **Role:** a moon-sized, friendly old machine made to break the sky open once in a thousand years. Its own gold lock cores hold the shell shut and it cannot open them itself; only a blue and a red ship together can. The locks fight back (they have their own guns, and the Herald is their alarm), so the final fight is a real fight and a rescue. It speaks twice.
- **Want:** to be freed to do its job.
- **How it talks:** slow, deep, very few words, hopeful.
  - "Blue and red, at last! Shoot my gold locks, and set the sky free!"
  - "Every lock is open, thanks to you two. Now, break the sky!"
- **Voice casting:** very deep and slow, warm, a patient old giant who has waited a long time; a little echo. Never growly.

### Bosses (faces and reasons; no new speakers)
| Boss | Sector | Face | Why you fight it | Where a picture shows it |
|---|---|---|---|---|
| Hornet Queen | 4 | vain buzzing robot hornet | Vex's first blocker ship | a1_1: popping into sparkles, Vex's badge stuck on a piece |
| Iron Tortoise | 8 | proud slow armoured shell | Vex's toughest blocker | (in play only) |
| Hive Mother | 12 | round fuzzy mother bug, big soft eyes, very protective | thinks everything round in her hive is her egg, Vex's pod included; she guards the honey shortcut | a3_1: sitting on Vex's pod like a hen on an egg (squash gag) |
| Crystal Prism | 16 | smug crystal show-off, loves its own reflection | fills the crystal sky with mirror copies of every racer to make them crash | a3_3: smirking on its spire, a row of mirror Kais reflected in its faces |
| Void Reaper | 19 | grumpy crescent broom ship | sweeps every racer off the giant's doorstep | a4_1: small, sweeping sparkles off the doorstep, a Vex badge stuck on its handle |
| Null Archon | 22 | huge square, frowning door guard, like a living door press | slams down on anyone who touches the heart door | a5_1: Vex flat as a pancake under its edge (squash gag) |
| The Herald | 24 | long horn-shaped ship with puffed-out cheeks | the locks' alarm: honks and fires at anyone near the gold locks | a5_4: perched on a gold lock, cheeks puffed, honking |
| The Skybreaker | 24 | the giant, straining against its own gold locks | its locks fight back; shoot them to free the sky | a5_4, e1 |

No new character added. Names are 1 to 2 syllables and easy in every script listed in V2's check (Kai, Orbi, Pepper, Zibbo, Vex). No narrator any more: the story opens on a character line.

---

## 3. Acts, sector groups and bosses

| Cutscene before it | Act | Sectors | In the story | Boss | Why you fight |
|---|---|---|---|---|---|
| Intro | 1 Earth Defense | 1-5 | The race starts over Kai's home | Hornet Queen (4) | Vex's first blocker ship |
| Act 1 (after 5) | 2 Outer Colonies | 6-10 | Pirate Skies: chasing Vex's fleet over the moon towns; Colony Fall = sky pieces falling from the cracks | Iron Tortoise (8); Hornet mini-boss (6) | Vex's toughest blocker |
| Act 2 (after 10) | 3 Insectoid Swarm | 11-15 | Vex's shortcut through the bug hive | Hive Mother (12) | She guards the honey and thinks every round thing is her egg |
| Act 3 (after 15) | 4 Crystal Dominion | 16-19 | The crystal sky; Heart of Glass = the giant's crystal doorstep | Crystal Prism (16), Void Reaper (19) | The Prism's mirror copies trick racers; the Reaper sweeps them off the doorstep |
| Act 4 (after 19) | 5 The Heart | 20-22 | Flying across the sleeping giant's body to its heart door; Pulse Conduit = its heartbeat shakes the sky | Null Archon (22) | It slams down on anyone who touches the heart door |
| Act 5 (after 21) | 6 Null Reach | 23-24 | The edge of the sky, where the gold locks hold the shell shut | The Herald, then The Skybreaker (24) | The Herald is the locks' alarm; the locks on the giant fight back |
| Ending (after 24) | | | The sky breaks open | | |

Glue for things the player meets every run:
- **Red raiders** are Vex's robot blocker ships. Ships pop; robots float off in bubbles.
- **Wormholes** between sectors are the race's doors (Vex goes through first and lands in Zibbo's window).
- **The starbase shop** is Zibbo's pit stop on the race road.
- **The sidekick** is Pepper, following Kai although Kai said no. Hiring her in the shop is the player making Kai's better choice early.
- **Co-op** is the story's point: the door opens for two.
- **Single-player finale:** Vex's red pod rides in Kai's engine trail (as Pepper did in a1_3), shown in the a5_4 picture and clip; the player flies the fight.
- **Mini-bosses** are Vex's spare blockers and the guards trying again.
- **Leaderboard and the victory card's time** are "the next race".

---

## 4. Shooting script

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
| i1 | `cutscene_00_intro_01_sky_cracks` | KAI | Orbi, a piece of the sky just fell on you. | 6.5 |
| i2 | `cutscene_00_intro_02_orbi_legend` | ORBI | The Skybreaker wakes! The winner gets a star picture. | 6.0 |
| i3 | `cutscene_00_intro_03_vex_on_screen` | VEX | Captain Vex here! My ships will block you all, and I will be FIRST! | 8.5 |
| i4 (clip) | `cutscene_00_intro_04_kai_launch` | KAI | Not tonight, Vex. Orbi, let's go, I will get there first! | 10.0 |

- **i1 (whoa + joke):** Kai on the round landing deck of her home starbase at night, pointing up, other hand on her headset, a dry one-sided smirk, goggles up. Top third: navy sky with three or four bright cyan cracks running from star to star, like the first cracks in an eggshell. Middle: Orbi floating at her shoulder with a small curved piece of starry sky (navy with two stars, cyan edges) sitting on its head like a hat; Orbi's eye-lights crossed, looking up at it. Bottom: plain deck and railings. *Reuses the sky-cracks still being drawn; add the sky piece on Orbi.*
- **i2:** Orbi big in the middle, excited arc eyes, antenna blinking yellow, one fin pointing up (the sky piece now held in the other fin). Top: far away, the faint dark round shape of the giant, its visor lights flickering awake; beside it a round empty ring of stars waiting for a picture to be drawn inside. Kai behind, one eyebrow up, starting to grin. Bottom: soft deck.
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
- **a1_3 (visual joke):** Kai bust, front, chin up, dry smirk, a small "no thanks" wave. Behind and above: the blue ship flying up alone toward red raider sprites over a row of cosy domed moon towns. Right behind the blue ship, tucked into its engine trail, the orange ship sprite sneaking along; in a little round window, Pepper with a finger on her lips. Bottom: soft clouds.
- **a1_3 clip (6 s):** the blue ship climbs toward the moon towns; the orange ship slips in behind it and copies every wiggle; camera pushes up.

### ACT 2 (after sector 10) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a2_1 | `cutscene_02_act2_01_vex_in_window` | ZIBBO | Friend, Vex came through the wormhole first. Right into my window! | 7.0 |
| a2_2 | `cutscene_02_act2_02_zibbo_toaster` | ZIBBO | This toaster shows the last sky race. One blue ship, one red ship. | 8.0 |
| a2_3 (clip) | `cutscene_02_act2_03_blue_wins` | KAI | Blue and red, like me and Vex? Then blue won, and I will too! | 8.5 |

- **a2_1 (joke, best picture):** inside Zibbo's cosy purple-and-green shop. Vex's red pod is stuck nose-first through the big round shop window, starry space and a swirling cyan wormhole outside; Vex's legs kick in the air, his hat on the floor, and a fresh red feather badge stuck on the cracked glass. Zibbo stands calmly in front of it, holding a gadget, polite smile, pink tongue, no teeth. Kai at the door, trying not to laugh. Bottom: shop floor, plain.
- **a2_2 (setup + gadget gag):** Zibbo behind the counter proudly holding up a chunky shiny toaster. From its two slots rises a small glowing cyan hologram: the giant machine opening a round door, and at the door two tiny ships side by side, one blue, one red. One piece of toast is stuck halfway out of a slot, floating in the hologram. Kai leaning on the counter, chin on hand, one eyebrow up at the toaster; Orbi on the counter, eye-lights wide. *Reuses the "Zibbo at the starbase with Kai" still: the hologram now rises from a toaster in his hands; composite the two tiny ships (blue ship sprite and Vex's red pod) into the hologram.*
- **a2_3:** Kai bust, goggles down, cocky grin, one thumb pointing at herself. Behind: the blue ship diving into a round swirling cyan wormhole; deep inside it, a warm gold glow and tiny round bug shapes (the hive, next). The orange ship small, still following. Bottom: clouds rushing.
- **a2_3 clip (6 s):** the wormhole spins; the blue ship dives in; the orange ship hurries in after it; camera pushes through the ring into gold light.

### ACT 3 (after sector 15) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a3_1 | `cutscene_03_act3_01_vex_honey` | VEX | First into the bug hive! I got stuck in the honey on purpose. | 8.0 |
| a3_2 (clip) | `cutscene_03_act3_02_pepper_tow` | PEPPER | Hold still, Kai, I will pull you free! Two ships can do more than one. | 9.0 |
| a3_3 | `cutscene_03_act3_03_crystal_sky` | KAI | Okay, okay, you can stay. Now, past the crystal guards! | 6.5 |

- **a3_1 (squash gag, Hive Mother's face):** a giant round golden hive wall. Vex's pod stuck in a huge shiny blob of honey, and the Hive Mother, a big round fuzzy mother bug with big soft happy eyes and tiny wings, sitting on top of the pod like a hen on an egg, squashing it into a rubbery oval with a proud, loving face. Vex leans out from under her, sticky, grinning proudly, one finger up; his hat glued upside down on his head; his red badge stuck on the honey. Three small cartoon bugs stare at him. Bottom: soft golden haze.
- **a3_2 (turn):** the blue ship sprite with one wing stuck in a honey blob on the hive wall; the orange ship pulling it free on a glowing cyan tow line. Middle: Pepper's bust, both hands on a lever, big determined grin, scarf flying; Kai beside her, surprised and a little embarrassed. In the background, the Hive Mother still sitting on Vex. Bottom: calm golden haze.
- **a3_2 clip (6 s):** the tow line pulls, the honey stretches long and pops; both ships shoot upward together; Pepper's scarf whips.
- **a3_3 (whoa, Crystal Prism's face):** top two thirds: a crack in the sky opening onto a shining world of pink and pale-blue crystal spires. On the tallest spire, the Crystal Prism, a big smug crystal with a face, admiring itself, and in its shiny faces a row of mirror copies of Kai's ship, all flying the wrong way. Middle: Kai and Pepper side by side; Kai rolling her eyes with a smile, one hand waving "fine"; Pepper punching the air. Bottom: soft clouds.

### ACT 4 (after sector 19) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a4_1 (clip) | `cutscene_04_act4_01_giant_found` | ORBI | Kai, that is not a moon. That is the Skybreaker, and it is still asleep! | 9.0 |
| a4_2 | `cutscene_04_act4_02_vex_snore` | VEX | First! Wake up, big one, the winner is here! | 6.0 |
| a4_3 | `cutscene_04_act4_03_guards_wake` | KAI | Its guards are waking up, and they want a game! Pepper, Orbi, stay close. | 8.5 |

- **a4_1 (whoa):** the giant fills the upper sky like a moon: round gunmetal body, red panels, gold trim, a visor of round lights flickering dimly like dreaming, long arms folded around itself, fingertips drawing cyan cracks in its sleep. Round gold lock cores sit on its arms and chest, dark for now. On its chest a big round door, closed. Small blue and orange ships for scale. Bottom-right, small: the beaten Void Reaper, a grumpy crescent-shaped broom ship, sulkily sweeping sparkles off the giant's crystal doorstep, a red Vex badge stuck on its handle. Middle-left: Kai, small, wide eyes, excited grin. Bottom: low crystal spires. *Reuses the "moon-sized Skybreaker found" still; add the dark lock cores and the small Reaper.*
- **a4_1 clip (6 s):** slow push toward the giant; it breathes slowly in its sleep; one fingertip twitches and draws a new crack.
- **a4_2 (joke):** close on the giant's huge rounded visor. Vex's tiny red pod hovers at it, Vex leaning out with a little horn; a red feather badge already stuck on the giant's nose. A huge soft puff of snore air (cyan swirl lines) blows the pod away spinning; his hat flies off the other way. Kai's blue ship and Pepper's orange ship hold steady, small. Bottom: gunmetal hull, plain.
- **a4_3 (hook):** Kai bust, goggles down, focused, one hand out to her side as if keeping friends close. Behind her, across the giant's gunmetal body, rows of small round guard robots light up gold and cyan one by one, bouncing like players warming up for a game. Pepper and Orbi close at her shoulders. Bottom: plain hull.

### ACT 5 (after sector 21) 4 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a5_1 | `cutscene_05_act5_01_vex_waiting` | VEX | I have been first for three hours, and it still will not open! | 8.0 |
| a5_2 | `cutscene_05_act5_02_two_slots` | KAI | Blue and red, just like Zibbo's toaster! Vex, will you fly in with me? | 8.5 |
| a5_3 | `cutscene_05_act5_03_vex_answers` | VEX | Fly with you? Fine, but I go through the door FIRST! | 7.0 |
| a5_4 (clip) | `cutscene_05_act5_04_giant_wakes` | SKYBREAKER | Blue and red, at last! Shoot my gold locks, and set the sky free! | 8.5 |

- **a5_1 (squash gag, Null Archon's face, badge payoff):** the giant round heart door, huge and shut, covered from edge to edge in dozens of red feather badges, the lower ones faded pink and peeling (all his earlier tries). Sitting on top of the door: the Null Archon, a huge square frowning door guard like a living door press, just slammed down; Vex lies flat as a pancake under its edge, rubbery and unhurt, his pod parked beside him, his hat flat too, the feather drooping. Kai, Pepper and Orbi arriving, small, puzzled. Bottom: plain hull floor.
- **a5_2 (the turn, Kai's choice):** close on the door: two round slots side by side, one glowing blue (Kai's ship lined up in front of it), one red slot still dark. Pepper's orange ship is towing Vex's sulking red pod toward the red slot on her cyan tow line; Pepper winks at Kai. Kai in front, half-turned to Vex, holding out one hand to him, a small brave smile (it costs her). Vex in his pod, popped back into shape, hat pushed back, surprised. Bottom: plain floor.
- **a5_3 (the answer, joke):** Vex slapping Kai's hand in a high five, big grin, hat back on at a proud angle, his other hand already sticking a fresh red badge on the red slot; his red pod edging a little ahead of her blue ship. Kai with a dry one-sided smirk, eyes rolled up. Pepper behind, laughing. Bottom: plain floor.
- **a5_4 (whoa, cliffhanger, the threat):** the red slot lights up and the giant wakes: its visor lights open warm and hopeful, but its huge arms are pinned by its own gold lock cores, glowing and bolted to its arms and chest, joined by thick gold bars to the cracked sky shell above. The locks sprout small gun turrets and flash. The Herald, a long horn-shaped ship with puffed-out cheeks, perches on the biggest lock, honking. The giant strains against the bars, one hand reaching toward the pilots. In front: Kai's blue ship nose-up, Vex's red pod tucked in her engine trail, Pepper's orange ship just behind. Bottom: soft pale-lilac clouds (bright, not gloomy).
- **a5_4 clip (6 s):** the red slot glows; the giant's visor lights blink open; it pulls at the gold bars and they hold; the lock turrets turn toward the ships; the blue ship with the red pod in its trail tilts and dives toward the first lock.

### ENDING (after sector 24) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| e1 | `cutscene_06_ending_01_locks_open` | SKYBREAKER | Every lock is open, thanks to you two. Now, break the sky! | 7.5 |
| e2 | `cutscene_06_ending_02_sky_opens` | ZIBBO | Friend, a whole new sky! And still nobody fixed my window. | 7.0 |
| e3 (clip) | `cutscene_06_ending_03_next_race` | VEX | Fine, we won together. But next race, I am FIRST! | 10.0 |

- **e1:** the giant free: the gold lock cores burst into gold confetti, the gold bars fall away, its visor lights curved like a smile. It holds one huge hand out palm up; on its palm the blue ship and the red pod side by side, the orange ship hovering just above. With the other hand it reaches up to the sky shell, where one long bright crack is opening. Middle: Kai and Vex bust-size in front of their ships, both looking up, matching grins. *Uses the Skybreaker sheet's "heart back" open-hand pose, plus the broken locks.*
- **e2 (whoa + deadpan):** the sky breaks open like an eggshell: big curved pieces float away as sparkles, and behind it a bigger, brighter sky of pink and teal planets and gold stars. Two new star pictures shine there: a pair of round goggles and a big feathered hat (their pictures made of stars). Middle: Zibbo at his starbase window, calm and polite, holding his toaster, while the round window behind him still has Vex's pod-shaped hole taped over; Pepper and Kai cheering in the background. Bottom: soft starry navy.
- **e3 (hook, last line):** Vex's red pod already zooming toward a far new planet, Vex leaning back, waving and pointing at himself, a red badge flying from his hand toward the planet. Kai bust in front, goggles down, dry smirk, leaning forward to chase; Orbi spinning, Pepper revving; small in a corner, Zibbo waving the toaster. Bottom: soft stars.
- **e3 clip (10 s):** the pod zips off first; the badge sticks to the planet; Kai pulls her goggles down; the blue and orange ships rise after it toward the new planets; camera pushes into the new sky.

---

## 5. All 23 lines (captions, translation, TTS)

| # | image_file | Speaker | English | Words | Dur. |
|---|---|---|---|---|---|
| i1 | cutscene_00_intro_01_sky_cracks | KAI | Orbi, a piece of the sky just fell on you. | 10 | 6.5 |
| i2 | cutscene_00_intro_02_orbi_legend | ORBI | The Skybreaker wakes! The winner gets a star picture. | 9 | 6.0 |
| i3 | cutscene_00_intro_03_vex_on_screen | VEX | Captain Vex here! My ships will block you all, and I will be FIRST! | 14 | 8.5 |
| i4 | cutscene_00_intro_04_kai_launch | KAI | Not tonight, Vex. Orbi, let's go, I will get there first! | 11 | 10.0 |
| a1_1 | cutscene_01_act1_01_vex_practice_ship | VEX | My Hornet Queen! Fine, that was only my practice ship. | 10 | 6.5 |
| a1_2 | cutscene_01_act1_02_pepper_offer | PEPPER | Kai, wait for me! Two ships can do more than one! | 11 | 7.0 |
| a1_3 | cutscene_01_act1_03_pepper_follows | KAI | Thanks, Pepper, but I fly alone. I am faster that way. | 11 | 7.0 |
| a2_1 | cutscene_02_act2_01_vex_in_window | ZIBBO | Friend, Vex came through the wormhole first. Right into my window! | 11 | 7.0 |
| a2_2 | cutscene_02_act2_02_zibbo_toaster | ZIBBO | This toaster shows the last sky race. One blue ship, one red ship. | 13 | 8.0 |
| a2_3 | cutscene_02_act2_03_blue_wins | KAI | Blue and red, like me and Vex? Then blue won, and I will too! | 14 | 8.5 |
| a3_1 | cutscene_03_act3_01_vex_honey | VEX | First into the bug hive! I got stuck in the honey on purpose. | 13 | 8.0 |
| a3_2 | cutscene_03_act3_02_pepper_tow | PEPPER | Hold still, Kai, I will pull you free! Two ships can do more than one. | 15 | 9.0 |
| a3_3 | cutscene_03_act3_03_crystal_sky | KAI | Okay, okay, you can stay. Now, past the crystal guards! | 10 | 6.5 |
| a4_1 | cutscene_04_act4_01_giant_found | ORBI | Kai, that is not a moon. That is the Skybreaker, and it is still asleep! | 15 | 9.0 |
| a4_2 | cutscene_04_act4_02_vex_snore | VEX | First! Wake up, big one, the winner is here! | 9 | 6.0 |
| a4_3 | cutscene_04_act4_03_guards_wake | KAI | Its guards are waking up, and they want a game! Pepper, Orbi, stay close. | 14 | 8.5 |
| a5_1 | cutscene_05_act5_01_vex_waiting | VEX | I have been first for three hours, and it still will not open! | 13 | 8.0 |
| a5_2 | cutscene_05_act5_02_two_slots | KAI | Blue and red, just like Zibbo's toaster! Vex, will you fly in with me? | 14 | 8.5 |
| a5_3 | cutscene_05_act5_03_vex_answers | VEX | Fly with you? Fine, but I go through the door FIRST! | 11 | 7.0 |
| a5_4 | cutscene_05_act5_04_giant_wakes | SKYBREAKER | Blue and red, at last! Shoot my gold locks, and set the sky free! | 14 | 8.5 |
| e1 | cutscene_06_ending_01_locks_open | SKYBREAKER | Every lock is open, thanks to you two. Now, break the sky! | 12 | 7.5 |
| e2 | cutscene_06_ending_02_sky_opens | ZIBBO | Friend, a whole new sky! And still nobody fixed my window. | 11 | 7.0 |
| e3 | cutscene_06_ending_03_next_race | VEX | Fine, we won together. But next race, I am FIRST! | 10 | 10.0 |

Duration = about 0.5 s per word plus 1.5 s; clip beats at least the clip length (intro and ending 10 s, acts 6 s). All sentences are 14 words or fewer (longest: 13), at most 2 per beat. Speakers: Kai 7, Vex 7, Zibbo 3, Pepper 2, Orbi 2, Skybreaker 2 (23).

Translator brief: Kai and Pepper are girls (feminine forms in Hebrew and Arabic), Orbi is neutral, Vex is a boy; the Skybreaker never uses a gendered verb about itself. "FIRST" is the same single word every time (Hebrew ראשון, Arabic الأول, Japanese 一番, Chinese 第一), stressed, not shouted; languages without capitals show it in caption colour. "Two ships can do more than one" is translated identically both times. "A star picture" means a picture made of stars, a constellation, never a photo (not תמונה or 写真 alone). "Gold locks" are lock cores, the same word in a5_4 and e1. The toaster is an ordinary kitchen toaster. Translate "Skybreaker" by meaning where the language allows (he שובר השמיים, zh 破天者, ar كاسر السماء, es Rompecielos, pt Quebra-Céu) so "break the sky" echoes the name; it must match the boss name and the start screen in each language. Pepper is transliterated (zh 佩珀), never translated.

---

## 6. Setups and payoffs, running gags

| Setup | Where | Payoff | Where |
|---|---|---|---|
| "The winner gets a star picture" (the rule as told) | i2 | One winner is not enough: the door will not open for one | a5_1 |
| A piece of sky falls on Orbi (the cracks look bad) | i1 | The sky breaks open like an egg (it was good) | e1, e2 |
| Vex: "I will be FIRST!" | i3 | First for three hours at a locked door; "I go through the door FIRST!"; last line "next race, I am FIRST!" | a5_1, a5_3, e3 |
| Vex's red feather badge on things he "won" | i3, a1_1, a2_1, a3_1, a4_1, a4_2 | The heart door already covered in his old faded badges; a fresh one on the red slot; one thrown at the new planet | a5_1, a5_3, e3 |
| Kai: "I will get there first!" / "I am faster that way" | i4, a1_3 | "Vex, will you fly in with me?" | a5_2 |
| Pepper follows in secret | a1_3 still | Pepper pulls Kai out of the honey; Pepper tows Vex to the red slot | a3_2, a5_2 still |
| Pepper: "Two ships can do more than one" | a1_2 | Proved: "I will pull you free! Two ships can do more than one." | a3_2 |
| Zibbo's toaster shows one blue ship and one red ship | a2_2 | "Blue and red, just like Zibbo's toaster!" | a5_2 |
| Kai misreads it: "Then blue won" | a2_3 | Blue and red win together | a5_2, e1 |
| Vex lands in Zibbo's window | a2_1 | "And still nobody fixed my window." (the hole still taped over) | e2 |
| The giant asleep, dark gold lock cores on its arms | a4_1 | The locks hold the sky shut and fight back; shooting them frees the giant | a5_4, e1 |
| Vex honks a horn at the giant | a4_2 | The Herald, a horn ship, honks back as the locks' alarm | a5_4 |
| The round empty ring of stars | i2 | Goggles and hat pictures made of stars in the new sky | e2 |
| "ONE SHIP" on the start screen | start | One ship is never enough | e1 |

**Running gag 1, "FIRST!" (Vex), six times, each with a new layer:** a boast (i3) → first through the wormhole, into a window (a2_1) → first into the hive, sat on by the Hive Mother "on purpose" (a3_1) → first to wake the giant, blown away by a snore (a4_2) → first for three hours, flattened at a locked door (a5_1) → his price for teaming up: "I go through the door FIRST!" (a5_3) → reversal: he shares the win, then claims the next race (e3).

**Running gag 2, the red feather badge (Vex), wordless:** on the screen (i3), the Hornet Queen piece (a1_1), Zibbo's window (a2_1), the honey (a3_1), the Void Reaper (a4_1), the giant's nose (a4_2) → payoff: the heart door already buried in his old faded badges (a5_1) → a fresh one on the red slot (a5_3) → one thrown at the new planet (e3).

**Running gag 3, Zibbo's calm about his shop:** the window (a2_1) → the toaster that also shows old pictures (a2_2) → payoff: "And still nobody fixed my window." (e2).

**Pepper's rule, twice:** an offer Kai refuses (a1_2) → proof (a3_2). Never a third time.

**Squash gags (rubbery, nobody hurt):** the Hive Mother sitting on Vex's pod like an egg (a3_1); the Null Archon pressing Vex flat at the door (a5_1).

**Concrete reason to play again:** "next race" = a new run; the victory card shows TIME, and Vex's rematch line sends the player at it (section 7).

---

## 7. In-game texts outside the cutscenes that must change

| Where | Old | New |
|---|---|---|
| `Main.gd` victory card | HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT. | VEX WANTS A REMATCH. BEAT YOUR TIME! |
| `StarbaseShop.gd` sidekick card | A helper ship flies with you. | Pepper flies with you, even if you say no. |
| `Juice.gd` sidekick pickup popup | WINGMAN! | PEPPER IS HERE! |
| `StarbaseShop.gd` giddy buy line | Forget the war, you and I should open a chain! | With this, Vex will never be first! |
| `Boss.gd` phase banner, THE SKYBREAKER only (needs a type check) | ENRAGED! | THE LOCKS FIGHT BACK! |

Kept: the English tagline "%d SECTORS · ONE SHIP · BREAK THE SKY", every boss and sector name. Translators: render "BREAK THE SKY" with the plain verb that also fits an egg breaking open when something hatches (Hebrew לבקוע, Chinese 破开, Japanese 破る, Arabic شقّ; check with a native speaker), and use the same verb in e1. Build notes (not text): 23 caption keys replace the old ones; the TTS tool needs a speaker per line (6 voices, no narrator); the final boss art should show the gold lock cores as its weak points so the story matches the fight; `FinaleTest.gd` and `StoreScreenshotsGen.gd` point at old image names.

---

*Sections 8 to 10 are the history of V3, kept as written; section 11 lists what changed for this final version.*

## 8. Panel results

All panelists are simulated; this is structured critique, not user research.

### 8.1 Pitch test (one fresh agent; read only the three pitches)
Points (3/2/1): **A "The Sky Race" 22**, B "Who Broke the Sky?" 14, C "The Big Baby" 12. A was first for 5 of 8 (Itai 8, Ruby 10, Leo 11, Maya 12, Wei 13, plus the parent); B won Sam 9; C won Noa 7. Full table in `V3_PITCHES.md` section 3.

Fixes taken into the script:
- No reason to fight the giant at sector 24 → it plays a game: catch it and shoot its gold lights; its guards and The Herald are part of the test (a5_3).
- Pepper and Vex both set up for the same slot → the door wants a blue ship and a red ship (Zibbo's picture), so only Vex fits; Pepper gets her own payoff, "Told you" (e2).
- Thin middle, no Vex in cutscene 3, spoken moral → Vex is in every cutscene; each "FIRST!" disaster is visual; nobody says the moral.
- Stolen from B: "on purpose" (a3_1); the clue is visible without reading (the blue and red ships, then the slots).
- Stolen from C: the giant asleep then waking with a huge light (a4_1, a5_3); Zibbo's calm "Friend," joke (a2_1).
- Parent: cheating never pays on screen; nobody is lost; the giant enjoys the game.

### 8.2 Final test (one fresh agent; read only sections 1 to 7 of this script, no V2 and no scores)
Nine kids 7 to 13 (USA, UK, Brazil, Israel, China) and two parents. Scores out of 10, on the script BEFORE the revision below (the revision was not re-scored):

| Kid | Understand | Exciting/funny | Like cast | Ending/replay | Skips at | Would repeat |
|---|---|---|---|---|---|---|
| Lily 7 USA | 5 | 7 | 7 | 6 | watches all | "Right into my window!" |
| Gabriel 8 Brazil | 6 | 7 | 7 | 7 | watches all | "I got stuck in the honey on purpose." |
| Tom 9 UK | 7 | 7 | 7 | 7 | a2_2 | "I have been first for three hours..." |
| Noam 10 Israel | 7 | 6 | 7 | 6 | a4_3 | "I will be FIRST!" |
| Xiao 10 China, dyslexic | 5 | 6 | 6 | 6 | a2_2 (too long) | "First! Wake up, big one..." |
| Ava 11 USA | 7 | 6 | 8 | 6 | watches all | "Okay, okay, you can stay." |
| Ella 12 UK | 7 | 5 | 6 | 5 | a3_2 | "Fine, that was only my practice ship." |
| Rafael 13 Brazil | 7 | 5 | 5 | 7 | a1_2 (watches Vex beats after) | "But next race, I am FIRST!" |
| Chen 13 China | 4 | 4 | 4 | 5 | i1 | none |
| **Average** | **6.1** | **5.9** | **6.3** | **6.1** | | |

Overall 6.1. Kids 12 to 13: 5.3. Parents: strict 8/10 (worried the night cracks look bad until the end, about shooting a friendly giant, and that Pepper's line repeats like a moral); reads-aloud 7/10 (i2 too long, "name in the stars", "I've got you", "on purpose", "let's fly first" read strangely; her 6 year old did not link a5_2 back to a2_2).

Revision made once, from the ranked problems:
| Beat | Before | After | Why |
|---|---|---|---|
| a5_2 | Blue and red, like Zibbo's picture. Vex, you and I go in together. | This door needs a blue ship and a red ship. Vex, will you fly in with me? | The big turn now says the rule out loud and does not need memory of a2_2; Kai asks (the cost) instead of ordering. Pepper is in the still pointing at the slots. |
| a5_3 | Two pilots, at last! Now catch me at the edge of the sky. | Two pilots, at last! Catch me at the edge of the sky, and shoot my gold lights! | Gives the reason to shoot the giant: it is its game. |
| i1 | ...cracks. Tonight is that night. | ...cracks open. Tonight is the night! | Sounds exciting, not scary. |
| i2 | Kai, the Skybreaker is waking up! The first pilot to reach it gets their name in the stars. | Good news, Kai, the Skybreaker is waking up! First one there wins a picture in the stars. | Says the cracks are good; prize matches the e2 picture. |
| i4 | Not tonight, Vex. Orbi, let's fly, and let's fly first! | Not tonight, Vex. Orbi, let's go, I will get there first! | Reads aloud and translates cleanly; still mirrors Vex. |
| a2_2 | ...Look, one blue ship and one red ship. | ...One blue ship, one red ship. | Shorter for slow readers. |
| a2_3 | ...Then blue wins, and I am going now! | ...Then blue won, and I will too! | Flat ending fixed; the misreading is clearer. |
| a3_2 | Hold still, Kai, I've got you! Two ships are faster than one, see? | Hold still, Kai, I will pull you free! Two ships are faster than one. | Idiom and the "see?" skip point removed. |
| a4_3 | Its guards are waking up instead. ... stay close to me! | Uh oh, its guards are waking up! ... stay close to me. | "Instead" was unclear. |
| e1 | You fly as one. Now, break the sky! | You two flew together. Now, break the sky! | Concrete for ages 7 to 9. |

Kept exactly (panel list): i3, a1_1, a1_2, a2_1, a3_1, a3_3, a4_1, a4_2, a5_1, e3.

---

## 9. How it beats V2, honestly

| Column | V2 panel | V3 final panel (before revision) | |
|---|---|---|---|
| I understand what is happening and why I fight | 6.8 | 6.1 | worse |
| Exciting or funny | 5.1 | 5.9 | better |
| I like the characters | 6.7 | 6.3 | slightly worse |
| Ending makes me want to play again | 4.9 | 6.1 | better |
| Kids 12 to 13 | 4.8 | 5.3 | slightly better |
| Kids who skip before the end of act 2 | 7 of 9 | 4 of 9 (Chen at i1, Rafael at a1_2, Tom and Xiao at a2_2) | better |

Different panels of simulated kids, so treat the deltas as direction, not measurement.

What is really better: a race with a prize and a rival who is actually fast; a twist (the winner cannot finish alone) set up by a picture and paid off by a door; Kai has a flaw and a four-step change; "break the sky" now means the good thing, said by the giant itself; a running gag with five escalating visual payoffs; an ending that hands the player a rematch and a time to beat.

What is not better, honestly: "understand why I fight" dropped, because the reason to shoot the friendly giant was missing (fixed in a5_3, not re-scored); the 12 and 13 year olds still rate it only 5.3, and the cutscene-skipper (Chen) skips at i1 whatever the story; Pepper's catchphrase risks sounding like a moral. Vex carries the script, exactly as in V2. Recommended next step: re-score the revised lines with a fresh panel, then a real playtest with two or three kids watching the stills with voice.

---

## 10. Final pass (from `PANEL_STORY_V3.md`, 27/11/2026)

Fresh simulated panel on sections 1 to 6: all kids 6.0, ages 7 to 11 6.6, ages 12 to 13 5.0, parents 8 and 8; verdict "go with these line fixes". Applied in place in sections 1 to 7 (sections 8 and 9 keep the earlier history). Act 5 now has 4 beats, 23 in total.

| Beat | Old | New | Why |
|---|---|---|---|
| i1 NARRATOR | ...cracks open. Tonight is the night! | ...cracks open. And it is tonight! | Idiom removed. |
| i2 ORBI | ...First one there wins a picture in the stars. | ...First one there becomes a picture made of stars. | Prize read as a photo; now a constellation, matching e2. |
| a1_2 PEPPER | Kai, wait for me! Two ships are faster than one! | Kai, wait for me! Two ships can do more than one! | Speed was the wrong rule (Vex was faster alone); this one is true at the end. |
| a1_3 KAI | Thanks, Pepper, but I fly alone. Alone is how I win! | Thanks, Pepper, but I fly alone. I am faster that way. | Slogan replaced by a dry, cool line; same word count. |
| a3_2 PEPPER | ...Two ships are faster than one. | ...Two ships can do more than one. | Same rule change. |
| a3_3 KAI | Okay, okay, you can stay. Now, on to the crystal sky! | Okay, okay, you can stay. Now, past the crystal guards! | Gives the reason to fight in act 4; one word shorter. |
| a4_3 KAI | Uh oh, its guards are waking up! Pepper, Orbi, stay close to me. | Its guards are waking up, and they want a game! Pepper, Orbi, stay close. | "Uh oh" babyish for 12 to 13; tells 7 year olds the guards are a game. Still: guards light up gold and cyan, not red. |
| a5_2 KAI | This door needs a blue ship and a red ship. Vex, will you fly in with me? | Blue and red, just like Zibbo's picture! Vex, will you fly in with me? | Ties the twist to the act 2 clue. Still: Pepper's orange ship fails to light the red slot. |
| a5_3 VEX (new beat) | (none) | Fly with you? Fine, but I go through the door FIRST! | Vex answers Kai on screen and keeps the FIRST gag. |
| a5_4 SKYBREAKER (was a5_3) | Two pilots, at last! Catch me at the edge of the sky, and shoot my gold lights! | Blue and red, together at last! Now catch me, and shoot my gold lights! | Confirms Vex came, gives the reason to chase and shoot; act 5 clip moves to this beat. |
| e2 PEPPER | ...Told you, two ships are faster than one. | ...Told you, two ships can do more than one. | "Told you" is now true. |
| e1 SKYBREAKER | (line kept) 5.5 s | 7.0 s | Too short to read. |

Kai check for the 12 and 13 year olds: her six lines are now i4 "Not tonight, Vex...", a1_3 "I am faster that way." (dry), a2_3 the cocky misread, a3_3 "Okay, okay, you can stay." (dry), a4_3, a5_2; no "Uh oh", no slogan. Kept exactly as the panel asked: i3, i4, a1_1, a2_1, a2_2, a2_3, a3_1, a4_1, a4_2, a5_1, e1, e3.

Not done, left for the build: the panel's fix 10 (Vex visible beside Kai in sectors 22 to 24) is only in the a5_4 still and clip; showing his pod in play is a code or art task. Not re-scored after this pass.


---

## 11. Final merge (from `PANEL_THREE_STORIES.md`, 27/11/2026)

The Sky Race won the blind three-story panel (understand 7.7, exciting or funny 6.6, characters 7.0, play again 6.8; 2 of 9 skip by cutscene 2). Steals applied: X's lock-core boss logic and the sticker stack (made wordless as the red feather badge), Z's opening picture gag and squash gags, Z's deadpan last word for Zibbo, a gadget gag for Zibbo in the spirit of X's jar. Kept: the twist, Vex's last line, Kai's dry line, all format rules, 23 beats. Not re-scored after this merge.

| Beat | Old | New | Why |
|---|---|---|---|
| i1 | NARRATOR: Once in a thousand years, the sky over Kai's home cracks open. And it is tonight! | KAI: Orbi, a piece of the sky just fell on you. | Opens on a picture gag (sky piece on Orbi's head), 10 words, no narration; narrator voice dropped. |
| i2 ORBI | Good news, Kai, the Skybreaker is waking up! First one there becomes a picture made of stars. | The Skybreaker wakes! The winner gets a star picture. | 9 words; the prize stays a constellation (translator brief). |
| a2_2 ZIBBO | This is the last sky race, long ago. One blue ship, one red ship. | This toaster shows the last sky race. One blue ship, one red ship. | Zibbo's gadget gag (an ordinary toaster that also shows old pictures), no wordplay; carries the clue. |
| a5_2 KAI | Blue and red, just like Zibbo's picture! Vex, will you fly in with me? | Blue and red, just like Zibbo's toaster! Vex, will you fly in with me? | Callback to the toaster is easier to remember than "the picture". Still: Pepper now tows Vex's pod to the red slot (she matters at the climax). |
| a5_4 SKYBREAKER | Blue and red, together at last! Now catch me, and shoot my gold lights! | Blue and red, at last! Shoot my gold locks, and set the sky free! | The gold lights are lock cores holding the sky shut; the giant cannot open them; shooting them is the rescue, not a game of tag. Still: locks with turrets, the Herald honking on one, Vex's pod in Kai's trail. |
| e1 SKYBREAKER | You two flew together. Now, break the sky! | Every lock is open, thanks to you two. Now, break the sky! | "Break the sky" is earned by the fight. |
| e2 | PEPPER: Whoa, a whole new sky! Told you, two ships can do more than one. | ZIBBO: Friend, a whole new sky! And still nobody fixed my window. | Pepper's rule now said only twice (a1_2 setup, a3_2 payoff); Zibbo's deadpan pays off the window gag. |

Picture-only changes (no line change): Vex's red feather badge in i3, a1_1, a2_1, a3_1, a4_1, a4_2, a5_3, e3, and the heart door buried in old faded badges in a5_1; the Hive Mother sitting on Vex's pod like an egg (a3_1, squash gag); the Crystal Prism admiring itself with mirror copies of Kai's ship (a3_3); the Void Reaper as a grumpy broom ship sweeping the doorstep (a4_1); the Null Archon as a door press flattening Vex (a5_1, squash gag); the Herald as a horn ship on the locks (a5_4); dark gold lock cores already on the sleeping giant (a4_1); act 5 clip now shows the locks holding and the ships diving at them; e1 shows the locks bursting into confetti; e2 shows Zibbo with his taped-up window.

In-game text added: `Boss.gd` phase banner for THE SKYBREAKER only, "ENRAGED!" becomes "THE LOCKS FIGHT BACK!".
