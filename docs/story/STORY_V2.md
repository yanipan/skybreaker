# Skybreaker story v2: "Give It Back Its Heart"

Status: writing only, 27/11/2026. Nothing in the game reads this file yet. It replaces the story in `scripts/CutsceneData.gd` (the "dead colony / rewritten survivors / kill it" story) with a bright one that uses the cast in `docs/art/CHARACTER_BIBLE.md` and is drawn in style A from `docs/art/ART_BIBLE.md`.

Structure kept exactly as the code has it: 7 cutscenes, same triggers (intro before sector 1; after sectors 5, 10, 15, 19, 21, 24), same beat counts (4, 3, 3, 3, 3, 3, 3 = 22 beats), one clip per cutscene (intro and ending about 10 s, acts about 6 s). No player code or test change is needed for the beats themselves; see section 5 for the few code references to old file names.

---

## 1. Logline and the story in 10 lines

**Logline:** A giant machine is breaking the sky, and Kai has to fly through the cracks to give it back its heart.

1. One night, glowing cracks run across the sky over Kai's home.
2. Captain Vex, a show-off space raider, has woken up a giant old machine called the Skybreaker. He wants the whole sky for himself.
3. Kai and her robot helper Orbi take off in the blue ship. Vex's red robot raiders and his "best ships" (Hornet Queen, Iron Tortoise) try to stop her.
4. Pepper, Kai's best friend, joins in her orange ship whenever Kai finds her (the sidekick).
5. Zibbo the frog trader explains: the Skybreaker made the doors in the sky that every pilot flies through (the warps between sectors).
6. Now the Skybreaker makes cracks everywhere. One crack pulled a bug hive into Kai's sky; Kai sends the scared bugs home. Another opens onto a crystal world.
7. Past the crystal world Kai finds the Skybreaker, as big as a moon, and flies inside it.
8. In its heart room the heart is missing. Vex took it so the giant would obey him. Without its heart, it breaks everything. Vex, embarrassed, hands the heart to Kai.
9. Kai chases the Skybreaker to the edge of the sky, gets past its guards, breaks its armour and flies the heart back in.
10. The giant wakes up kind, fixes every crack and opens one brand new door to a new sky. Vex races in first, where a bigger red ship waits: "Let's break through the sky!" (Play again.)

**What "Skybreaker" and "break the sky" mean:** two kinds of breaking. Smashing the sky is the bad kind: the cracks (i2, "Something huge is breaking the sky"). Breaking THROUGH the sky is the good kind: it makes a door to somewhere new, which is what the Skybreaker was built for (the a2_2 picture shows it opening a neat round door, and Zibbo jokes he sold it the door handles). Kai uses the good verb twice: a2_3 "we break through its doors" and the last line "let's break through the sky!". So the start-screen line "24 SECTORS · ONE SHIP · BREAK THE SKY" means "fly through the sky to a new one". English stays as it is; translators render the tagline and both Kai lines with the "break through" verb (Hebrew לפרוץ, Chinese 冲破, Arabic اخترق, Japanese 突き抜ける, Spanish romper / atravesar), never the "smash" verb, and keep the smash verb only for the cracks.

---

## 2. Cast

All lines follow the character bible rules: no idioms, no puns, no teasing the player's skill, no money talk. Cutscene lines may be longer than the bible's 7-word HUD limit (up to 14 words per sentence, 2 sentences per beat).

### Kai (hero, the player)
- **In this story:** a 12 to 14 year old ace who sees the sky crack and goes to fix it. She is never hurt, never scared for long, and is kind to the "enemies" once she understands them (the bugs, the giant, even Vex).
- **How she talks:** short, sure, upbeat; "we" and "let's"; names her friends.
  - "Then I will stop it. Come on, Orbi, let's fly!"
  - "Vex is racing in first again! Come on, Orbi, let's break through the sky!"
- **Voice for casting:** girl, sounds 12 to 13, warm and confident with a little grin in the voice; medium-quick pace, clear consonants; never shouty.
- **Wants:** to fix the sky, and to have the adventure of her life doing it.

### Orbi (robot helper, mission control)
- **In this story:** a ball-shaped robot who flies with Kai, notices things first and explains what is going on. Orbi carries most of the "what now" lines, so a young player always knows the next goal.
- **How it talks:** one fact, then one instruction; often starts with "Kai,".
  - "Kai, the cracks are growing! Something huge is breaking the sky."
  - "It sneezed us out! Hold the heart, Kai, and chase it to the edge of the sky!"
- **Voice for casting:** gender-neutral, light, kind and precise; medium pace, very clear; a soft electronic shimmer added in post; a short "beep" sound before each line (sound only, never written).
- **Wants:** Kai safe and the mission done properly.

### Pepper (best friend, wingmate)
- **In this story:** Kai's best friend, 11, a little clumsy, always loyal. She is the orange sidekick ship from the shop and the pickup.
- **How she talks:** fast, excited, starts with "Whoa" or "Hey".
  - "Hey Kai, wait for me! Spot my orange ship, and we fly together!"
  - "Whoa, the next door is all crystal! Is the Skybreaker in there?"
- **Voice for casting:** girl, sounds 10 to 11, high energy, fast but not rushed, a laugh close to the surface.
- **Wants:** to fly next to Kai and be useful.

