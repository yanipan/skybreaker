# Kid panel A: six simulated first-time players

**Read this first.** These are six simulated kid personas, not real children. They judged still frames only: no sound, no motion, no touch, no timing. Anything that depends on feel (how fast enemies move, whether the drag steering feels good, music, narration) is outside what they could see. Frames marked [forced] in `docs/quality/baseline/SCREENS_INDEX.md` are real screens that the capture tool reached by setting a value. The capture build was offline, so every co-op and leaderboard screen shows its offline or error state. A real online player would see those less often.

Evidence used: sheets `tall_1..10`, `small_1`, `compare_start`, `compare_hud`, `compare_shop`, `tall-he_1..2`, `tall-ja_1`, and full-size frames `tall/55`, `57`, `66`, `72`, `103`, `16`, `tall-he/06`, `tall-he/08`. There are no Portuguese or Chinese captures. Sofia and Haoran are judged on the English frames plus what the Hebrew and Japanese sheets show gets translated (menus, HUD words, shop, game over). The story cutscenes and the boss and alert banners were not captured in any language other than English.

---

## 1. Scores (out of 10)

| Kid | (a) Do I know what to tap | (b) Do I understand each number and icon | (c) Is it exciting | (d) Would I show a friend | Kid average |
|---|---|---|---|---|---|
| Mia, 7, USA | 4 | 2 | 7 | 5 | 4.5 |
| Jayden, 9, USA | 7 | 5 | 6 | 4 | 5.5 |
| Oliver, 11, UK | 6 | 5 | 6 | 5 | 5.5 |
| Sofia, 8, Brazil | 5 | 3 | 7 | 6 | 5.3 |
| Noam, 10, Israel | 6 | 4 | 7 | 6 | 5.8 |
| Haoran, 13, China | 7 | 6 | 6 | 3 | 5.5 |
| **Question average** | **5.8** | **4.2** | **6.5** | **4.8** | **5.3** |

Pattern: the game looks exciting to everyone (c is the best column). Reading the screen during play is the weakest (b). Sharing is low because nobody saw a moment that is easy to show off or a friend-vs-friend hook that worked (co-op and challenges were offline in this capture).

---

## 2. Ranked confusion and boredom moments

