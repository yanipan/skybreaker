# Skybreaker story v3: "The Sky Race"

Status: writing only, 27/11/2026. Nothing in the game reads this file yet. It replaces V2 ("Give It Back Its Heart") and the old story in `scripts/CutsceneData.gd`. Working file (premise, three pitches, both panels): `V3_PITCHES.md`.

Structure kept exactly as the code has it: 7 cutscenes, same triggers (intro once before sector 1; after sectors 5, 10, 15, 19, 21; ending after 24), beats 4, 3, 3, 3, 3, 4, 3 (23: act 5 has one extra beat, so Vex can answer Kai), one clip per cutscene, tap to skip. CutsceneData reads plain arrays, so the extra beat needs no structural code change.

---

## 1. Logline, controlling idea, the story in 10 lines

**Logline:** Once every thousand years a moon-sized machine breaks the sky open, and the first pilot to reach it becomes a picture made of stars. Kai, who has never needed help, races the loudest cheater in the sky to get there first.

**Controlling idea:** You break the sky when you stop flying alone. (Never said in a line. The door says it by not opening.)

**The twist:** Vex wins the race. He gets there first and the giant's door will not open for him. It only opens for two ships, a blue one and a red one, flying in together. To finish, Kai has to ask her rival to fly with her.

1. Tonight, for the first time in a thousand years, the sky over Kai's home cracks.
2. Orbi says it is good news: the Skybreaker is waking up, and the first pilot to reach it becomes a picture made of stars.
3. Captain Vex shouts from every screen that his robot ships will block everyone, because he will be FIRST. Kai launches.
4. Kai pops Vex's Hornet Queen. Her best friend Pepper offers to fly with her. Kai says no: "I am faster that way." Pepper follows anyway.
5. At Zibbo's starbase, Vex has come out of the wormhole first, right into Zibbo's window. Zibbo shows an old picture of the last race: one blue ship and one red ship. Kai thinks it means blue won.
6. Vex takes a shortcut through a bug hive and gets stuck in honey ("on purpose"). Kai gets a wing stuck too, and Pepper pulls her out. Kai lets Pepper stay.
7. Past the crystal sky, what looks like a moon is the Skybreaker, asleep. Vex honks at its nose and gets blown away by a snore. Its guards wake up instead.
8. At the giant's heart door, Vex has been first for three hours. The door has a blue slot and a red slot, just like Zibbo's picture; Pepper's orange ship cannot light the red one. Kai asks her rival to fly in with her. Vex: "Fine, but I go through the door FIRST!"
9. The giant wakes and starts a game: "Blue and red, together at last! Now catch me, and shoot my gold lights!" Kai and Vex chase it past its last guards and win.
10. The giant gives them the words on the start screen: "Now, break the sky!" The sky opens like an egg onto a bigger sky. Vex: "Fine, we won together. But next race, I am FIRST!" (Play again: beat your time.)

**What "Skybreaker" and "break the sky" mean:** the sky is a shell. Behind it is a bigger sky nobody has seen. The Skybreaker is a friendly old machine that breaks the shell open once in a thousand years, the way a chick breaks its egg. Breaking the sky is the best thing that can happen, so the start-screen line "24 SECTORS · ONE SHIP · BREAK THE SKY" is the race's goal. "ONE SHIP" is Kai's belief at the start, and the story's joke is that one ship is never enough.

---

## 2. Cast