### Zibbo (frog trader at the starbase)
- **In this story:** runs the starbase shop that waits near every door in the sky. Old and chatty, he knows the old stories, so he is the one who explains the Skybreaker.
- **How he talks:** warm, proud, says "friend", talks about things and stories, never about money.
  - "Friend, the Skybreaker built every door we fly through. I sold it the door handles!"
  - (in shop, existing tone) "Welcome, pilot! New parts just landed."
- **Voice for casting:** male, jolly uncle about 50, round warm vowels, a small chuckle, medium-slow pace.
- **Wants:** happy customers, and for his old friend the Skybreaker to be itself again.

### Captain Vex (rival, leader of the red raiders)
- **In this story:** a 16 year old show-off who woke the Skybreaker and took its heart to control it. It backfires. **Running gags:** he opens with "Captain Vex here!", every next ship is "even bigger", and he always rushes in first: into the giant (a4_2), which ends with him tied in a bow (a5_2), and into the new sky (e3), where his even bigger ship waits for the next run. He boasts, loses, comes back louder, and in act 5 owns up and hands over the heart. He is the comedy, never the danger.
- **How he talks:** big, dramatic, about himself; always admits a good fight; never mocks the player.
  - "Captain Vex here! I woke up the Skybreaker, and soon the whole sky is mine!"
  - "I took its heart, but now it listens to nobody! Kai, please, you have to fix it."
- **Voice for casting:** boy, sounds 15 to 16 trying to sound grown up, theatrical, booming then squeaky when things go wrong; slower, with dramatic pauses.
- **Wants:** to be the most famous pilot in the sky. Deep down, to be Kai's equal.

### The Skybreaker (the giant, final boss)
- **In this story:** an ancient builder machine as big as a moon. Woken early and without its heart, it breaks the sky. It speaks only once, at the end, when its heart is back.
- **How it talks:** slow, soft, very few words.
  - "Thank you, Kai. Now I will fix every crack in your sky."
  - (not used in the script, for trailers only) "A new door is ready, little pilot."
- **Voice for casting:** very deep, very slow, gentle and kind, like a sleepy grandparent giant; a little echo in post. Never growly.
- **Wants:** to sleep, build doors and be left in peace.

### Bosses without lines (personality for animators and HUD lines later)
| Boss | Who it is |
|---|---|
| Hornet Queen | Vex's "best ship": a buzzing robot hornet, fast and vain. |
| Iron Tortoise | Vex's slowest, proudest ship: a huge armoured shell. "Break the shell!" |
| Hive Mother | Mother of the bug hive the crack pulled in; protective, not evil. |
| Crystal Prism | A living crystal show-off that copies light; lives on the crystal world. |
| Void Reaper | The Skybreaker's door guard: a crescent-shaped ship that sweeps visitors away from the door. Never described as taking lives. |
| Null Archon | Guard of the Null Gate, the way out to the edge of the sky. |
| The Herald | A loud splinter of the Skybreaker that flies ahead of it to announce it. |

Hard-to-say check: Kai, Orbi, Pepper, Zibbo, Vex are 1 to 2 syllables with sounds that exist in Hebrew, Japanese (カイ, オービ, ペッパー, ジボ, ベックス), Arabic and Spanish. Translators must use the same word for "Skybreaker" as the boss name key `THE SKYBREAKER`.

---

## 3. Acts and bosses

| Cutscene before it | Act | Sectors | Place | Boss | What the fight means in the story |
|---|---|---|---|---|---|
| Intro | 1 | 1-5 | Kai's home sky under the first cracks | Hornet Queen (sector 4) | Vex sends his best ship to stop Kai from following him. |
| Act 1 (after 5) | 2 | 6-10 | The outer colonies (small moon towns), "Pirate Skies"; pieces of sky fall on the colonies ("Colony Fall") | Iron Tortoise (sector 8) | Vex hides behind his toughest shell. Kai breaks it and keeps chasing him toward the Skybreaker. |
| Act 2 (after 10) | 3 | 11-15 | Through a crack: a bug hive pulled into Kai's sky | Hive Mother (sector 12) | The bugs are scared and fight back. Kai pushes them back until they can fly home through the crack. |
| Act 3 (after 15) | 4 | 16-19 | The crystal world, the Skybreaker's doorstep ("Heart of Glass") | Crystal Prism (16), Void Reaper (19) | The Prism shows off; the Void Reaper guards the giant's door. Beating it opens the door. |
| Act 4 (after 19) | 5 | 20-22 | Inside the Skybreaker: its heart room and power pipes | Null Archon (22) | Its guard robots try to push Kai out. After the heart room (act 5 cutscene), the Archon guards the gate to the grey edge. |
| Act 5 (after 21) | 6 | 23-24 | The Null Reach, the edge of the sky where the map ends | The Herald, then The Skybreaker (24) | The Herald flies ahead to announce the giant. Kai breaks the Skybreaker's armour so she can fly its heart back in. |
| Ending (after 24) | | | The mended sky and a new door | | Payoff: the giant is kind again; a new sky is waiting (next run). |

Glue for what the player meets every run (no new text needed):
- **Red raiders** (grunts, strafers, bombers, lancers) are Vex's fleet. Ships pop; pilots float off in a bubble.
- **Warps between sectors** are the Skybreaker's doors. Cracks are doors made wrong.
- **The starbase shop** is Zibbo's; he keeps his starbase near the doors so pilots can stop by.
- **Returning mini-bosses** are Vex's spare copies, smaller each time (fits his "my next ship is even bigger" bluster).
- **The beam gift at the first boss** is Orbi's surprise; the existing "BEAM +2! HOLD IT ON THE BOSS" stays.
- **The sidekick** (shop card and pickup) is Pepper's orange ship.
- **Co-op** plays no cutscenes; the partner can be read as "a friend who flies with Kai". No text change.

