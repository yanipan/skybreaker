# Kid panel B: first session on Skybreaker (simulated)

**What this is:** six simulated child personas judging still frames only. No sound, no motion, no touch, no real children. Each kid "walks" the tall-phone contact sheets in the order a new player meets them (sheets/tall_1 to tall_10), with full-size frames opened where a kid would squint. Ethan also looked at the tablet sheets and compare_start / compare_hud / compare_shop. Yael looked at the Hebrew sheets (tall-he_1, tall-he_2). There is no Chinese capture: Meilin's view of translated screens uses the Japanese sheets (tall-ja_1) as the nearest stand-in (shared Han characters, same layout), and every screen not in that 13-frame set is judged in English. Many frames are marked "forced" in SCREENS_INDEX.md (the capture tool reached them); they are still real screens.

Treat these as hypotheses to check with real kids, not results.

---

## 1. Scores (out of 10)

| Kid | (a) I know what to tap | (b) I understand each number and icon | (c) It is exciting | (d) I would show a friend | Kid average |
|---|---|---|---|---|---|
| Ethan, 8, USA, iPad | 6 | 4 | 8 | 7 | 6.3 |
| Aaliyah, 12, USA | 7 | 6 | 6 | 4 | 5.8 |
| Ruby, 10, UK, dyslexic | 5 | 3 | 7 | 6 | 5.3 |
| Lucas, 13, Brazil | 8 | 7 | 7 | 5 | 6.8 |
| Yael, 7, Israel (Hebrew) | 4 | 2 | 8 | 6 | 5.0 |
| Meilin, 9, China (Chinese) | 5 | 3 | 4 | 3 | 3.8 |
| **Average** | **5.8** | **4.2** | **6.7** | **5.2** | **5.5** |

Pattern: the fighting looks exciting (c is the best column), but the HUD numbers and icons are the weakest point for every kid under 13 (b = 4.2). The two youngest non-English or weak readers (Yael, Meilin) and the dyslexic reader (Ruby) score lowest on (b).

---

## 2. Confusion and boredom moments, ranked

Ranked by how many kids hit it, then how early in the session and how badly it stops them.