All lines follow the character bible rules (no idioms, no puns, no teasing the player's skill, no money talk). Every character has one fixed comic manner and nobody borrows another's.

### Kai (hero, the player)
- **Role:** the best young pilot of her home sky, 12 to 14. The race is her chance to prove it.
- **Want:** be first to the Skybreaker, alone.
- **Flaw (misbelief):** "If I need help, I am not really the best." She is a little like Vex ("I will get there first!"), and she does not see it.
- **Arc in four steps:** refuses Pepper (a1_3) → is pulled out of the honey by Pepper (a3_2) → lets her stay (a3_3) → asks "stay close" (a4_3) → asks her rival to fly with her (a5_2).
- **Comic manner:** dry, confident, understated; the one-sided smirk.
- **How she talks:** short, sure, a little cocky; never mean.
  - "Not tonight, Vex. Orbi, let's go, I will get there first!"
  - "Thanks, Pepper, but I fly alone. I am faster that way."
- **Voice casting:** girl, sounds 12 to 13, warm, quick, a grin in the voice; dry rather than loud.

### Captain Vex (rival, leader of the red robot raiders)
- **Role:** the cheater who really is fast. He sends his "best ships" to block every racer and takes every shortcut. Every shortcut punishes him on screen (window, honey, snore, a locked door), so cheating never looks like it works.
- **Want:** his name in the stars, first and alone. Underneath: to be Kai's equal.
- **Flaw:** he has to be first at everything, even being stuck.
- **Comic manner:** exaggerated boasting, then claims the disaster was on purpose.
- **How he talks:** big, theatrical, about himself; always admits a good fight.
  - "Captain Vex here! My ships will block you all, and I will be FIRST!"
  - "First into the bug hive! I got stuck in the honey on purpose."
- **Voice casting:** boy, sounds 15 to 16 trying to sound grown up; booming, then squeaky when things go wrong; leans on the word "FIRST".

### Pepper (best friend, the orange sidekick ship)
- **Role:** Kai's best friend, 11. Kai says no to her, and she follows anyway: that is why the orange sidekick ship can join you from the shop and the pickup.
- **Want:** fly next to Kai. Be right about it.
- **Flaw:** says "told you" a little too happily.
- **Comic manner:** cheerful stubbornness; repeats her one rule until the world proves it.
- **How she talks:** fast, bright, starts with "Kai" or "Whoa".
  - "Kai, wait for me! Two ships can do more than one!"
  - "Whoa, a whole new sky! Told you, two ships can do more than one."
- **Voice casting:** girl, sounds 10 to 11, bright and fast, a laugh close to the surface.

### Orbi (robot helper, mission control)
- **Role:** the ball-shaped robot who flies with Kai. Knows the old stories; says the big reveals. Never recaps what the player just did.
- **Want:** Kai safe, and the race done properly.
- **Flaw:** believes the legend exactly as told ("the first pilot"), so Orbi is wrong about the rule too.
- **Comic manner:** calm understatement in front of huge things.
  - "Good news, Kai, the Skybreaker is waking up! First one there becomes a picture made of stars."
  - "Kai, that is not a moon. That is the Skybreaker, and it is still asleep!"
- **Voice casting:** gender-neutral, light, kind and precise; a soft shimmer in post; a short beep before each line (sound only).

### Zibbo (frog trader at the starbase)
- **Role:** keeps the pit stop on the race road (the shop). Has seen races before and owns the only picture of the last one.
- **Want:** happy pilots and an unbroken window.
- **Flaw:** too calm; tells the most important clue like a little story.
- **Comic manner:** calm, polite understatement while things crash into his shop.
  - "Friend, Vex came through the wormhole first. Right into my window!"
  - "This is the last sky race, long ago. One blue ship, one red ship."
- **Voice casting:** male, jolly uncle about 50, round warm vowels, slow, a chuckle.

### The Skybreaker (the giant, final boss)
- **Role:** a moon-sized, friendly old machine that breaks the sky open once in a thousand years. It wants two pilots who fly together, and it tests them with a game: catch it and shoot its gold lights. Its guards (and The Herald) are part of the game. It speaks twice.
- **Want:** to open the sky for the right pair.
- **How it talks:** slow, deep, very few words, playful.
  - "Two pilots, at last! Catch me at the edge of the sky, and shoot my gold lights!"
  - "You two flew together. Now, break the sky!"
- **Voice casting:** very deep and slow, warm, a sleepy grandparent who loves games; a little echo. Never growly.

### Narrator
- One line only (i1), to open the story. Warm storyteller voice; the existing Eldrin TTS voice fits.

No new character added. Names are 1 to 2 syllables and easy in every script listed in V2's check (Kai, Orbi, Pepper, Zibbo, Vex).

---

## 3. Acts, sector groups and bosses

| Cutscene before it | Act | Sectors | In the story | Boss | Why you fight |
|---|---|---|---|---|---|
| Intro | 1 Earth Defense | 1-5 | The race starts over Kai's home | Hornet Queen (4) | Vex's first blocker ship |
| Act 1 (after 5) | 2 Outer Colonies | 6-10 | Pirate Skies: chasing Vex's fleet over the moon towns; Colony Fall = sky pieces falling from the cracks | Iron Tortoise (8); Hornet mini-boss (6) | Vex's toughest blocker |
| Act 2 (after 10) | 3 Insectoid Swarm | 11-15 | Vex's shortcut through the bug hive | Hive Mother (12) | The race's first guard: the hive guards the shortcut |
| Act 3 (after 15) | 4 Crystal Dominion | 16-19 | The crystal sky; Heart of Glass = the giant's crystal doorstep | Crystal Prism (16), Void Reaper (19) | The Skybreaker's guards test every racer |
| Act 4 (after 19) | 5 The Heart | 20-22 | Flying across the sleeping giant's body to its heart door; Pulse Conduit = its heartbeat shakes the sky | Null Archon (22) | Its guards wake up |
| Act 5 (after 21) | 6 Null Reach | 23-24 | The giant runs to the edge of the sky; catch me | The Herald, then The Skybreaker (24) | The giant's game: the Herald tries to split the pair, then the giant plays itself |
| Ending (after 24) | | | The sky breaks open | | |

Glue for things the player meets every run:
- **Red raiders** are Vex's robot blocker ships. Ships pop; robots float off in bubbles.
- **Wormholes** between sectors are the race's doors (Vex goes through first and lands in Zibbo's window).
- **The starbase shop** is Zibbo's pit stop on the race road.
- **The sidekick** is Pepper, following Kai although Kai said no. Hiring her in the shop is the player making Kai's better choice early.
- **Co-op** is the story's point: the door opens for two.
- **Mini-bosses** are Vex's spare blockers and the guards trying again.
- **Leaderboard and the victory card's time** are "the next race".