---

## 4. Shooting script

### Rules for every still (style A, read once)
- **Format:** tall portrait 2:3 (for example 1024 x 1536), cel style A: one closed navy outline `#0E1030`, base + one hard shade + one white highlight, light from the top-left, bright saturated colours, night-navy space `#1B1F4B` with the cyan crack motif `#35E0FF`. Never dark or grim lighting, no rim light, faces always fully lit, no glowing eyes, no tears, no injuries, no weapons pointed at anyone, no text or symbols in the image.
- **Layout:** top third = sky, ships, the big thing; middle third = faces and the action; **bottom third = calm, low-detail background** (floor, clouds, soft stars) that can sit under the caption gradient. No face, hand or key object in the bottom third.
- **Phone-size read:** the one thing that tells the beat (who speaks, what they look at) must read at 360 px wide: big simple shapes, the speaker's face at least 1/5 of the frame height.
- **Recipe:** layered, like the start-screen key art: painted plate (no ship, no Kai) + character cut-outs made from their masters (Kai face + body masters; Zibbo master; Orbi, Pepper, Vex from their first turnarounds) + the **real sprites** `playership.png`, `sidekickship.png`, `enemy_grunt.png` composited by script, nose up, as if flying up the screen. The generator never draws Kai's ship. Check Kai's skin `#A86B45`, cheek strokes, goggles, headset side and star patch on every image.
- **Kai's ship = Kai:** when Kai is flying, use the start-screen grammar: Kai's bust in front, her blue ship flying up behind her.
- **Clips:** made from the still with an image-to-video tool, no text, no lip sync, no new characters, ship sprites must stay on model (reject a clip that redraws them). Convert with `scripts/tools/clip_to_ogv.sh`, same name as the still.

### INTRO (before sector 1, plays once) 4 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| i1 | `cutscene_00_intro_01_sky_cracks` | NARRATOR | One night, the sky over Kai's home began to crack. Bright lines ran from star to star. | 8.0 |
| i2 | `cutscene_00_intro_02_orbi_alarm` | ORBI | Kai, the cracks are growing! Something huge is breaking the sky. | 5.0 |
| i3 | `cutscene_00_intro_03_vex_wakes_it` | VEX | Captain Vex here! I woke up the Skybreaker, and soon the whole sky is mine! | 7.0 |
| i4 (clip) | `cutscene_00_intro_04_kai_launch` | KAI | Then I will stop it. Come on, Orbi, let's fly! | 10.0 |

- **i1 still:** Kai, knees-up, standing on the round landing deck of her home starbase at night, pointing up with one arm, other hand on her headset; surprised brows, mouth a small "oh", goggles up. Orbi floats at her shoulder, eye-lights round. Top third: navy night sky with stars and three or four bright cyan cracks zig-zagging from star to star. Bottom third: the plain deck floor and railings, soft blue. Read at phone size: Kai's pointing arm and the cyan cracks.
- **i2 still:** Orbi close, big in the middle third, worried eye-lines, antenna tip blinking yellow, both side fins up. Kai behind and to one side, hand on headset, listening, focused brows. Top: the cracks are wider now, one big crack across the whole sky. Bottom: soft deck. Read: Orbi's worried face, the big crack.
- **i3 still:** Top half: Captain Vex on a big floating round screen (a plain glowing frame, no text, no buttons), dramatic pose, cape swirled, huge hat with cyan feather, one arm sweeping across the sky. Far behind him, tiny and dark navy, the silhouette of the Skybreaker (a giant round machine with long arms) drawing cracks with its fingertips. Middle: Kai from the front looking up at the screen, arms folded, one eyebrow up, unimpressed smirk; Orbi peeking from behind her. Colours: Vex red and gold against navy; Kai blue. Read: Vex's hat, Kai's "really?" face.
- **i4 still:** start-screen grammar. Middle: Kai bust, three-quarter, pulling her orange goggles down with both hands, confident smirk. Behind and above her: `playership.png` composited nose-up, engine glow, flying up toward the biggest cyan crack; Orbi tucked by her shoulder. Bottom: the starbase deck falling away, soft clouds. Read: goggles going down, the ship heading for the crack.
- **i4 clip (10 s):** slow camera push in toward Kai as the goggles settle over her eyes; the ship rises steadily up the frame and its engine trail glows; the cyan cracks shimmer.

### ACT 1 (after sector 5) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a1_1 | `cutscene_01_act1_01_vex_hat_off` | VEX | You popped my Hornet Queen? Fine, but my next ship is even bigger! | 6.5 |
| a1_2 | `cutscene_01_act1_02_follow_vex` | ORBI | Vex and his robot ships are running to the Skybreaker. Let's follow them! | 6.5 |
| a1_3 (clip) | `cutscene_01_act1_03_pepper_joins` | PEPPER | Hey Kai, wait for me! Spot my orange ship, and we fly together! | 7.0 |