| Rank | Moment | Frame(s) | Kids who hit it | Exact words or icon |
|---|---|---|---|---|
| 1 | The left-side HUD: three thin vertical bars with tiny icons and tiny numbers, nobody knows what they are | 55_hud_sector1_start, 57, 65 | all 6 | blue bar with "III" icon and "1", pink bar with "I" icon and "1", orange bar with rocket icon and "1" |
| 2 | The fire wheel letters and levels | 55, 60, 61; tall-he 06_hud | Ethan, Ruby, Yael, Meilin, Aaliyah | "P L1", "M L1", "B L1"; in Hebrew "פ", "ט", "ק" with "6ר", "2ר", "3ר" |
| 3 | The empty grid box bottom right looks like nothing, or like a broken screen | 55, 57, 64 | Ethan, Ruby, Yael, Meilin, Aaliyah | empty rectangle with a 3x3 grid and one dot |
| 4 | Coloured round pickups with no names | 57_hud_midfight_pickups, 58 | Ethan, Ruby, Yael, Meilin | cyan lightning disc, pink lightning disc, gold star coin, orange bar disc, green plus disc |
| 5 | The small "+" ring next to TORP and the small "P" ring next to the ship | 56, 57, 58 | Ethan, Ruby, Yael, Lucas | "+" circle, "P" circle, orange squares beside the ship |
| 6 | "Not ranked: this run started offline." after a whole run | 104_start_after_game_over, 110_start_after_victory | Lucas, Ethan, Aaliyah | "Not ranked: this run started offline." |
| 7 | Combo words land on top of the money and hearts | 58_hud_combo_callout, 59 | Ruby, Yael, Ethan | "x5 ON FIRE!" and "x3 BOOM!" over "$0" and the hearts |
| 8 | Shop is a wall of small text and fractions | 72_shop_top, 74, 75 | Ruby, Yael, Meilin, Ethan | "STRONGER SHIELD [LVL 1/6]", "PHASER POWER UP [LVL 3/30]", "THRUSTER UPGRADE (TIER 0/3)", "ENERGY CELL (0/8)", "+40% weapon energy and +15% faster recharge. Up to 8 cells." |
| 9 | Thin square font makes A look like R, O look like D or 0 | 04_start_first_launch, 13, 25 | Ruby, Yael, Ethan | "LEADERBOARD" reads "LERDERBORRD", "CO-OP" reads "CD-DP", "$0" reads "$Ø" |
| 10 | Intro story: four dark slides of grown-up words before any play (boredom) | 51 to 54 | Yael, Meilin, Ethan, Lucas | "Earth orbit. 03:47 UTC.", "Forty years of silence.", "A signal from a dead colony." |
| 11 | Hull repair button says "100%" instead of a price or "FULL", looks broken | 72_shop_top, 73 | Ethan, Ruby, Aaliyah | "100%" |
| 12 | Cannot-afford items lose the word BUY and just show a grey price | 76_shop_cannot_afford | Ethan, Yael, Ruby | "$485", "$610", "$395" with no BUY |
| 13 | Debug text on the pause screen | 66_pause_menu; tall-he 11, tall-ja 11 | Lucas, Aaliyah, Ethan | "phys ok stalls 0 ticks 60/s ship 1/1" |
| 14 | Settings rows nobody understands | 09_settings, 10 | Ethan, Ruby, Yael, Meilin | "WEAPONS LEFT · STICK RIGHT", "JOYSTICK OFF (DRAG ONLY)", "PLAY STATS ON", "ID 3c97cb93" |
| 15 | Key art is a frog king in a robe on gold coins, not a spaceship | 04, 80, 105 | Aaliyah, Meilin, Ethan | "$" belt buckle, money stacks |
| 16 | Name prompt rules are tiny and mention an underscore | 05 to 08 | Ruby, Yael, Ethan | "3-16 letters, numbers or _", "Letters, numbers and _ only." |
| 17 | Tablet: TORP button sits on top of the ship and the wheel | compare_hud (tablet) | Ethan | red "TORP x1" circle over the ship bubble and the "P" wedge |
| 18 | Boss and alert labels are tiny next to the big art | 83, 85, 86, 89 | Ruby, Yael, Meilin | "HORNET QUEEN", "ESCORTS INCOMING!", "ENRAGED!", "IRON TORTOISE · SHELL 3" |
| 19 | Dark, scary story and red alert screens (put-off, not boredom) | 91, 93, 95 to 97, 99, 106 | Meilin, Yael | "It's awake.", "before her ship cracks apart", "SHIP DESTROYED" in red |
| 20 | Leaderboard column "S24" and an unexplained "Tap a name to report it." | 16_leaderboard_populated | Ethan, Ruby, Meilin | "S24", "S22", "Tap a name to report it." |
| 21 | Co-op: almost every co-op path ends on a red error | 26, 27, 28, 31, 32, 39 to 46 | Lucas, Aaliyah (boredom / give-up) | "Could not reach the co-op service. Check your connection." |
| 22 | Hebrew HUD and game over show the word for score with a tiny number, and the level marks look reversed | tall-he 06, 12 | Yael | "ניקוד 1", "שיא חדש! 5", "6ר" |

---

## 3. Findings (ranked)

Harm is judged from the kids' reactions. "Display-only" = text, layout, art or labels only, no change to rules, money, score or saves.