| # | Moment | Frame(s) | Kids who hit it | Exact words or icon |
|---|---|---|---|---|
| 1 | First fight: half the HUD has no meaning | 55, 56, 57 | all 6 | three thin vertical bars on the left with icons `III`, `!`, a rocket and tiny `1` under each; the `P` bubble beside the ship; two small orange squares on the ship; the empty grid box bottom right (it is the joystick, every kid read it as a map or "nothing") |
| 2 | Fire wheel letters never explained | 55, 60, 61, he/06 | Mia, Sofia, Noam, Oliver, Jayden | `P`, `M`, `B`, `L1`, `L2`; Hebrew `פ` `ט` `ק` with level tags that read as a letter-number mash; `TORP x1` (Hebrew `טורפ'`) |
| 3 | Long wait before the first shot (boredom) | 01, 02, 03, 05, 51-54 | Jayden, Haoran, Oliver | two publisher splashes, a loader, a name box, then 4 story cards before the ship appears |
| 4 | Name box rules | 05, 06, 07 | Mia, Sofia, Noam | "3-16 letters, numbers or _", "Letters, numbers and _ only." ("what is _?") |
| 5 | Shop is a wall of small words and math | 72-77 | Mia, Sofia, Noam, Oliver | `FUNDS`, `HULL REPAIR`, `[LVL 3/30]`, "Boost phaser firepower one tier.", `ENERGY CELL (0/8)` "+40% weapon energy and +15% faster recharge", `THRUSTER UPGRADE TIER 0/3`, grey `100%` box that looks like a button, greyed prices with no reason (76), merchant says "credits" but prices are `$` |
| 6 | Story words too hard / story is a speed bump (boredom) | 51-54, 95-97 | Mia, Sofia, Noam (words); Jayden, Haoran (skip) | "Earth orbit. 03:47 UTC.", "dead colony", "Forty years of silence", "One pilot transmits a final word", "It's awake." |
| 7 | Debug text on the pause screen | 66 (also he/11, ja/11) | Jayden, Oliver, Haoran | "phys ok stalls 0 ticks 60/s ship 1/1" |
| 8 | Two end screens in a row, second one scolds | 103 then 104; 109 then 110 | Jayden, Oliver, Noam, Haoran | GAME OVER card, then RUN OVER card with "Not ranked: this run started offline." |
| 9 | Which bar is my health? | 55, 65, 99, 100 | Mia, Sofia, Oliver | 3 red hearts top left, cyan and green lines under the ship, the left bars; "2 LIVES REMAINING" small and grey under the big red SHIP DESTROYED |
| 10 | Score feels tiny next to the leaderboard | 57 vs 16 | Jayden, Oliver, Haoran | own "SCORE 6" after a full wave vs "1,284,500" at #1; `S24`, `S22` column ("is that money?") |
| 11 | Zero and nine look like letters | 55, 72, 80 | Mia, Sofia | `SCORE Ø`, `$Ø`, `BUY $61Ø`, `BEST RUN 97` reads like "S7" |
| 12 | Hype words too small to read in the action | 58, 59, 83, 85, 89 | Jayden, Haoran, Oliver | "x5 ON FIRE!", "x3 BOOM!" over the money; "POWER UP!"; "BEAM +2! HOLD IT ON THE BOSS"; "ESCORTS INCOMING!"; "IRON TORTOISE · SHELL 3" |
| 13 | Co-op button only ever errors (offline capture) | 26, 27, 28, 31, 32 | Jayden, Haoran, Noam | "Could not reach the co-op service. Check your connection." on PLAY NOW, PLAY WITH A FRIEND and JOIN alike |
| 14 | Controls crowd each other on small phone and tablet | compare_hud small and tablet | Oliver, Mia | small: TORP button overlaps the `+` ring and almost touches the ship; tablet: TORP circle sits on top of the ship bubble |
| 15 | Start screen art does not say "space shooter" | 04, 80 | Haoran, Jayden, Sofia | a gold turtle-king in a red robe sitting on money with a `$` belt |
| 16 | Settings words | 09, 10 | Mia, Sofia, Noam | "WEAPONS LEFT · STICK RIGHT", "PLAY STATS ON", "ID 3c97cb93" |

---

## 3. Ranked findings

Harm = how much it hurts a new kid's first session. Display-only = changes text, layout or art only, no game rules.