- **a1_1 still:** Vex inside a small round red escape pod with a clear bubble top, his huge hat slipped down over his eyes, one fist shaking at the sky, mouth wide in a comic wail. Joke for sharp eyes: one red raider robot (a small round gunmetal robot head with antenna) floats off in a clear bubble, waving, safe. Around him: orange and yellow pieces of the Hornet Queen popping into puffs and sparkles (no fire, no wreck). Top: Kai's blue ship sprite flying past, small, nose-up. Bottom: soft starry space. Read: the hat over his eyes.
- **a1_2 still:** Top: a line of red raider sprites (`enemy_grunt.png`) flying away toward a row of small, cosy moon towns with round domes, under cyan cracks. Middle: Orbi pointing a fin toward them, determined eye-lights; Kai beside it, hand on headset, nodding, focused smirk. Bottom: calm navy space. Read: Orbi's fin pointing at the fleet.
- **a1_3 still:** Middle: Pepper's bust, big round orange helmet, teal scarf flying, waving one arm high, big grin, freckles; Kai next to her laughing, giving her a high five (hands meet in the middle third, five fingers each, Kai's white cuffs). Top: `sidekickship.png` and `playership.png` side by side, nose-up. Bottom: soft clouds. Read: the high five and the orange ship.
- **a1_3 clip (6 s):** both ships climb up the frame side by side; the orange ship does a small happy side-to-side wiggle; Pepper's scarf flutters; gentle camera push.

### ACT 2 (after sector 10) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a2_1 | `cutscene_02_act2_01_vex_shell` | VEX | My Iron Tortoise had the strongest shell in the sky! How did you break it? | 7.5 |
| a2_2 | `cutscene_02_act2_02_zibbo_story` | ZIBBO | Friend, the Skybreaker built every door we fly through. I sold it the door handles! | 7.5 |
| a2_3 (clip) | `cutscene_02_act2_03_into_the_door` | KAI | Then we break through its doors until we find it. Orbi, something is buzzing in there! | 8.0 |

- **a2_1 still:** Vex sitting cross-legged on one big gunmetal shell plate (amber target mark, no wood) floating in space, arms folded, pouting, hat crooked. Behind him the rest of the shell drifts apart in clean pieces with sparkles. Top: a moon town dome safe and lit, small cyan sky pieces drifting gently. Kai's ship sprite small in the top corner. Bottom: soft stars. Read: Vex's pout on the shell plate.
- **a2_2 still:** inside Zibbo's starbase shop, drawn like the in-game shop screen so players know the place (cosy purple and green, shelves of glowing gadgets, desaturated background). Middle: Zibbo, round and friendly, holding up in both hands a small glowing cyan model of the Skybreaker (a toy-sized hologram of a round giant with long arms opening a door shape); his eyes wide with storytelling, pink tongue showing, no teeth. Kai leaning on the counter, chin on her hand, curious smirk; Orbi on the counter. Bottom: the counter front, plain. Read: the little glowing giant in Zibbo's hands.
- **a2_3 still:** Middle: Kai bust, leaning forward, goggles down, determined grin, one hand on the headset. Behind and above: the blue ship sprite diving up into a round swirling cyan door in the sky (a wormhole ring), with tiny green round bug shapes far inside it (the buzzing Kai hears, setting up act 3). Bottom: soft clouds rushing. Read: the round door and the ship heading in.
- **a2_3 clip (6 s):** the cyan door slowly spins; the ship rises into it; camera pushes in through the ring; Kai's hair streak flutters.

### ACT 3 (after sector 15) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a3_1 | `cutscene_03_act3_01_bug_home` | NARRATOR | A crack had pulled a giant bug hive into Kai's sky. Kai pushed it back through! | 7.5 |
| a3_2 (clip) | `cutscene_03_act3_02_bugs_go_home` | ORBI | Bye, bugs! They are flying home, and the crack is closing behind them. | 7.0 |
| a3_3 | `cutscene_03_act3_03_crystal_door` | PEPPER | Whoa, the next door is all crystal! Is the Skybreaker in there? | 5.5 |

- **a3_1 still (whoa picture):** Top two thirds: a giant round green-and-yellow bug hive, as big as a mountain, stuck half inside a huge cyan crack; hundreds of small round bug shapes buzzing around it. Middle: Kai pushing forward in the start-screen grammar (bust in front, blue ship sprite flying up at the hive), determined grin; the hive is tipping back into the crack. The bugs are cartoon bugs with big friendly eyes (no glow, no stingers pointed at anyone). Bottom: calm space. Read: the hive going back through the crack.
- **a3_2 still (joke):** the hive and the bugs flying up into the closing crack. Middle: Orbi waving a fin goodbye with happy arc eyes, not noticing one tiny bug that stayed behind, sitting on Orbi's antenna ball like a hat; Kai pointing at it, laughing. Bottom: soft stars. Read: the bug on Orbi's antenna.
- **a3_2 clip (6 s):** the bugs fly up and shrink into the crack, which closes to a thin glowing line; the tiny bug on Orbi's antenna wiggles, then zips off after the others at the last second; Kai laughs.
- **a3_3 still:** Middle: Pepper and Kai side by side, both looking up; Pepper with both hands on her helmet, mouth open "whoa"; Kai with the one-sided smirk. Top: a crack opening onto a shining world of pink and pale-blue crystal spires; a big prism shape with a smug face sits on the tallest spire (the Crystal Prism, teased). Bottom: soft clouds. Read: the crystal world through the crack.

### ACT 4 (after sector 19) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a4_1 (clip) | `cutscene_04_act4_01_giant_found` | NARRATOR | Past the crystal world, Kai found it at last. The Skybreaker, as big as a moon! | 8.0 |
| a4_2 | `cutscene_04_act4_02_vex_goes_first` | VEX | Captain Vex here! The giant is mine, so I go in first! | 6.5 |
| a4_3 | `cutscene_04_act4_03_rushes_first` | KAI | He always rushes in first. Stay close, everyone, let's see what is inside! | 6.5 |