| # | Finding | Screen / frame | Evidence | Harm | Concrete fix | Size | Display-only? | Risk to saves or revenue |
|---|---|---|---|---|---|---|---|---|
| 1 | The three left-side bars are unreadable for every kid | 55, 57, 65 | All six could not say what the bars or the tiny "1" under each mean; Ruby thought they were "loading bars", Yael ignored them | High: kids never learn they have weapon energy, so beam and missile run dry with no idea why | Make each bar the same colour as its wheel wedge and put the wedge letter on top; show a one-time arrow label "ENERGY" the first time a bar drops below half | quick | yes | none |
| 2 | Fire wheel letters P / M / B and "L1" mean nothing to a new kid, and in Hebrew the level text looks broken | 55, 60, 61; tall-he 06 | Ethan: "P is for pause?"; Meilin: Latin letters only; Yael read "6ר" as nonsense | High: the main weapon choice is invisible | Replace letters with small weapon pictures (same pictures as the shop: phaser, beam, missile); show the level as a number of pips, or as "Lv 1" in a direction-neutral form; first-time hint "slide to change gun" | medium | yes | none |
| 3 | The bottom-right grid box looks empty or broken | 55, 57, 64 | Five kids could not tell it was a stick or map; Ethan: "is it a map? it has nothing on it" | Medium: wasted thumb space, and a kid who touches it by accident gets an odd steering mode | Draw a thumb icon or a ship icon in the box and a soft pulse the first time; or hide it until the kid turns it on | quick | yes | none |
| 4 | Pickups have no names | 57, 58 | Four kids could not tell health from power from torpedo; only the green plus was guessed (health) | Medium: kids do not chase the right drops | First time each kind is picked up, show its name in big text on the ship ("+ HEALTH", "TORPEDO +1", "BEAM ENERGY"); "POWER UP!" (59) is already there but tiny | quick | yes | none |
| 5 | "+" ring, "P" ring and orange squares next to the ship are unexplained | 56, 57, 58 | Four kids asked; Lucas guessed the "P" ring means "phaser selected" | Medium | Remove the "P" ring (the wheel already shows it) or swap it for the weapon picture; label the "+" ring the first time it appears | quick | yes | none |
| 6 | "Not ranked: this run started offline." after a full run, even a victory | 104, 110 | Lucas: "So I won and it doesn't count? Delete." Ethan felt tricked | High for competitive kids (d score 5 for Lucas) | Say what will happen and what to do, in kid words: "Your score is saved on this phone. Play online to get on the board." Never show this on a VICTORY card as the first line | quick (text) | yes | none to saves; possible retention gain |
| 7 | Combo callouts cover the money and hearts | 58, 59 | "x5 ON FIRE!" and "x3 BOOM!" sit right on "$0" and the hearts | Medium: kids lose their health read at the busiest moment | Spawn callouts mid-screen or under the score, never in the top-left HUD block | quick | yes | none |
| 8 | Shop text is dense, small and full of fractions | 72 to 77 | Ruby gave up reading; Yael read prices only; Meilin read only pictures | Medium: kids buy at random | Bigger name line, one short line of description, level as pips not "LVL 3/30"; drop "(TIER 0/3)" style brackets; put the price inside a clearly green BUY button | medium | yes | low (purchase flow untouched if only labels change) |
| 9 | Thin square display font: A looks like R, O like D, slashed zero looks like Ø | 04, 13, 25, 55 | Ruby and Yael misread "LEADERBOARD", "CO-OP" and "$0" | High for dyslexic and young readers | Use the rounder font already used in body text (game over / victory buttons) for every button and every number; keep the square font only for big titles | medium | yes | none |
| 10 | Pause screen shows debug text | 66; tall-he 11; tall-ja 11 | "phys ok stalls 0 ticks 60/s ship 1/1" | Low for kids, high for store reviewers and for looking finished | Hide in release builds | quick | yes | none |
| 11 | Intro is four slides of grown-up story before the first shot | 51 to 54 | Yael and Meilin bored; Ethan skipped at slide 2; "UTC" and "dead colony" not understood | Medium: first-session drop risk | Keep SKIP big; cut to two slides with short words, or play the intro after sector 1 | medium | yes (text/order) | none |
| 12 | Hull repair shows "100%" as if it were a button | 72, 73 | Three kids thought the shop was broken or that repair was free | Low | Show "FULL" with a tick, greyed, until damaged | quick | yes | none |
| 13 | Cannot-afford items drop the word BUY | 76 | Kids could not tell if it was sold out, bought, or locked | Low | Keep "BUY" and dim the button; add "need $X more" | quick | yes | none (no price change) |
| 14 | Settings rows read like grown-up options | 09, 10 | "WEAPONS LEFT · STICK RIGHT", "PLAY STATS ON", "ID 3c97cb93" | Low (most kids never open it) but Yael's brother's phone settings got toggled | Pictures next to each row (hand on left / right, vibration icon); move the ID to a smaller "about" line | quick | yes | none |
| 15 | Start-screen key art is a robed frog king on money, not a spaceship | 04, 80, 105 | Aaliyah: "Why is it a turtle in a cape? Is this a casino game?"; Meilin: "money game" | Medium for first impression and store screenshots | Show the player ship (the cute blue one in the bubble) on the title art, or the shop merchant; less money | large (art) | yes | possible revenue effect via store conversion, both ways; test before changing store art |
| 16 | Name prompt rules are tiny, mention "_" | 05 to 08 | Ruby could not read the rule line; Yael tapped LATER | Low (LATER is there) | Bigger line, say "3 to 16 letters or numbers" and drop the underscore from the sentence | quick | yes | none |
| 17 | Tablet layout: TORP button overlaps the ship bubble and the wheel; on the small phone TORP overlaps the "+" ring | compare_hud (tablet, small) | Ethan on iPad | Medium for iPad kids: mis-taps fire torpedoes | Re-anchor TORP for wide screens so it never covers the ship start position or the wheel | medium | yes (layout) | none |
| 18 | Boss and alert labels too small next to huge art | 83 to 89 | "HORNET QUEEN", "ENRAGED!", "ESCORTS INCOMING!" missed by three kids; "RED ALERT METEOR FIELD AHEAD" (91) was read by everyone because it is big | Low to medium | Match the RED ALERT banner size and style for boss names and phase words | quick | yes | none |
| 19 | Dark story art and red full-screen alerts put off the youngest and the cute-game kid | 91, 93, 95 to 97, 99, 106 | Meilin closed the game at the act story; Yael said the red screen "is angry" | Medium for the 7 to 9 age group | Keep alerts but soften the full-screen red; for story, shorter lines and one brighter picture per act | medium | yes | none |
| 20 | Leaderboard "S24" column and report hint unexplained | 16 | Ethan read "S24" as money | Low | Header row: "NAME · SCORE · SECTOR" | quick | yes | none |
| 21 | Co-op screens are mostly errors when offline | 26 to 46 | Lucas and Aaliyah gave up after two red screens | Medium (co-op is the "show a friend" hook) | One friendly offline screen with a picture: "Co-op needs internet. Try again when you're online." with a single BACK | quick | yes | none |
| 22 | Game over and pause use a different, flatter button style from the rest of the menus | 66, 103 | Aaliyah: "looks like a different game" | Low | Reuse the glowing menu button style | quick | yes | none |
| 23 | Money number has no thousands commas on the HUD and in the shop, but has them on the leaderboard | 71, 72 vs 16 | "$18450" vs "1,284,500"; Ethan read $18450 as "one eight four five zero" | Low | Format all money the same way, with separators | quick | yes | none |