---

## 4. Shooting script

### Rules for every still (style A, Arcade Cel; read once)
- Portrait 2:3 (1024 x 1536). One closed navy outline `#0E1030`; base + one hard shade + one white highlight; key light top-left; bright saturated colours; space navy `#1B1F4B`, cracks cyan `#35E0FF`. Faces fully lit. No text, letters, numbers or symbols in any image. Nothing dark, grim or hurt; no weapon pointed at anyone.
- Top third = sky and the big thing; middle third = faces and action; **bottom third calm and low in detail** (floor, clouds, soft stars) for the caption. No face, hand or key object in the bottom third.
- The one thing that tells the beat must read at 360 px wide.
- Real sprites are composited, never redrawn: `playership.png` (Kai, blue), `sidekickship.png` (Pepper, orange). **Vex's ship is his small round red pod with a clear bubble top** (one design, drawn once from his sheet, reused in every still).
- Check Kai on every image: skin `#A86B45`, three cheek strokes, goggles, headset on her left ear, star patch.
- Clips: image-to-video from the still; no text, no lip sync, no new characters; ship sprites must stay on model.

### INTRO (before sector 1, once) 4 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| i1 | `cutscene_00_intro_01_sky_cracks` | NARRATOR | Once in a thousand years, the sky over Kai's home cracks open. And it is tonight! | 9.5 |
| i2 | `cutscene_00_intro_02_orbi_legend` | ORBI | Good news, Kai, the Skybreaker is waking up! First one there becomes a picture made of stars. | 10.0 |
| i3 | `cutscene_00_intro_03_vex_on_screen` | VEX | Captain Vex here! My ships will block you all, and I will be FIRST! | 8.5 |
| i4 (clip) | `cutscene_00_intro_04_kai_launch` | KAI | Not tonight, Vex. Orbi, let's go, I will get there first! | 10.0 |