- **a4_1 still:** Top two thirds: the Skybreaker, a giant round machine as big as a moon, gunmetal and red with gold trim (matching the final boss colours), two very long arms whose fingertips draw cyan cracks across the sky. A wide visor face with orange-red lights (lights, not eyes). On its chest, a round window that is dark and empty (where the heart belongs: the clue). Small in front: Kai's ship sprite and Pepper's ship for scale. Middle-left: Kai bust, small, looking up with wide eyes and an excited grin. Bottom: crystal spires, low and calm. Read: the giant's size against the tiny ships.
- **a4_1 clip (6 s):** slow camera push toward the giant; its arms move slowly, drawing one new crack; the visor lights pulse gently.
- **a4_2 still (joke):** the giant round door in the Skybreaker's side, open, soft cyan light inside; small crescent pieces of the beaten Void Reaper drifting away in sparkles. Vex's small red pod zooms past Kai's blue ship sprite toward the door, Vex leaning out of the bubble top, one finger up ("me first!"), feather streaming, big proud grin. Middle: Kai bust, one eyebrow up, unimpressed smirk; Orbi beside her with flat "really?" eye-lines. Bottom: gunmetal hull, plain. Read: Vex cutting in front.
- **a4_3 still:** Kai bust, centre, a little shake of the head and a confident smirk, hand on her headset; behind her Pepper salutes and Orbi blinks its antenna; in the background, deep inside the giant's corridor, a tiny red dot (Vex's pod) bumps into a wall with a little star burst. Faces evenly lit. Bottom: plain floor. Read: Kai's smirk.

### ACT 5 (after sector 21) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| a5_1 | `cutscene_05_act5_01_empty_heart` | NARRATOR | In the middle of the giant was a heart room. But the heart was gone! | 7.5 |
| a5_2 | `cutscene_05_act5_02_vex_owns_up` | VEX | I took its heart, but now it listens to nobody! Kai, please, you have to fix it. | 8.0 |
| a5_3 (clip) | `cutscene_05_act5_03_chase_to_edge` | ORBI | It sneezed us out! Hold the heart, Kai, and chase it to the edge of the sky! | 8.5 |

- **a5_1 still:** a big round room of smooth gunmetal and soft cyan pipes. Centre top: an empty star-shaped holder on a stand, faint outline where something was. Middle: Kai, hands on hips, puzzled brows; Orbi with a question-shaped tilt. Behind a pipe at the side, the tip of a huge hat with a cyan feather (Vex hiding, a gag for kids who spot it). Bottom: plain round floor. Read: the empty star holder. The heart is a machine part, never an organ.
- **a5_2 still (joke, payoff of "me first"):** Vex sitting in a big comic knot of soft loose cables, tied like a bow on a present (clearly silly, not tight, not hurting), his hat stuck on top of the bow; his pod parked beside him with a small dent. He holds out the heart, a glowing cyan star-shaped crystal the size of a beach ball, with a sheepish grin and red cheeks. Kai reaching to take it, kind smile, trying not to laugh. Bottom: plain floor. Read: Vex in the bow, the glowing star.
- **a5_3 still (whoa + joke):** the Skybreaker's huge back, from behind, at the moment it sneezes: a big puff of cyan bubbles from its open side door, with Kai's blue ship sprite, Pepper's orange ship and Vex's red pod tumbling out in the puff (Vex upside down). Middle: Kai bust holding the glowing heart in both arms, hair blown back, surprised then determined. Top: the giant striding away toward the soft bright mist at the edge of the sky (pale grey and lilac, not gloomy). Bottom: soft clouds. Read: the bubble sneeze and the heart.
- **a5_3 clip (6 s):** the bubble puff spreads and pops; the ships right themselves and fly up the frame after the giant; the heart in Kai's arms pulses softly; camera pushes forward.

### ENDING (after sector 24) 3 beats

| Beat | image_file | Speaker | Line | Dur. |
|---|---|---|---|---|
| e1 | `cutscene_06_ending_01_heart_home` | NARRATOR | Kai flew the heart back into the giant. Its lights turned warm and gold. | 7.0 |
| e2 | `cutscene_06_ending_02_sky_fixed` | SKYBREAKER | Thank you, Kai. Now I will fix every crack in your sky. | 6.5 |
| e3 (clip) | `cutscene_06_ending_03_new_door` | KAI | Vex is racing in first again! Come on, Orbi, let's break through the sky! | 10.0 |