---

## 4. Each kid's walk-through

### Ethan, 8, USA (iPad; strong reader; Mario Kart and Pokemon, new to phone games)

- **Boot (01 to 03):** "A purple fluffy monster! Cute. SHIMONSTER, that's the name? Then SKYBREAKER and a loading line. What's DEEP SPACE CALL SIGN?"
- **Start (04, tablet_1):** "This is the menu. I tap NEW GAME because it's green. CONTINUE is grey so I can't. Why is there a frog king with money? Is the frog the bad guy?" On the iPad the buttons are big, good.
- **Name prompt (05 to 08):** "WELCOME, PILOT! I type ETHAN. ... it says No connection. Try again later. I tap LATER."
- **Settings (09, 10):** Opens it because it is there. "WEAPONS LEFT STICK RIGHT, what stick? JOYSTICK ON, what joystick? PLAY STATS ON? ID 3c97cb93, is that my password?" Taps BACK.
- **Leaderboard (13 to 16):** "Leaderboard unavailable. OK. In the one with names, S24 is money? Because there's $ everywhere."
- **Intro (51 to 54):** "03:47 UTC, what's UTC? A dead colony, cool but spooky." Taps SKIP on slide 2.
- **First HUD (55):** "SCORE 0, BEST 0, $0 and 3 hearts, those I get. The three lines on the side, no idea. P L1, M L1, B L1? TORP x1 is a torpedo, I think. What's the box in the corner? It's empty."
- **Fight (56 to 64):** "I move with my finger and it shoots by itself, awesome. The circles falling, the green plus is health like in Mario Kart? The others I don't know. x5 ON FIRE! cool. When I held the green part the beam was HUGE. BOOM TAP! I tapped and the whole screen went yellow, best part."
- **iPad layout (compare_hud tablet):** "The TORP circle is on top of my ship. I keep hitting it."
- **Pause (66):** "RESUME. Why are there tiny letters at the bottom, phys ok stalls?"
- **Warp, shop (68 to 77):** "WARPING TO SECTOR 2. The SHOP has a lizard guy talking. Hull repair says 100%... so it's broken? $18450 is a lot of money. LVL 3/30, I have to buy 27 more?" Buys Stronger Shield. "When I had $35 everything turned grey with no BUY, did I get them already?"
- **Boss (83 to 89):** "A BOSS! BEAM +2! HOLD IT ON THE BOSS, OK I will. The boss blew up into a giant sun." 
- **Death, game over (99 to 105):** "SHIP DESTROYED, 2 LIVES REMAINING, OK. GAME OVER, NEW BEST! You keep $2125 half your funds, that's nice. Then RUN OVER, Not ranked, this run started offline. What did I do wrong?"
- **Victory (109, 110):** "VICTORY! TIME 1:14, DEATHS 2, VETERAN BONUS. Then it says Not ranked again."
- **Confused most:** 55, the side bars and P/M/B. **Bored:** intro slide 2. **Liked best:** torpedo blast (63). **To a friend:** "There's a space game where a torpedo makes the whole screen explode. Get it on your iPad."
- **Slow / noisy / in the way:** "The TORP button on my ship. The name thing at the start. The story."