| # | Finding | Screen / frame | Evidence | Harm | Concrete fix | Size | Display-only? | Risk to saves or revenue |
|---|---|---|---|---|---|---|---|---|
| 1 | Nobody can read the in-flight HUD: left bars, `P` bubble, orange squares, grid box | 55, 56, 57, 64 | 6 of 6 kids could not name the left bars or the grid box; 4 thought the box was a map | High: kids ignore the joystick and the weapon meters, then cannot explain why the gun "stops" | First sector: one-line labels that point at each thing and fade after 4 s ("ENERGY", "MOVE STICK"); draw a thumb icon inside the grid box until first touch; put the weapon letter on top of each bar | medium | yes | none |
| 2 | Fire wheel `P / M / B` and `L1` are code, not words | 55, 60, 61, he/06 | Mia, Sofia, Noam could not guess; Hebrew level tag reads as a jumble | High for under-10s | Replace letters with small weapon pictures (bullets, rockets, laser line); `L1` -> "Lv 1" or pips; first sector: pulse the wheel once with "SLIDE TO SWITCH GUNS" | medium | yes | none |
| 3 | About 8 screens before the first shot on a first launch | 01-05, 51-54 | Jayden: "I'd be gone by the name thing"; Haoran tapped SKIP on beat 1 | High for impatient kids (the biggest share of shooter players) | Merge the two publisher splashes into one; move the name prompt to after the first game over; keep SKIP on the intro but make it bigger and show it from the first frame | quick to medium | mostly (name timing is flow) | low: name later may lower leaderboard sign-ups slightly |
| 4 | Debug line visible on pause | 66, he/11, ja/11 | "phys ok stalls 0 ticks 60/s ship 1/1" | Medium: looks broken, Haoran "it's a test build" | Hide it in release builds (check it is not already hidden there; the capture may be a debug build) | quick | yes | none |
| 5 | Shop text too long and too small; status boxes look like buttons; no reason when you cannot buy | 72-77, compare_shop | Mia and Sofia read only pictures and prices; 76 greys prices with no "need $X more" | Medium-high: kids buy randomly or leave, upgrades feel meaningless | One short line per item ("+1 shield hit", "more bullets"); show level as filled dots, not `LVL 3/30`; make the `100%` box look like a label ("FULL"); on a too-dear item show "NEED $220 MORE"; make PURCHASED! big and on the item | medium | yes | revenue-neutral now; clearer shop helps any future IAP |
| 6 | Two end screens in a row; second one says "Not ranked: this run started offline." | 103 -> 104, 109 -> 110 | Noam: "it said I lost twice"; Jayden: "why is it telling me off" | Medium: the end is the moment kids decide to play again | Skip the RUN OVER panel when it has nothing new (offline, no challenge); if shown, kinder text ("Score saved on this phone"); put PLAY AGAIN on it too | quick | yes | none to saves (score still saved); none to revenue |
| 7 | Health is three different things (hearts, ship bars, left bars) | 55, 65, 99-100 | Mia thought hearts were health; Oliver could not tell shield from hull | Medium: deaths feel random | Label once in sector 1 ("LIVES" by the hearts); make "2 LIVES REMAINING" bigger and white; flash the ship bar red when low | quick | yes | none |
| 8 | Story text reading level | 51-54, 95-97 | "03:47 UTC", "dead colony", "transmits"; Mia, Sofia, Noam lost | Medium for under-10s and non-English (if story lines are not translated: not captured) | Shorter lines in plain words ("A dead planet is sending a message."); drop the UTC time; confirm translation and narration in pt, he, zh | quick | yes | none |
| 9 | Slashed-zero font and 9-like-S | 55, 72, 80 | `$Ø`, `SCORE Ø`, `BEST RUN 97` read as "S7" | Medium for young and non-English readers, money is everywhere | Use the plain body font (as on GAME OVER, frame 103) for all numbers | quick | yes | none |
| 10 | Callouts and boss lines too small to read mid-fight | 58, 59, 83, 85, 89 | "x5 ON FIRE!", "BEAM +2! HOLD IT ON THE BOSS", "IRON TORTOISE · SHELL 3" | Medium: the exciting moments are wasted; the one boss tip nobody reads | Combo callouts larger and centred above the ship, not over the money; boss tip as a short centred banner for 2 s | quick | yes | none |
| 11 | Controls overlap on small phone and tablet | compare_hud | small: TORP over the `+` ring; tablet: TORP over the ship | Medium for Oliver-type phones, mistaps fire torpedoes | Re-check the layout at 750x1334 and 2048x2732; keep TORP clear of the ship's lowest position | medium | yes | none |
| 12 | Own score tiny vs leaderboard, `S24` column unexplained | 16, 57 | "SCORE 6" vs "1,284,500"; `S24` read as money | Low-medium: kids feel they can never place | Header for the column ("SECTOR"); on the board show "you are Nth among players who reached sector X" | quick | yes | none |
| 13 | Co-op screens show only errors when offline | 26-32 | three different buttons, same error | Low-medium (offline only, but kids on mum's phone or school wifi hit it) | Check connection before showing the three buttons; one friendly screen "Co-op needs internet" with a retry | quick | yes | none |
| 14 | Name prompt rules | 05-07 | "3-16 letters, numbers or _" | Low-medium for under-9s | "Pick a name (3 to 16 letters)"; offer a random-name button | quick | yes | none |
| 15 | Start art does not show a ship | 04, 80 | Haoran: "casino game?"; Jayden: "where's the spaceship" | Low in session, higher for store page and screenshots | Add the player ship to the start art or behind the logo | medium (art) | yes | possible store conversion effect; test it |
| 16 | Settings jargon and visible ID | 09, 10 | "WEAPONS LEFT · STICK RIGHT", "PLAY STATS", "ID 3c97cb93" | Low | Icon of a hand for side choice; move the ID to a smaller "about" line | quick | yes | none (keep the stats toggle as is for privacy) |
| 17 | Hebrew shop brackets and HUD tags mirror badly | he/08, he/06 | "[רמה 2/6]" shows with mismatched brackets; wheel level tag reads backwards | Low (Noam noticed but did not care) | Drop the brackets around level text in RTL languages; use pips | quick | yes | none |

---

## 4. Walk-throughs

### Mia, 7, USA (slow reader, Roblox and Toca on a tablet)

- **01-02 splash:** "A purple fluffy monster! He's so cute. SHIM... SHIMON... STER. Is he in the game?" Best moment of the whole first minute for her.
- **03 loader:** "Sky... breaker. Loading." Cannot read "DEEP SPACE CALL SIGN".
- **04 start:** "A turtle king with money! NEW... GAME. Green one." Taps NEW GAME. Ignores the grey CONTINUE ("it's broken").
- **05-07 name:** "What should we call you... I don't know what that line thing is" (the `_`). Types "mia" then gets "Use 3 to 16 characters"? (if she types "Mi" first). **First confusion here.** Asks a grown-up, or taps LATER because it is blue and "later is nice".
- **09-12 settings:** would not go there. If she did: "WEAPONS LEFT STICK RIGHT? Weapons can't be left."
- **51-54 intro:** looks at the pictures only. "A dish. A TV with a squiggle. A rocket! Launch!" Cannot read "03:47 UTC" or "dead colony". Not bored, the pictures are pretty.
- **55-57 first fight:** "I'm the blue ship in a bubble. The circle with letters, P, M, B, what is that? There's a red one, TORP, x1." Does not know what `L1` is, thinks the left bars are "loading bars". The grid box "is a map". Thinks the round pickups are candies. **Exact moment of confusion: 57, too many circles; she does not know which ones are hers and which she should grab.**
- **58-59:** "x5 ON... something" too small.
- **60 beam:** "Whoa, a laser! I pressed the green part!" Likes it.
- **65 low health:** does not notice; the hearts are still three.
- **66 pause:** "PAUSED. RESUME. Main... menu." Ignores the grey tiny line.
- **72 shop:** "A frog shop man! Pictures! A shield bubble! BUY $255. Do I have money? $18450 is a lot." Buys the shield because it has a ship in it. Cannot read "Boost phaser firepower one tier". Sees "100%" and taps it, nothing happens. **Second confusion.**
- **76 cannot afford:** "Why are they dark? Did I break it?"
- **78-79:** "3... GO!" Likes it.
- **83-87 boss:** "A big ship with a red bar. ENRAGED! It's angry!" Loves the big yellow explosion at 87.
- **91 red alert:** "Red! Something is coming. METEOR... field." Excited.
- **95-97 story:** pictures only, taps SKIP because she cannot read it.
- **99-100 death:** "SHIP DESTROYED. Oh no." Does not read "2 LIVES REMAINING" (small grey).
- **103 game over:** "GAME OVER. PLAY AGAIN!" Taps PLAY AGAIN.
- **Most bored:** the shop scrolling (74-75), lots of words.
- **Best moment:** the purple monster splash, then the beam laser (60).
- **To a friend:** "There's a cute monster and then you shoot spaceships and a frog sells you stuff."
- **Slow, noisy or in the way:** "The name box. The words in the shop. The circles at the bottom are too many." On a tablet she would put her hand on the TORP circle that covers the ship (compare_hud tablet).
- **Scores:** a 4, b 2, c 7, d 5.

### Jayden, 9, USA (fast reader, Brawl Stars and Fortnite daily, impatient)

- **01-03:** "Two logos and a loading bar. Come on." **Bored at 03 already.**
- **04 start:** "NEW GAME, obviously. Why is there a turtle with money, is this a casino game? Where's the ship?" Notices EXIT: "Who taps exit."
- **05 name:** types "JAYDEN_GOAT". Fine. Annoyed it asks before he has even played.
- **51-54 intro:** reads "Earth orbit. 03:47 UTC. A signal from a dead colony." "Okay, cool, skip." Taps SKIP on beat 2.
- **55 first fight:** "Sector 1: First Contact. Score 0, best 0, hearts are lives. Wheel is guns, P is... pistol? M is missile, B is bomb?" Guesses B wrong (it is beam). Ignores the left bars. "The box in the corner, minimap? There's nothing on it." **Confusion: 56-57, the box, and `L1`.**
- **57-58:** "Those ships just fly in rows. Kill them. x5 ON FIRE! nice, but it's tiny, I had to look for it."
- **62-63 torpedo:** "BOOM TAP! Huge explosion. That's the best part." **Best moment: 63 torpedo blast.**
- **66 pause:** "phys ok stalls 0 ticks 60/s ship 1/1? Is this a beta?"
- **68-70 warp:** "WARPING TO SECTOR 2. Black screen. Hornet's Nest." Fine, a bit slow.
- **72 shop:** "18k, buy everything. Phaser 3/30, so there's 30 levels. Energy cell +40%, sure." Buys fast. "Two close buttons, the X and LEAVE STARBASE."
- **78 GET READY 3:** "Again a countdown, I just want to fly."
- **83-86 boss:** "HORNET QUEEN, health bar. BEAM +2! HOLD IT ON THE... I couldn't read the rest, it's in the corner." "ENRAGED is hype."
- **89 Iron Tortoise:** "Okay that boss looks sick. SHELL 3, I guess shoot the shell."
- **95-97 story mid-run:** "Another story? Skip." **Bored at 95.**
- **103 game over then 104:** "Game over, fine, PLAY AGAIN. Wait, I tapped MAIN MENU by accident and now it says RUN OVER, not ranked, started offline. So my score doesn't count?? That's trash."
- **16 leaderboard:** "NovaQueen has 1.2 million. I had like 500 after sector 6 (98). How?"
- **25-32 co-op:** "PLAY NOW, error. PLAY WITH A FRIEND, error. JOIN, error. Okay co-op is broken." (offline capture)
- **To a friend:** "It's an old-school space shooter, torpedoes are fire, but the co-op didn't work."
- **Slow, noisy or in the way:** "Logos, name box, intro, the countdown after the shop, the second story. Too much text in the shop."
- **Scores:** a 7, b 5, c 6, d 4.

### Oliver, 11, UK (average reader, FIFA and Subway Surfers, old small Android)

- **01-04:** "Shimonster presents. Skybreaker, 24 sectors, one ship." Reads the tagline. On his small screen the start buttons are fine (compare_start small).
- **05 name:** "OLLIE_11", SAVE. On his phone it says "No connection. Try again later." (08) when he is on bad wifi. "Did it save or not?" **First confusion.**
- **09 settings:** checks settings like he does in FIFA. "WEAPONS LEFT · STICK RIGHT, joystick on, vibration on, play stats on. What's play stats? 'Anonymous play stats help balance the game.' Okay." Turns vibration off (old phone).
- **51-54 intro:** reads it. "Forty years of silence. One word repeating. Bit dramatic." Does not skip the first time.
- **55-57 small screen (compare_hud small):** "The TORP button is right on top of that plus thing, and my ship is nearly touching it. The box in the corner has a planet drawn over it. Is that a map?" **Confusion: what the grid box is, and the left bars with numbers 1, 1, 1.**
- **58:** "Combo text over my money, I can't read either."
- **61 missile wedge:** "Oh, the wheel switches guns, M is missiles. Fair."
- **65:** "Which one is my health, the hearts or the bar under the ship?"
- **72 shop (compare_shop small):** "Words under each item are tiny on my phone. LVL 3/30. HULL REPAIR, 100%, is that a button?" Buys phaser.
- **74-75:** "Thruster upgrade tier 0/3, energy cell 0/8, sidekick. Sidekick sounds good." Wants to know what it does; "Hire a wingmate ship" is tiny.
- **83-89 boss:** "Boss bars are cool. Escorts incoming." Likes the boss blowing up.
- **99-101:** "SHIP DESTROYED, 2 lives remaining, then back to the same sector. Fair."
- **103:** "GAME OVER. New best 84253. You keep $2125, half your funds. So I keep money, nice." Understands it.
- **104:** "RUN OVER, not ranked. So it doesn't count?"
- **16 leaderboard:** "S24, S22, I think that's the sector. Rank #4 is me (in the fake one)."
- **Most bored:** the warp black curtain (69) and countdowns, "it's like an advert break".
- **Best moment:** boss destroyed (87).
- **To a friend:** "It's alright, like the old arcade ones. You get a shop between levels. My phone gets a bit crowded at the bottom."
- **Slow, noisy or in the way:** "Bottom of the screen is busy, the TORP button is in my thumb's way. Text in the shop is too small."
- **Scores:** a 6, b 5, c 6, d 5.

### Sofia, 8, Brazil (reads Portuguese well, English poorly, Free Fire on her mum's phone)

Note: no Portuguese capture exists. If her mum's phone is in Portuguese, AUTO in the language list (11) should show Portuguese menus, as AUTO does in the Hebrew and Japanese sheets. Her reactions to words below assume that; her reactions to letters, numbers and icons do not depend on it.

- **01-02:** "Um monstrinho fofo! (a cute little monster)." Smiles.
- **04 start (in Portuguese per the pattern):** taps the green button. "A turtle king with money, like a pirate."
- **05 name:** sees the rule with `_`. "What is the line?" Types "sofia". Fine.
- **11 language list (if English shows):** finds "Português (Brasil)" by herself, the native names help. Good.
- **51-54 intro:** if English: cannot read "Earth orbit. 03:47 UTC". "Launch" she knows from Free Fire. Not captured whether the story is translated. **First confusion if it is English.**
- **55-57 first fight:** "Coração = vida (heart = life), like Free Fire. P, M, B? I don't know. TORP?" The `Ø` in `$Ø` she reads as "O". The left bars "are like the energy in Free Fire?" She guesses right that they are energy, but not which gun. **Confusion: 55, the letters on the wheel and the `Ø`.**
- **59:** "POWER UP! I know that word." Likes the pickups popping.
- **63 torpedo:** "Explodiu tudo! (Everything blew up!)" **Best moment.**
- **72 shop:** reads the pictures and prices. "$255 for the shield, $610 the blue gun." Does not understand "LVL 3/30" ("level, 3 of 30?"). The frog: "ele é engraçado (he's funny)." Taps 100%, nothing. **Second confusion at 76: everything dark, no reason.**
- **83-86:** "ENRAGED" she does not know, but the red bar shrinking she gets.
- **91:** "RED ALERT, I know red alert!" Excited.
- **95-97 story:** pictures only.
- **103:** "GAME OVER, PLAY AGAIN." Taps it. Doesn't read "half your funds".
- **Most bored:** the story cards and the long shop list.
- **To a friend:** "Tem um jogo de nave com um sapo que vende armas (there's a ship game with a frog that sells weapons)."
- **Slow, noisy or in the way:** "Too many little words. The circles at the bottom."
- **Scores:** a 5, b 3, c 7, d 6.

### Noam, 10, Israel (reads Hebrew, weak English, Brawl Stars and Minecraft)

Uses the Hebrew sheets (`tall-he_1..2`) for menus, HUD, shop, pause and game over. Story cards, boss lines and alerts were not captured in Hebrew, so he meets those in English below.

- **he/01 start:** "משחק חדש (new game), שיתופי (co-op), שיאים (records). Good, it's in Hebrew." Taps משחק חדש.
- **05 name (English frame):** if it stays English he cannot read "What should we call you?" Types NOAM anyway because there is a box. If he types "נועם" he gets "Letters, numbers and _ only." **First confusion: he does not understand why his Hebrew name is wrong.**
- **51-54 intro:** if English, cannot read; "a satellite dish, a screen, a ship. Launch I know." Skips.
- **he/06 HUD:** "ניקוד 1, שיא 1 (score, best). Sector 2: קן הצרעות (Hornet's Nest), cool name. The wheel has פ, ט, ק. פ is פייזר? ט is טילים? ק is קרן? I guessed from the shop." The small level tags under the letters read to him like a letter and a number stuck together. "טורפ' x3 is torpedoes." Left bars: no idea. Grid box: "map". **Confusion: the left bars and the grid box.**
- **he/08 shop:** reads it fine. "מגן חזק יותר (stronger shield), שדרוג פייזר (phaser upgrade)." Notices the brackets around "רמה 2/6" look wrong "but whatever." Likes the frog.
- **he/11 pause:** "מושהה, המשך, תפריט ראשי, יציאה. And some English computer text under it."
- **83-89 boss (English):** "HORNET QUEEN, ENRAGED, I know 'enraged' from Brawl Stars." Iron Tortoise: "this boss looks like Minecraft Wither, cool." **Best moment: 89 boss with plates.**
- **91, 93:** "RED ALERT, METEOR... MEGA ASTEROID!" He gets it from the red screen.
- **he/12 game over:** "המשחק נגמר, שיא חדש! You keep half the money." Clear.
- **he/13 after game over:** "המשימה נגמרה (mission over) again? לא מדורג: המשימה התחילה במצב לא מקוון. Not ranked because offline? I was online!" **Second confusion: two end screens and a scary sentence.**
- **he/05 co-op:** "שחק עכשיו, שחק עם חבר. I want to play with Itay!" Then gets errors (English frames 27-32). Disappointed.
- **Most bored:** English story cards (95-97) he cannot read.
- **To a friend:** "יש משחק חלליות בעברית, יש בוסים מגניבים ובחנות יש צפרדע (there's a spaceship game in Hebrew, cool bosses, and a frog in the shop)."
- **Slow, noisy or in the way:** "English stories. The second end screen. The stuff at the bottom left."
- **Scores:** a 6, b 4, c 7, d 6.

### Haoran, 13, China (reads Chinese, school English, Honor of Kings; judges by how cool it looks)

No Chinese capture. The Japanese sheet shows the font for Chinese-style characters renders cleanly and the wheel keeps Latin `P / M / B`; he is judged on that and on the English frames.

- **01-02 splash:** "A cute purple monster. This is for little kids." Instantly lowers his opinion. **First cool-factor drop.**
- **04 start:** "The logo is OK, gold and shiny. But a turtle in a king's robe on a pile of money? Looks like a slot machine ad, not a space game." EXIT button: "Old Android style."
- **05 name:** "HAORAN_13." Fine.
- **51-54 intro:** "The art is nice, like a movie poster." Reads slowly in English, skips at beat 3. **Bored: 52-53.**
- **55 first fight:** "UI is busy. Wheel with P M B, small bars on the left, a box on the right. In Honor of Kings every icon has a picture. These are letters." Understands hearts and score.
- **57:** "Enemies look the same, red planes in rows."
- **60 beam, 63 torpedo:** "Beam is OK. The torpedo explosion is big, good."
- **66 pause:** "phys ok stalls 0 ticks 60/s. Developer text. Not finished."
- **72 shop:** "Item icons are high quality. The frog merchant is cool." Reads "LVL 3/30" fine. "Why 30 levels for each gun? Too much grinding."
- **84-89 bosses:** "Hornet Queen, phase banners, ENRAGED. Iron Tortoise with the orange plates looks the best in the game." **Best moment: 89.**
- **91-94:** "RED ALERT banner is clean. Mega asteroid is pretty."
- **103-104, 109-110:** "Victory screen is plain text on black. No rewards animation, no rank badge. Then a second panel. Weak ending for 24 sectors." **Most bored and let down: 109-110, also "TIME 1:14" makes no sense for 24 sectors** (that frame was reached by the tool jumping to sector 24, so the time is not a real run time; a real kid would see a longer time).
- **16 leaderboard:** "Top player 1.2 million. My score after 3 sectors was 84,000 (103). OK, reachable." The only thing he would compete on.
- **25-32 co-op:** "Every button errors. Can't show my friends."
- **To a friend:** "Single-player plane shooter, bosses look good, menus look cheap. Don't need to download."
- **Slow, noisy or in the way:** "Kids' monster logo first, the money turtle, debug text, plain end screens."
- **Scores:** a 7, b 6, c 6, d 3.

---

## What the panel agreed on and where they split

- **Agreed (all 6):** the left bars and the bottom-right grid box mean nothing on first sight; the torpedo blast and boss explosions are the high points.
- **Split:** the Shimonster splash is Mia's favourite moment and Haoran's reason to call it a kids' game. The shop is fun for Jayden and Haoran (they read it) and a word wall for Mia, Sofia and Oliver on a small screen. The story is nice pictures for Mia and a speed bump for Jayden and Haoran.
- **Not testable from stills:** whether drag-to-steer feels natural, whether the music and narration carry the story for non-readers, how long sectors feel, and whether the co-op works when online.