- **e1 still:** the Skybreaker close, its chest window now glowing with the cyan star heart inside; warm gold light spreading from it in rings across its body; visor lights turned warm yellow. The blue ship sprite just below the window, nose-up, engine trail curving in. Middle: Kai bust, arms up, big open grin (the winning face). Bottom: calm grey clouds turning blue. Read: the glowing heart in the chest.
- **e2 still:** the giant, gentle now, smoothing the sky with one huge hand; behind its hand the cracks close into thin fading lines and stars shine again. Middle: Kai, Orbi (spinning, confetti from fins) and Pepper (waving scarf) cheering; small in a side corner, Vex in his pod, hat crooked, clapping. Zibbo waving from a little starbase window. Bottom: soft starry navy. Read: the giant's open hand and the happy group.
- **e3 still (hook):** the gentle giant holds open a tall new door in the sky, a clean cyan ring with a golden new sky inside (pink planets, a green sun, soft gold stars). Inside the door, far away, the dark red silhouette of a brand new ship bigger than any boss so far, with a hat-shaped top and a feather (Vex's "even bigger" ship, the tease of the next run). Vex's pod is already zooming in, hat flapping, looking back and waving. Middle: Kai bust, goggles down, pointing at the door, one-sided smirk; Orbi and Pepper behind her. Top: Kai's and Pepper's ship sprites nose-up toward the door. Bottom: plain navy. Read: Vex racing in, the big red shape waiting.
- **e3 clip (10 s):** the door opens wider with a soft glow; Vex's pod zips in first; the big red silhouette inside the new sky turns its light on; both ships rise toward the door; camera pushes toward the golden new sky.

### All 22 lines at a glance (for captions, translation and TTS)
| image_file | Speaker | English |
|---|---|---|
| cutscene_00_intro_01_sky_cracks | NARRATOR | One night, the sky over Kai's home began to crack. Bright lines ran from star to star. |
| cutscene_00_intro_02_orbi_alarm | ORBI | Kai, the cracks are growing! Something huge is breaking the sky. |
| cutscene_00_intro_03_vex_wakes_it | VEX | Captain Vex here! I woke up the Skybreaker, and soon the whole sky is mine! |
| cutscene_00_intro_04_kai_launch | KAI | Then I will stop it. Come on, Orbi, let's fly! |
| cutscene_01_act1_01_vex_hat_off | VEX | You popped my Hornet Queen? Fine, but my next ship is even bigger! |
| cutscene_01_act1_02_follow_vex | ORBI | Vex and his robot ships are running to the Skybreaker. Let's follow them! |
| cutscene_01_act1_03_pepper_joins | PEPPER | Hey Kai, wait for me! Spot my orange ship, and we fly together! |
| cutscene_02_act2_01_vex_shell | VEX | My Iron Tortoise had the strongest shell in the sky! How did you break it? |
| cutscene_02_act2_02_zibbo_story | ZIBBO | Friend, the Skybreaker built every door we fly through. I sold it the door handles! |
| cutscene_02_act2_03_into_the_door | KAI | Then we break through its doors until we find it. Orbi, something is buzzing in there! |
| cutscene_03_act3_01_bug_home | NARRATOR | A crack had pulled a giant bug hive into Kai's sky. Kai pushed it back through! |
| cutscene_03_act3_02_bugs_go_home | ORBI | Bye, bugs! They are flying home, and the crack is closing behind them. |
| cutscene_03_act3_03_crystal_door | PEPPER | Whoa, the next door is all crystal! Is the Skybreaker in there? |
| cutscene_04_act4_01_giant_found | NARRATOR | Past the crystal world, Kai found it at last. The Skybreaker, as big as a moon! |
| cutscene_04_act4_02_vex_goes_first | VEX | Captain Vex here! The giant is mine, so I go in first! |
| cutscene_04_act4_03_rushes_first | KAI | He always rushes in first. Stay close, everyone, let's see what is inside! |
| cutscene_05_act5_01_empty_heart | NARRATOR | In the middle of the giant was a heart room. But the heart was gone! |
| cutscene_05_act5_02_vex_owns_up | VEX | I took its heart, but now it listens to nobody! Kai, please, you have to fix it. |
| cutscene_05_act5_03_chase_to_edge | ORBI | It sneezed us out! Hold the heart, Kai, and chase it to the edge of the sky! |
| cutscene_06_ending_01_heart_home | NARRATOR | Kai flew the heart back into the giant. Its lights turned warm and gold. |
| cutscene_06_ending_02_sky_fixed | SKYBREAKER | Thank you, Kai. Now I will fix every crack in your sky. |
| cutscene_06_ending_03_new_door | KAI | Vex is racing in first again! Come on, Orbi, let's break through the sky! |

Caption line break: one sentence per caption line (`\n` between the two sentences), as the current data does.

---

## 5. In-game texts that must change

Only texts that would contradict the new story. Each is a new `strings.csv` key in all 20 languages.

| # | Where | Current English | Proposed English | Why |
|---|---|---|---|---|
| 1 | `StarbaseShop.gd` ITEMS, sidekick card | A helper ship flies with you. | Pepper flies with you in her orange ship. | Act 1 promises Pepper; the shop is where the player finds her. |
| 2 | `Juice.gd` sidekick pickup popup | WINGMAN! | PEPPER IS HERE! | Same promise; Pepper is a girl, "wingman" is the wrong word for her. |
| 3 | `StarbaseShop.gd` ALIEN_LINES_BUY (giddy set) | Forget the war, you and I should open a chain! | With a ship like this, Vex has no chance! | There is no war in this story; ties Zibbo to the plot. |

Translations to change (English unchanged): the tagline "%d SECTORS · ONE SHIP · BREAK THE SKY" in the 19 other languages must use the "break through" verb (see section 1). Translator brief for all story lines: Kai is a girl (feminine verbs to her in Hebrew and Arabic), Orbi is neutral, "the edge of the sky" is a description, not a place name.

Kept on purpose (they fit the new story): the English tagline (explained by the last line), all boss names, all 24 sector names ("Colony Fall" and "Shardfall" = falling pieces of sky, "Heart Chamber" and "Pulse Conduit" = inside the giant, "Null Reach" = the grey edge), "VICTORY!", "ALL %d SECTORS CLEARED", "HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT." (the new door = the harder next run), "BEAM +2! HOLD IT ON THE BOSS", every other Zibbo line.

Not texts, but needed when this is built (for the build step, not this one):
- 22 new caption keys in `strings.csv`; the 22 old caption keys can be removed.
- `scripts/tools/FinaleTest.gd` line 441 asks for narration `cutscene_00_intro_03_decoded_sigil`; `scripts/tools/StoreScreenshotsGen.gd` uses 8 old image names as backgrounds. Both must point at new names.
- Narration is one voice today (Inworld "Eldrin" via `narration_tts.mjs`). The new script needs 7 voices (narrator, Kai, Orbi, Pepper, Vex, Zibbo, Skybreaker) per language, so the TTS tool needs a speaker per line.
- `assets/audio/music/cutscene_mystery.mp3` is a dark ambient loop; the new story wants a bright adventure cue.
- The Skybreaker's look in the stills should match the redesigned final boss sprite (art director finding 6); today `finalboss.png` is the shared spider-crab template.

---

## 6. What changed against the old story, and why

| Old | New | Why |
|---|---|---|
| "Earth orbit. 03:47 UTC. A signal from a dead colony." Adult sci-fi mystery with no hero. | Kai sees the sky crack and takes off in beat 4. Kai is in 20 of 22 stills. | Kids skipped the intro as "a wall" and "like every space movie"; the art director: "no Kai". |
| A dying pilot, a ship "cracks apart", "trailing the dead behind it", "something rewrote them", "kill it, I'm sorry". | Nobody dies or suffers. Ships pop, pilots float off, bugs go home, the giant is healed, Vex owns up. | Art bible section 10 and character bible rule 4 forbid grim content; parents want a show they are glad their 8 year old watches. |
| A faceless weapon AI built from a grandmother. | A giant builder machine that lost its heart, and the rival who took it. | A kid can repeat it in one sentence and the final fight has a clear, kind goal. |
| No cast. | Kai, Orbi, Pepper, Zibbo, Vex and the Skybreaker each have a voice and a reason to be there. | Uses the locked cast; ties the shop (Zibbo), sidekick (Pepper), raiders (Vex) and warps (the doors) to the story. |
| "Skybreaker" only meant "the monster". | The Skybreaker breaks doors into the sky; at the end Kai "breaks the sky" by flying into a new one. | Makes the start-screen line and the game's name pay off. |
| Ending: "And then, from deeper out..." (an ominous threat). | Ending: a gift (a new door), the payoff of Vex's running gag (he races in first again, and his "even bigger" ship waits inside) and the line "let's break through the sky!". | Peak-end: finish on joy plus a concrete reason to start again: beat Vex to the new sky. |
| One narrator reads every line. | Each beat has one named speaker. | Characters talking is the personality the review said Skybreaker lacks next to Space Bananas. |
| Exposition beats ("It made the doors in the sky..."). | Each cutscene has one "whoa" picture or one visual joke; the pictures carry the ideas, the lines carry jokes and hooks (Zibbo's door handles, the bug hat on Orbi, the bubble sneeze). | 7 of 9 panel kids skipped at the Zibbo explanation; the 12 and 13 year olds scored "exciting" 3 to 4. |
| Lines like "The air smells wrong. The walls aren't metal anymore." | Every line at most 14 words per sentence, 2 sentences, words an 8 year old reads, no idioms. | Readable at 7, translates literally into 20 languages. |

---

## 7. Review and revision

One fresh reviewer (opus) read only this script as four kids (7, 9, 11, 13) and a parent of an 8 year old.

**What they said**
- Bright, quick, kind; Vex and his hat gags are the favourite. Parent: "Gentle, kind, no death, and Vex owns up. Good."
- Ending lands: heart back, cracks close, Vex zooms in first. "Let's break the sky" was called "actually kind of cool" by the 13 year old. The 9 and 13 year olds want to play again for "a brand new sky".
- Quotes: "The little ones are waving!" (7), "You popped my Hornet Queen?" (9), "It made the doors in the sky that we fly through." (11), "Fine, but my next ship is even bigger!" (13).
- Problems: four lines too long for a slow 7 year old in 6 s (a2_2, a5_3, a1_2, a1_3); Vex hands over the heart with no reason (a5_2); "it is running to the grey edge" while Kai is inside it (a5_3); "its guard ship" unknown (a4_2); nothing sets up the bugs (a2_3); "your best friend" cringe (a1_3); "we fly now" stiff (i4); "outer colonies" hard; Zibbo not recognisable as the shop frog. Scary: only mild, the moon-sized giant (a4_1).

**What I changed (one revision)**
| Beat | Before | After |
|---|---|---|
| i4 | Then I will stop it. Come on, Orbi, we fly now! | Then I will stop it. Come on, Orbi, let's fly! |
| a1_2 | Vex is flying to the outer colonies. Follow him, and we will find the Skybreaker! | Vex is running away. Follow him, and we will find the Skybreaker! |
| a1_3 | Pepper here, your best friend! Look for my orange ship, and I will fly with you! | Hey Kai, wait for me! Find my orange ship, and I will fly next to you. |
| a2_2 | Friend, the Skybreaker is very, very old. It made the doors in the sky that we fly through. | Friend, the Skybreaker is very old. It made the doors in the sky we fly through. (still now drawn like the in-game shop screen) |
| a2_3 | Then its doors will take us to it. Hold on tight, Orbi! | Then its doors will lead us to it. Orbi, I hear buzzing on the other side! |
| a4_2 | Its guard ship is gone, so the big door is open. We can fly inside! | You beat the Void Reaper, so the big door is open. We can fly inside! (still shows its pieces drifting off) |
| a5_2 | I took its heart, so it would listen to me. Here, Kai, you fix it! | I took its heart, but now it listens to nobody! Please, Kai, you fix it. (still: the giant tied him up in a comic cable knot, his reason to give up) |
| a5_3 | Without its heart, it breaks everything. Quick, Kai, it is running to the grey edge of the sky! | Without its heart, it breaks everything. Fly out, Kai, and follow it to the grey edge! (still: the ship shoots out of the giant's door) |
| all | durations 5 to 6 s | at least about 0.5 s per word (6 to 8 s for acts); narration still holds the beat longer if needed, tap still skips |

**Not changed, on purpose**
- Pepper and Vex have no line in the ending: beat counts are fixed and Kai must have the last line. Both are in the e2 and e3 stills (Vex's race into the door is the visual gag).
- "The bugs were only scared" (a3_1) after the player shot hundreds: kept, because the bugs pop and float home, nobody is hurt, and a2_3 now sets them up.
- The 11 year old wants the next run to feel different, or "a new sky" feels empty. That is a game-design question (a new-sky variant for run 2: palette, enemy mix), flagged for the owner, not a writing fix.

---

## 8. Revision 2 (after the 9 kid + 2 parent panel, `PANEL_STORY_V2.md`)

Kept exactly, as the panel asked: i1, i2, i3, i4, a1_1, a2_1, a3_3, a4_1, a5_1, e1, e2. Stills not changed (being drawn): intro_01, intro_03, intro_04, act2_02 (only its line changed), act4_01.

| Beat | Old line | New line | Why |
|---|---|---|---|
| a1_2 ORBI | Vex is running away. Follow him, and we will find the Skybreaker! | Vex and his robot ships are running to the Skybreaker. Let's follow them! | Raiders are robots (parent ask); goal in one breath. |
| a1_3 PEPPER | Hey Kai, wait for me! Find my orange ship, and I will fly next to you. | Hey Kai, wait for me! Spot my orange ship, and we fly together! | "Find where?"; less tutorial. |
| a2_2 ZIBBO | Friend, the Skybreaker is very old. It made the doors in the sky we fly through. | Friend, the Skybreaker built every door we fly through. I sold it the door handles! | Show, not explain: the picture shows the door, the line is a joke. |
| a2_3 KAI | Then its doors will lead us to it. Orbi, I hear buzzing on the other side! | Then we break through its doors until we find it. Orbi, something is buzzing in there! | Plain logic; plants the good "break through" verb. |
| a3_1 NARRATOR | The bugs were only scared. A crack had pulled their home into Kai's sky. | A crack had pulled a giant bug hive into Kai's sky. Kai pushed it back through! | No guilt about the bugs the player shot; still is now a "whoa" hive. |
| a3_2 ORBI | Look, Kai, they are flying home through the crack. The little ones are waving! | Bye, bugs! They are flying home, and the crack is closing behind them. | Waving babies were cringe for 11+; joke moved to the picture (bug sitting on Orbi's antenna). |
| a4_2 ORBI then VEX | You beat the Void Reaper, so the big door is open. We can fly inside! | Captain Vex here! The giant is mine, so I go in first! | Orbi recapped the fight; Vex starts the "me first" gag. "Void Reaper" is no longer spoken aloud. New file `cutscene_04_act4_02_vex_goes_first`. |
| a4_3 KAI | Goggles down, everyone. Let's see what is inside this giant! | He always rushes in first. Stay close, everyone, let's see what is inside! | Third "goggles down" dropped; Kai gets attitude. New file `cutscene_04_act4_03_rushes_first`. |
| a5_2 VEX | I took its heart, but now it listens to nobody! Please, Kai, you fix it. | I took its heart, but now it listens to nobody! Kai, please, you have to fix it. | Smoother; picture pays off "me first" (tied in a bow). |
| a5_3 ORBI | Without its heart, it breaks everything. Fly out, Kai, and follow it to the grey edge! | It sneezed us out! Hold the heart, Kai, and chase it to the edge of the sky! | Fixes "we are inside it"; a joke; "edge of the sky" translates. |
| e3 KAI | A door to a brand new sky! Come on, Orbi, let's break the sky! | Vex is racing in first again! Come on, Orbi, let's break through the sky! | Gag payoff, concrete replay reason (beat Vex there, his bigger ship waits), good-meaning title line. |

Visual joke or "whoa" picture per cutscene: intro, Vex's screen and Kai's unimpressed face (i3, unchanged); act 1, Vex's hat over his eyes and a raider robot floating off safe in a bubble; act 2, Vex pouting on his shell plate; act 3, the mountain-sized hive (whoa) and the bug on Orbi's antenna (joke); act 4, the moon-sized giant (whoa) and Vex cutting in front (joke); act 5, Vex tied in a bow and the bubble sneeze; ending, Vex racing in and his even bigger ship waiting.

Speaker count now: NARRATOR 5, VEX 5, ORBI 4, KAI 4, PEPPER 2, ZIBBO 1, SKYBREAKER 1 (22).

Build notes added by this round: a4_2 and a4_3 have new file names (their stills were not drawn yet). The tagline translations change in 19 languages (section 5). In-game English texts to change stay at 3.