### Aaliyah, 12, USA (Among Us, rhythm games; style and characters; deletes fast)

- **Boot:** "Cute monster logo, very not space. OK."
- **Start (04):** "The title art is... a turtle in a royal cape sitting on cash? It looks like a slots game. The buttons are nice neon though. Five buttons and a greyed one is a lot." Taps NEW GAME.
- **Name prompt:** Types a name, gets No connection, taps LATER. "Fine."
- **Settings:** "Clean. PLAY STATS, no account no ads, OK, good to know."
- **Co-op (25 to 46):** Tries PLAY WITH A FRIEND: "Could not reach the co-op service." Tries PLAY NOW: same. "Two red screens. I'm not trying a third." The room code with QR (34) "looks legit though, I'd send that to my friend."
- **Intro (51 to 54):** "Pretty pictures, very movie. A bit slow."
- **HUD (55 to 65):** "My ship in a bubble is cute. The pink and blue ring thing is pretty. The bars on the left are ugly and I don't know what they do. P M B, I figured out they're guns because the colours changed when I held them."
- **Pause (66):** "Debug text, phys ok stalls 0. That's sloppy." Game over buttons (103) "look like a different, cheaper game."
- **Shop (72 to 77):** "THE LIZARD GUY! Best character. He talks: 'Two for two, keep them coming!' I want him on the title screen, not the turtle." Understands LVL, MAXED.
- **Boss (83 to 89):** "Boss designs are cool. HORNET QUEEN text is tiny under the bar."
- **Story (95 to 97, 106 to 108):** "The pirates aren't attacking. They're running. OK that's a good line. It's awake, creepy, I like it."
- **Confused most:** the left bars (55). **Bored:** the co-op error loop. **Liked best:** shop merchant (72). **To a friend:** "It's a fine shooter, the lizard shopkeeper is funny, but co-op didn't work." Would not show it yet (d 4).
- **Slow / noisy / in the way:** "Co-op errors. The money-turtle title. The tiny grey text everywhere."

### Ruby, 10, UK (dyslexic; dense or thin text is hard; Stumble Guys with friends)