- **i1 (whoa):** Kai on the round landing deck of her home starbase at night, pointing up, other hand on her headset, surprised brows, goggles up; Orbi at her shoulder. Top third: navy sky with three or four bright cyan cracks running from star to star, like the first cracks in an eggshell. Bottom: plain deck and railings. *Reuses the still already being drawn.*
- **i2:** Orbi big in the middle, happy-excited arc eyes, antenna blinking yellow, one fin pointing up. In the cracked sky above, a faint round empty ring of stars, as if waiting for a picture to be drawn inside it. Kai behind, one eyebrow up, starting to grin. Bottom: soft deck.
- **i3 (joke):** Vex on a big floating round screen in the sky (plain glowing frame), boasting, cape swirled, huge hat with cyan feather, one arm sweeping; tiny and far behind, the dark silhouette of the giant with cyan cracks at its fingertips. Kai from the front, arms folded, unimpressed smirk; Orbi peeking. Joke for sharp eyes: Vex's screen is a little crooked. *Reuses the "Vex waking the giant" drawing as is; rename the file.*
- **i4:** start-screen grammar: Kai bust pulling her goggles down, confident smirk; the blue ship sprite rises behind her toward the biggest crack; Orbi by her shoulder. Bottom: deck falling away, clouds. *Reuses the launch still.*
- **i4 clip (10 s):** slow push in as the goggles settle; the ship rises up the frame, engine glowing; the cracks shimmer.

### ACT 1 (after sector 5) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a1_1 | `cutscene_01_act1_01_vex_practice_ship` | VEX | My Hornet Queen! Fine, that was only my practice ship. | 6.5 |
| a1_2 | `cutscene_01_act1_02_pepper_offer` | PEPPER | Kai, wait for me! Two ships can do more than one! | 7.0 |
| a1_3 (clip) | `cutscene_01_act1_03_pepper_follows` | KAI | Thanks, Pepper, but I fly alone. I am faster that way. | 7.0 |

- **a1_1 (joke):** Vex in his red pod, hat slipped over his eyes, nose in the air, waving one hand as if he does not care; around him the yellow-and-orange Hornet Queen pops into puffs and sparkles. One small round raider robot floats off in a clear bubble, waving, safe. Top: the blue ship sprite flying past. Bottom: soft stars.
- **a1_2:** Pepper's bust, big round orange helmet, teal scarf flying, waving one arm high, big hopeful grin; the orange ship sprite behind her. Kai to one side, half-turned away, hand on her headset. Bottom: clouds.
- **a1_3 (visual joke):** Kai bust, front, chin up, smirk, a small "no thanks" wave. Behind and above: the blue ship flying up alone toward red raider sprites over a row of cosy domed moon towns. And right behind the blue ship, tucked into its engine trail, the orange ship sprite sneaking along; in a little round window, Pepper with a finger on her lips. Bottom: soft clouds.
- **a1_3 clip (6 s):** the blue ship climbs toward the moon towns; the orange ship slips in behind it and copies every wiggle; camera pushes up.

### ACT 2 (after sector 10) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a2_1 | `cutscene_02_act2_01_vex_in_window` | ZIBBO | Friend, Vex came through the wormhole first. Right into my window! | 7.0 |
| a2_2 | `cutscene_02_act2_02_zibbo_picture` | ZIBBO | This is the last sky race, long ago. One blue ship, one red ship. | 8.5 |
| a2_3 (clip) | `cutscene_02_act2_03_blue_wins` | KAI | Blue and red, like me and Vex? Then blue won, and I will too! | 8.5 |