- **Boot:** "Monster! Then SKYBREAKER. Loading, the small yellow words I can't read."
- **Start (04):** "The button letters are skinny and squarey. LEADERBOARD looks like LER-DER-BORRD. CO-OP looks like CD-DP. The green one says NEW GAME, I know green is go."
- **Name prompt (05):** "The writing is tiny and grey, two lines. I just tap the green one. It says red tiny words. I tap the other one." (LATER.)
- **Settings (09):** "Too many yellow boxes with words. Back."
- **Intro (51 to 54):** "The big white words are OK to read, nice and big. Forty years of silence. I get it, a bit."
- **HUD (55):** "Sector 1: First Contact is big, good. SCORE 0, BEST 0 is OK. $0 looks like $ and a zero with a line, is it 0 or O? The left side lines have tiny numbers I can't see."
- **Fight (57, 58):** "Lots of circles. x5 ON FIRE! went over my hearts and I couldn't see my hearts." 
- **Pickup popup (59):** "POWER UP! is tiny, I missed it."
- **Shop (72):** "Big pictures, good. Under them too many small words. STRONGER SHIELD (LVL 1/6) then a smaller line then a button. I just bought the shield picture because it looks strong." On 74: "ENERGY CELL (0/8) +40% weapon energy and +15% faster... no."
- **RED ALERT (91):** "METEOR FIELD AHEAD, that I can read, it's big and in a red box."
- **Boss (85, 86):** "ESCORTS INCOMING and ENRAGED are small yellow, I didn't read them."
- **Game over (103):** "GAME OVER in big red, PLAY AGAIN green, that's easy. Those buttons are easier than the start ones, the letters are rounder."
- **Confused most:** the start-screen font (04) and the shop small text (72). **Bored:** the shop reading. **Liked best:** the beam (60), "a big laser". **To a friend:** "Can we play it together? There's a co-op." (She would try co-op with friends; the errors stop her.)
- **Slow / noisy / in the way:** "The squarey letters. Words on top of my hearts. Too much small reading in the shop."

### Lucas, 13, Brazil (good English; competitive; shooters and speedruns; wants ranks)

- **Start (04):** "24 SECTORS, ONE SHIP, BREAK THE SKY. OK, clear goal: 24 levels. Where's my rank? No best score yet, fine." Goes to LEADERBOARD first.
- **Leaderboard (13 to 23):** "Unavailable. Loading. In the populated one, ALL TIME, YOU: #4 412,300, S15 must be sector 15. Good. CHALLENGE CODE, same waves, beat their score, that's a really good feature."
- **Settings:** "WEAPONS LEFT STICK RIGHT, I can swap, nice. Joystick off for drag only, I'll use drag."
- **Co-op:** "Errors, offline. Whatever."
- **Intro:** Skips at once. "SKIP >> is in the corner, good."
- **HUD (55 to 64):** "Score, best, money, lives. Left bars are energy per weapon, I think, colours match the wheel. Wheel: P phaser, B beam, M missile, L1 is level. TORP x1 ammo. The '+' ring I don't know. The minimap box, it's a joystick I guess."
- **Pause (66):** "phys ok stalls 0 ticks 60/s. Ha, debug info. Shouldn't be there."
- **Shop (72 to 77):** "LVL 3/30, prices, MAXED, clear. The money has no comma, $18450. I'd buy beam first."
- **Boss (83 to 89):** "Health bar, phase 2, ENRAGED, shell plates. Good boss design. Text is small."
- **Game over (103, 104):** "NEW BEST, sector reached, half money kept. Then RUN OVER: Not ranked: this run started offline. So the whole run is wasted for the leaderboard? That's the worst moment."
- **Victory (109):** "TIME 1:14, DEATHS 2, that's speedrun stuff, I love that. VETERAN BONUS $2000, cool. Then Not ranked again. Annoying."
- **Confused most:** the "+" ring and the empty grid box. **Bored:** intro, co-op errors. **Liked best:** the victory card with TIME and DEATHS, and challenge codes. **To a friend:** "Beat my code." Only if ranking works (d 5).
- **Slow / noisy / in the way:** "Offline means not ranked. Debug text. The countdown 3, 2, 1, GO after the shop is fine actually."

### Yael, 7, Israel (simple Hebrew only; taps everything; brother's phone)

Hebrew sheets tall-he_1 and tall-he_2 for the 13 translated screens; everything else is seen as pictures only.

- **Boot:** "מפלצת סגולה! חמודה!" (A purple monster! Cute!)
- **Start (tall-he 01):** "משחק חדש, I can read that, new game. שיתופי, what? יציאה, exit. The frog with money." Taps everything: opens הגדרות (settings) first.
- **Settings (tall-he 02):** "Too many words, נשק משמאל ג'ויסטיק מימין, I can't read it." Taps every row; vibration goes off, joystick goes off. Taps BACK (חזרה).
- **Language list (tall-he 03):** Taps a yellow box by chance, everything changes to English. Taps until she finds עברית near the bottom.
- **Intro (51 to 54):** No Hebrew capture of the intro in this set; the English words mean nothing to her. "Pictures of space. Boring. I tap and tap." Finds SKIP by tapping the corner.
- **HUD (tall-he 06):** "גזרה 2: קן הצרעות, I read גזרה, what is גזרה? קן is a nest. ניקוד 1, I know ניקוד from school. The letters on the circle, פ, ט, ק, what are they? Under them it says 6ר, backwards?" Hearts she gets. The left bars she ignores.
- **Fight (56 to 64):** "I move my finger and it shoots! I tap the red circle, BOOM! The screen is yellow!" Taps the grid box, the ship moves in a strange way. Taps the pause button by accident.
- **Combo (58):** "Words on top of my hearts."
- **Shop (tall-he 08, 09):** "The lizard! קנה, buy, I know that. I tap קנה on everything." Doesn't read item names.
- **Red alert (91, 93):** "Red! It's angry. Scary a little."
- **Game over (tall-he 12):** "המשחק נגמר, the game ended. שחק שוב, play again, green. Tap!" The "שיא חדש! 5" she reads as "new record 5". 
- **Confused most:** the wheel letters and 6ר (tall-he 06). **Bored:** the intro. **Liked best:** the torpedo boom (63). **To a friend:** "יש משחק שאתה יורה ויש לטאה בחנות" (There's a game where you shoot and there's a lizard in the shop.)
- **Slow / noisy / in the way:** "The talking pictures at the start. The words on my hearts. The settings changed and my brother got angry."

### Meilin, 9, China (reads Chinese; almost no English; cute collecting games; dislikes dark scary art)

No Chinese capture exists; the Japanese sheet (tall-ja_1) stands in for the 13 translated screens. All other frames are seen in English.

- **Boot (01, 02):** "好可爱的紫色小怪兽!" (What a cute purple monster!) "This is my kind of game."
- **Start (04):** "Oh. It's a dark frog king on piles of money. Not cute. Is it about money?" On a Chinese phone the buttons would show Chinese (ja stand-in shows the layout works). Taps the green one.
- **Name prompt (05):** All English. "I don't know what to type." Taps the other button.
- **Language (11, 12):** Finds 简体中文 in the list easily. "Good."
- **Intro (51 to 54):** "Dark, big dish, scary sound wave, a dark ship. Not for me." English text she can't read.
- **HUD (55, ja 06):** "P, M, B are English letters, I don't know them. 鱼雷 x3 (ja label) I understand. The ship in the bubble is cute! The left bars, no idea."
- **Fight (57, 58):** "The round shiny things are like collectibles! I want to collect them. But what are they? The star one is nice."
- **Shop (72, ja 08):** "The lizard is OK, a little ugly. The pictures of items are cool, like cards. Numbers with / I don't understand (LV 3/30)."
- **Red alert and story (91, 93, 95 to 97, 99):** "Everything red. A ship cracking apart. It's awake. Scary. I want to stop."
- **Game over (ja 12):** "ゲームオーバー... the red word is big, I understand it's over."
- **Confused most:** HUD letters and the bars (55). **Bored:** the dark intro. **Liked best:** the cute boot monster and the shiny pickups (01, 57). **To a friend:** "开头的小怪兽很可爱, 但是游戏有点吓人." (The monster at the start is cute, but the game is a bit scary.) Would not show it (d 3).
- **Slow / noisy / in the way:** "The dark story pictures. English words. The red screen."

---

## Notes on method and limits

- Still frames only: no sound, motion, haptics, difficulty feel or real touch. Several "exciting" reactions (torpedo blast, beam) are from a single frame and may differ in motion.
- Persona reactions are simulated; real kids will disagree with each other more and in different places.
- Chinese text was not captured, so Meilin's view of translated screens is an estimate from the Japanese capture.
- The Hebrew intro, story and shop-scroll screens beyond the 13 translated frames were not captured; Yael's reactions there are to pictures only.