- **a2_1 (joke):** inside Zibbo's cosy purple-and-green shop. Vex's red pod is stuck nose-first through the big round shop window, starry space and a swirling cyan wormhole outside; Vex's legs kick in the air, his hat on the floor. Zibbo stands calmly in front of it, holding a gadget, polite smile, pink tongue, no teeth. Kai at the door, trying not to laugh. Bottom: shop floor, plain.
- **a2_2 (setup):** Zibbo behind the counter holding up a small glowing cyan hologram of the giant machine opening a round door, and at the door two tiny ships side by side: one blue, one red. Kai leaning on the counter, chin on hand, curious smirk; Orbi on the counter. *Reuses the "Zibbo at the starbase with Kai" still; composite the two tiny ships (blue ship sprite and Vex's red pod) into the hologram.*
- **a2_3:** Kai bust, goggles down, cocky grin, one thumb pointing at herself. Behind: the blue ship diving into a round swirling cyan wormhole; deep inside it, a warm gold glow and tiny round bug shapes (the hive, next). The orange ship small, still following. Bottom: clouds rushing.
- **a2_3 clip (6 s):** the wormhole spins; the blue ship dives in; the orange ship hurries in after it; camera pushes through the ring into gold light.

### ACT 3 (after sector 15) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a3_1 | `cutscene_03_act3_01_vex_honey` | VEX | First into the bug hive! I got stuck in the honey on purpose. | 8.0 |
| a3_2 (clip) | `cutscene_03_act3_02_pepper_tow` | PEPPER | Hold still, Kai, I will pull you free! Two ships can do more than one. | 9.0 |
| a3_3 | `cutscene_03_act3_03_crystal_sky` | KAI | Okay, okay, you can stay. Now, past the crystal guards! | 6.5 |

- **a3_1 (joke):** a giant round golden hive wall. Vex's pod stuck to it in a huge shiny blob of honey; Vex leaning out, also sticky, grinning proudly, one finger up; his hat glued upside down on his head. Three cartoon bugs with big friendly eyes stare at him, one tilting its head. Bottom: soft golden haze.
- **a3_2 (turn):** the blue ship sprite with one wing stuck in a honey blob on the hive wall; the orange ship pulling it free on a glowing cyan tow line. Middle: Pepper's bust, both hands on a lever, big determined grin, scarf flying; Kai beside her, surprised and a little embarrassed. Bottom: calm golden haze.
- **a3_2 clip (6 s):** the tow line pulls, the honey stretches long and pops; both ships shoot upward together; Pepper's scarf whips.
- **a3_3 (whoa):** top two thirds: a crack in the sky opening onto a shining world of pink and pale-blue crystal spires; a big prism shape with a smug face on the tallest spire (Crystal Prism, teased). Middle: Kai and Pepper side by side; Kai rolling her eyes with a smile, one hand waving "fine"; Pepper punching the air. Bottom: soft clouds.

### ACT 4 (after sector 19) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a4_1 (clip) | `cutscene_04_act4_01_giant_found` | ORBI | Kai, that is not a moon. That is the Skybreaker, and it is still asleep! | 9.0 |
| a4_2 | `cutscene_04_act4_02_vex_snore` | VEX | First! Wake up, big one, the winner is here! | 6.0 |
| a4_3 | `cutscene_04_act4_03_guards_wake` | KAI | Its guards are waking up, and they want a game! Pepper, Orbi, stay close. | 8.5 |

- **a4_1 (whoa):** the giant fills the upper sky like a moon: round gunmetal body, red panels, gold trim, a visor of round lights flickering dimly like dreaming, long arms folded around itself, fingertips drawing cyan cracks in its sleep. On its chest a big round door, closed. Small blue and orange ships for scale. Middle-left: Kai, small, wide eyes, excited grin. Bottom: low crystal spires. *Reuses the "moon-sized Skybreaker found" still; the empty chest window reads as the closed door.*
- **a4_1 clip (6 s):** slow push toward the giant; it breathes slowly in its sleep; one fingertip twitches and draws a new crack.
- **a4_2 (joke):** close on the giant's huge rounded visor. Vex's tiny red pod hovers at it, Vex leaning out with a little horn. A huge soft puff of snore air (cyan swirl lines) blows the pod away spinning; his hat flies off in the other direction. Kai's blue ship and Pepper's orange ship hold steady, small. Bottom: gunmetal hull, plain.
- **a4_3 (hook):** Kai bust, goggles down, focused, one hand out to her side as if keeping friends close. Behind her, across the giant's gunmetal body, rows of small round guard robots light up gold and cyan one by one, bouncing like players warming up for a game. Pepper and Orbi close at her shoulders. Bottom: plain hull.

### ACT 5 (after sector 21) 4 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a5_1 | `cutscene_05_act5_01_vex_waiting` | VEX | I have been first for three hours, and it still will not open! | 8.0 |
| a5_2 | `cutscene_05_act5_02_two_slots` | KAI | Blue and red, just like Zibbo's picture! Vex, will you fly in with me? | 8.5 |
| a5_3 | `cutscene_05_act5_03_vex_answers` | VEX | Fly with you? Fine, but I go through the door FIRST! | 7.0 |
| a5_4 (clip) | `cutscene_05_act5_04_giant_wakes` | SKYBREAKER | Blue and red, together at last! Now catch me, and shoot my gold lights! | 8.5 |

- **a5_1 (reversal + joke):** the giant round heart door, huge and shut. Vex lying on his back on top of his parked pod in front of it, bored, hat over his face, the feather drooping. A small pile of things he tried: a bent horn, a tiny ladder, a big glove for knocking. Kai, Pepper and Orbi arriving, small, puzzled. Bottom: plain hull floor.
- **a5_2 (the turn, Kai's choice):** close on the door: two round slots side by side, one glowing blue (Kai's ship is in it), one red slot still dark. Pepper's orange ship noses at the red slot and it stays dark; Pepper shrugs and points at Vex. Kai in front, half-turned to Vex, holding out one hand to him, a small brave smile (it costs her). Vex sitting up, hat pushed back, surprised. Bottom: plain floor.
- **a5_3 (the answer, joke):** Vex slapping Kai's hand in a high five, big grin, hat back on at a proud angle, his other hand already pointing at the door; his red pod edging forward a little ahead of her blue ship. Kai with a dry one-sided smirk, eyes rolled up. Pepper behind, laughing. Bottom: plain floor.
- **a5_4 (whoa, cliffhanger):** the red slot lights up and the giant wakes: all its visor lights open into one warm ring of gold lights, its arms unfold across the whole sky, the round door glowing. It leaps away toward a soft pale-lilac edge of the sky (bright, not gloomy). In front: Kai's blue ship and Vex's red pod side by side, nose-up, ready to chase, Pepper's orange ship just behind. Bottom: soft clouds.
- **a5_4 clip (6 s):** the red slot glows, the visor lights blink open one by one into a ring of gold lights (the targets of its game); the arms unfold; the giant bounds off; the blue ship and the red pod tilt and shoot after it together.

### ENDING (after sector 24) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| e1 | `cutscene_06_ending_01_giant_gift` | SKYBREAKER | You two flew together. Now, break the sky! | 7.0 |
| e2 | `cutscene_06_ending_02_sky_opens` | PEPPER | Whoa, a whole new sky! Told you, two ships can do more than one. | 8.5 |
| e3 (clip) | `cutscene_06_ending_03_next_race` | VEX | Fine, we won together. But next race, I am FIRST! | 10.0 |

- **e1:** the giant, gentle and happy, gold visor lights curved like a smile, holding one huge hand out palm up; on its palm the blue ship and the red pod side by side, the orange ship hovering just above them. Above them, the sky shell shows one long bright crack waiting. Middle: Kai and Vex bust-size in front of their ships, both looking up, matching grins. *Uses the Skybreaker sheet's "heart back" open-hand pose.*
- **e2 (whoa + payoff):** the sky breaks open like an eggshell: big curved pieces float away as sparkles, and behind it a bigger, brighter sky of pink and teal planets and gold stars. Two new star pictures shine there: a pair of round goggles and a big feathered hat (their names in the stars, no text). Middle: Pepper in front, arms wide, scarf flying, laughing; Kai behind her, laughing too. Bottom: soft starry navy.
- **e3 (hook, last line):** Vex's red pod already zooming toward a far new planet, Vex leaning back, waving and pointing at himself; Kai bust in front, goggles down, smirk, leaning forward to chase; Orbi spinning, Pepper revving; small in a corner, Zibbo waving from a starbase window holding up a new shiny gadget for the next race. Bottom: soft stars.
- **e3 clip (10 s):** the pod zips off first; Kai pulls her goggles down; the blue and orange ships rise after it toward the new planets; camera pushes into the new sky.

---

## 5. All 23 lines (captions, translation, TTS)

| # | image_file | Speaker | English | Words |
|---|---|---|---|---|
| i1 | cutscene_00_intro_01_sky_cracks | NARRATOR | Once in a thousand years, the sky over Kai's home cracks open. And it is tonight! | 16 |
| i2 | cutscene_00_intro_02_orbi_legend | ORBI | Good news, Kai, the Skybreaker is waking up! First one there becomes a picture made of stars. | 17 |
| i3 | cutscene_00_intro_03_vex_on_screen | VEX | Captain Vex here! My ships will block you all, and I will be FIRST! | 14 |
| i4 | cutscene_00_intro_04_kai_launch | KAI | Not tonight, Vex. Orbi, let's go, I will get there first! | 11 |
| a1_1 | cutscene_01_act1_01_vex_practice_ship | VEX | My Hornet Queen! Fine, that was only my practice ship. | 10 |
| a1_2 | cutscene_01_act1_02_pepper_offer | PEPPER | Kai, wait for me! Two ships can do more than one! | 11 |
| a1_3 | cutscene_01_act1_03_pepper_follows | KAI | Thanks, Pepper, but I fly alone. I am faster that way. | 11 |
| a2_1 | cutscene_02_act2_01_vex_in_window | ZIBBO | Friend, Vex came through the wormhole first. Right into my window! | 11 |
| a2_2 | cutscene_02_act2_02_zibbo_picture | ZIBBO | This is the last sky race, long ago. One blue ship, one red ship. | 14 |
| a2_3 | cutscene_02_act2_03_blue_wins | KAI | Blue and red, like me and Vex? Then blue won, and I will too! | 14 |
| a3_1 | cutscene_03_act3_01_vex_honey | VEX | First into the bug hive! I got stuck in the honey on purpose. | 13 |
| a3_2 | cutscene_03_act3_02_pepper_tow | PEPPER | Hold still, Kai, I will pull you free! Two ships can do more than one. | 15 |
| a3_3 | cutscene_03_act3_03_crystal_sky | KAI | Okay, okay, you can stay. Now, past the crystal guards! | 10 |
| a4_1 | cutscene_04_act4_01_giant_found | ORBI | Kai, that is not a moon. That is the Skybreaker, and it is still asleep! | 15 |
| a4_2 | cutscene_04_act4_02_vex_snore | VEX | First! Wake up, big one, the winner is here! | 9 |
| a4_3 | cutscene_04_act4_03_guards_wake | KAI | Its guards are waking up, and they want a game! Pepper, Orbi, stay close. | 14 |
| a5_1 | cutscene_05_act5_01_vex_waiting | VEX | I have been first for three hours, and it still will not open! | 13 |
| a5_2 | cutscene_05_act5_02_two_slots | KAI | Blue and red, just like Zibbo's picture! Vex, will you fly in with me? | 14 |
| a5_3 | cutscene_05_act5_03_vex_answers | VEX | Fly with you? Fine, but I go through the door FIRST! | 11 |
| a5_4 | cutscene_05_act5_04_giant_wakes | SKYBREAKER | Blue and red, together at last! Now catch me, and shoot my gold lights! | 14 |
| e1 | cutscene_06_ending_01_giant_gift | SKYBREAKER | You two flew together. Now, break the sky! | 8 |
| e2 | cutscene_06_ending_02_sky_opens | PEPPER | Whoa, a whole new sky! Told you, two ships can do more than one. | 14 |
| e3 | cutscene_06_ending_03_next_race | VEX | Fine, we won together. But next race, I am FIRST! | 10 |

All sentences are 14 words or fewer, at most 2 per beat. Speakers: Kai 6, Vex 7, Pepper 3, Orbi 2, Zibbo 2, Skybreaker 2, Narrator 1 (23). Translator brief: Kai and Pepper are girls (feminine forms in Hebrew and Arabic), Orbi is neutral, Vex is a boy; "FIRST" is the same single word every time (Hebrew ראשון, Arabic الأول, Japanese 一番, Chinese 第一); "Two ships can do more than one" must be translated identically all three times. "A picture made of stars" means a constellation, never a photo (not תמונה or 写真 alone). FIRST is stressed, not shouted; languages without capitals show it in caption colour. Translate "Skybreaker" by meaning where the language allows (he שובר השמיים, zh 破天者, ar كاسر السماء, es Rompecielos, pt Quebra-Céu) so "break the sky" echoes the name; it must match the boss name and start screen in each language. Pepper is transliterated (zh 佩珀), never translated.

---

## 6. Setups and payoffs, running gags

| Setup | Where | Payoff | Where |
|---|---|---|---|
| "The first pilot to reach it" (the rule as told) | i2 | First is not enough: the door will not open for one | a5_1 |
| Vex: "I will be FIRST!" | i3 | He is first, for three hours, at a locked door; last line "next race, I am FIRST!" | a5_1, e3 |
| Kai: "I will get there first!" / "I am faster that way" | i4, a1_3 | "Vex, will you fly in with me?" | a5_2 |
| Pepper follows in secret | a1_3 still | Pepper pulls Kai out of the honey | a3_2 |
| Zibbo's picture: one blue ship and one red ship | a2_2 | "Blue and red, just like Zibbo's picture!"; Pepper's orange ship cannot light the red slot | a5_2 |
| Kai misreads it: "Then blue won" | a2_3 | Blue and red win together | a5_2, e2 |
| The giant asleep, door shut | a4_1 | It wakes when blue and red come together | a5_4 |
| Vex has to be first at everything | i3 to a5_1 | He says yes to Kai, on one condition: he goes through the door FIRST | a5_3 |
| "A picture made of stars" | i2 | Goggles and hat pictures made of stars in the new sky | e2 |
| The cracks over Kai's home (looks bad) | i1 | The sky breaks open like an egg (it was good) | e1, e2 |
| "ONE SHIP" on the start screen | start | One ship is never enough | e2 |

**Running gag 1, "FIRST!" (Vex), six times, each with a new layer:** a boast (i3) → first through the wormhole, into a window (a2_1) → first into the hive, stuck "on purpose" (a3_1) → first to wake the giant, blown away by a snore (a4_2) → first for three hours at a locked door (a5_1) → his price for teaming up: "I go through the door FIRST!" (a5_3) → reversal: he shares the win, then claims the next race (e3). Each disaster is visible without reading.

**Running gag 2, "Two ships can do more than one" (Pepper), three times:** an offer Kai refuses (a1_2) → proof (a3_2) → "Told you" (e2).

**Visual gags for sharp eyes:** Pepper sneaking in Kai's engine trail (a1_3, a2_3), Vex's crooked screen (i3), the hat always landing somewhere wrong (a1_1, a2_1, a3_1, a4_2, a5_1).

**Concrete reason to play again:** "next race" = a new run; the victory card shows TIME, and Vex's rematch line sends the player at it (section 7).

---

## 7. In-game texts outside the cutscenes that must change

| Where | Old | New |
|---|---|---|
| `Main.gd` victory card | HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT. | VEX WANTS A REMATCH. BEAT YOUR TIME! |
| `StarbaseShop.gd` sidekick card | A helper ship flies with you. | Pepper flies with you, even if you say no. |
| `Juice.gd` sidekick pickup popup | WINGMAN! | PEPPER IS HERE! |
| `StarbaseShop.gd` giddy buy line | Forget the war, you and I should open a chain! | With this, Vex will never be first! |

Kept: the English tagline "%d SECTORS · ONE SHIP · BREAK THE SKY", every boss and sector name. Translators: render "BREAK THE SKY" with the plain verb that also fits an egg breaking open when something hatches (Hebrew לבקוע, Chinese 破开, Japanese 破る, Arabic شقّ; check with a native speaker), and use the same verb in e1. Build notes (not text): 22 new caption keys replace the old ones; the TTS tool needs a speaker per line (7 voices); `FinaleTest.gd` and `StoreScreenshotsGen.gd` point at old image names.

---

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
