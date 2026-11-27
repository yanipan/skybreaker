# FTUE audit: hero's journey (first session)

Scope: launch through the first game over. Evidence is the three touch runs in `docs/quality/baseline/walkthrough/TIMELINE.md` (27/11/2026) plus the named scripts. Kids about 8 to 13, and casual players. Free, no ads, no purchases. Store-only behavior (pilot-name prompt, safe area, audio) was not in these runs.

## 1. Ranked findings

| # | Finding | Moment (s) | Evidence | Harm to a new kid | Concrete fix | Size | Display-only? | Gameplay or balance? | Saves or revenue |
|---|---|---|---|---|---|---|---|---|---|
| 1 | The ship shoots only while a second finger holds the fire wheel. Nothing in the session says so. | 36.95 play starts. Naive death 84.63. Game over 162.03. | TIMELINE "Default fire mode is HOLD" and run 1 "the ship never fired". `MobileControls.gd:22-23`. | Run 1: 116.5 s, 3 deaths, 21 ram kills, score 326, still in sector 1. The kid can think the game is broken and leave. | One-time strip until the first shot: "Drag to fly. Hold the wheel to shoot." Pulse the wheel. | quick | yes | no | One seen-flag in the current save. No revenue. |
| 2 | Story plays for 27.1 s before the ship can move, after splash and menu. | 9.86 to 36.95. | TIMELINE intro rows (one tap, NEW GAME). `CutsceneData.gd:77-81` (four beats). Narration stretches them (TIMELINE line 9). | The reason to care arrives as four captions. SKIP is easy to miss. After it, the kid still has no verb. | Two captions, a bigger SKIP, and the mission line already on the start screen (section 3). | medium | yes | no | None. |
| 3 | The only control sentence in the whole session is on the first boss. | 638.34. | TIMELINE run 3: "BEAM +2! HOLD IT ON THE BOSS". Lines 33-34: no earlier control words. Sector 4 is the first boss (`Levels.gd:88-93`). | Teaching shows up in a panic, about a beam, while the recorded players were holding P. | Keep the +2 where it is. Move plain "hold to shoot" words to the first second of play (finding 1). | quick | yes | no, if the gift stays put | None. |
| 4 | The mentor is a random shop, late, and one bad tap closes it. | Absent in runs 1 and 2. Run 3: shop on screen 413.14, open 424.18, mis-tap 566.05. | `Starbase.gd:7` (random, every few stages) and `:58-62`. TIMELINE run 2 "No starbase". Run 3: BUY hit LEAVE, funds stayed $144. | No friend for the first minutes. The line "You and I, we are going to be great friends." can be skipped. A scroll tap throws the kid back into the fight. | First visit: point at one item. "Leave without buying?" Spawn rate unchanged. | medium | yes | no | None. A guaranteed shop would change the economy (section 3, owner). |
| 5 | First tappable screen has a dead CONTINUE and several side doors. | 5.85. | TIMELINE start row (CONTINUE greyed). `StartScreen.gd:227-234`, `:259-268`. | A tap on CONTINUE does nothing. Leaderboard and Settings compete with NEW GAME before the kid has flown. | Hide CONTINUE until `GameState.has_active_run`. | quick | yes | no | None. Same flag, just not drawn. |
| 6 | A release build asks for a pilot name on that screen. These runs did not show it. | Would sit on the start screen, about 6 s. | `StartScreen.gd:279-283`. TIMELINE line 11 and "Not verified". | A name form before the first flight. LATER exists, so it is not a hard lock. | Ask after the first game over. Owner call (leaderboard identity). | quick | yes | no | Leaderboard name only. No revenue. |
| 7 | The first ending disagrees with itself. | 675.63 and 678.83. | TIMELINE lines 109-121. Card "NEW BEST!  2127". Menu "SCORE  2,075". Enemies keep moving behind the card. | The "you fell, come back" beat is hard to trust. Two scores for one run. | One score on both cards. Freeze the world behind the card. | quick | yes | no | Low: confirm which number is stored before relabeling. No revenue. |
| 8 | Splash skip is invisible, and the title card ignores taps. | 1.98 to 5.85. | TIMELINE splash rows. `Boot.gd:347-356` skips the splash only. `Boot.gd:50` holds the title. | About 6 s of brand. A tap during the title does nothing. Small next to finding 1. | Paint "TAP TO SKIP" and honor it through the title hold. | quick | yes | no | None. |

## 2. Hero's journey: what the game does

**Framing.** Boot shows the Shimonster mascot, then "SKYBREAKER" and "DEEP SPACE CALL SIGN" (`Boot.gd:139-161`). The start screen promises "24 SECTORS · ONE SHIP · BREAK THE SKY" (`StartScreen.gd:178`). There is no designed first arc. The naive arc on record is splash, menu, lore, three deaths, game over.

**Call to adventure.** At 9.86 the intro says a dead colony has been silent for forty years, the word is SKYBREAKER, and "You're the only pilot close enough. Launch." (`CutsceneData.gd:78-81`). That is a real call, in the second person. It finishes at 36.95, 27.1 s after NEW GAME, with one tap available (SKIP).

**Meeting the mentor.** No mentor in that opening. The first instructional sentence a survivor sees is the starred "SHOP, TOUCH TO ENTER" label, and only if a starbase rolls (`Starbase.gd:7`, `:62`). Run 2 never got one. Run 3 got it at game 85.3 s, then a 12-item shop. The shopkeeper speaks at the first purchase (426.79). The boss line at 638 s is a text box during the fight.

**Crossing the threshold.** At 36.95 the kid can drag the ship. The wheel is on screen (P / B / M, TORP) and fires only while held (`MobileControls.gd:22-23`). Run 1 never found that. Ram kills still pay "+10" and drop money, so the wrong verb is rewarded. Run 2, holding the wheel, cleared sector 1 at game 60 s. Sector 1 is grunts only, waves of 1 to 3, every 4.5 s, for 60 s, no boss (`Levels.gd:64-69`). The level is fair after the verb is known. First enemy at game 3.4 s, first damage at game 8.2 s if the kid only drags.

**Tests.** Sectors 2 to 3 add one new enemy family at a time (`Levels.gd:72-86`). Sector 3 warns "METEOR FIELD AHEAD" (run 3, game 159.2). The shop, torpedo, and three weapons are all present with no lesson.

**Ordeal.** Sector 4, "Carpet Run", is the first boss (`Levels.gd:88-93`). Run 3 meets "HORNET QUEEN" at game 286.3 s and dies twice more.

**Return.** Every run ended in game over, not a quit. The card keeps half the money and offers PLAY AGAIN. PLAY AGAIN skips the intro (run 2 starts at 165.15). The menu then shows a last-run card (`StartScreen.gd:277-278`).

**Needs.** Autonomy: the ship moves at 37 s; shooting depends on inventing a second finger. Competence: the naive run fails the verb; the same sector is clearable in 60 s once the wheel is held. Relatedness: the captions say "you"; the mascot is the publisher; the first person who talks to the kid is the shopkeeper, after a long flight.

**Where kids drop.** Highest: game over in sector 1 with zero shots (t=162). Next: the 27 s intro if they wanted to fly immediately. Next, for kids who survive: the shop mis-tap (t=566). Store builds add the name prompt in front of all of this.

**Patterns present.** Lore before the verb. Threshold humiliation (run 1). Mentor as a late text box. The wheel shows three weapons and a torpedo on minute one (overload of buttons, not of enemy types). Pre-play friction is moderate: about 37 s, no account in the recorded build.

## 3. Proposed first 90 seconds

No change to damage, lives, HOLD fire, spawn tables, shop prices, or the boss gift. The coach never pauses the clock, so sector 1 is still 60 s of the same grunts. Assumes the kid taps NEW GAME and does not skip.

| t | On screen |
|---|---|
| 0.0 | Splash, same mascot. New words: "TAP TO SKIP". |
| 2.0 | Title card: "SKYBREAKER", "DEEP SPACE CALL SIGN". A tap skips it too. |
| 3.2 | Start screen. CONTINUE is hidden. Tagline stays. One line under it: "A dead colony is calling. You are the only pilot close enough." |
| 4.5 | Kid taps NEW GAME. Menu slide stays 0.55 s. |
| 5.1 | One still: "Earth orbit. A signal from a dead colony. One word: SKYBREAKER." Big SKIP. |
| 8.0 | Launch still: "You're the only pilot close enough. Launch." |
| 11.0 | Play. Banner "Sector 1: First Contact". Strip, not a pause: "Drag to fly. Hold the wheel to shoot." Wheel pulses. |
| 14.4 | First grunt, same 3.4 s into the level as today. Strip still up. |
| 16.0 | If no shot yet, the strip changes to "Second finger on the wheel. Hold it." |
| 19.0 | Strip hides on the first shot. If there is still no shot, it stays for this life and once more after "2 LIVES REMAINING". |
| 19 to 71 | Sector 1 with no more words, if they are shooting. Same 60 s table. |
| 71 | "WARPING TO SECTOR 2", then "Sector 2: Hornet's Nest", if they cleared it. |
| 90 | Still early sector 2. No shop lesson in this window (today's first shop was game 85 s, about t=96 on this clock). |

If they never shoot, t=90 is about game 79 s: in today's run 1 that is between death 1 and death 2, and the strip is still on screen.

### Owner decisions (these would change play, balance, or identity)

1. AUTO fire as the default, or until the first manual shot. Changes the verb and how hard sector 1 feels.
2. No damage until the first shot, or one extra life on the first session.
3. Always spawn a starbase in sector 2 and give the first weapon. Today the shop is random (`Starbase.gd:7`) and the cheap buy on record was hull repair at $80.
4. Pilot name: keep it at first launch, move it to after game over, or drop it.
5. Play the intro on every NEW GAME (`StartScreen.gd:447-451`) or only the first time.
6. Keep, move, or change the boss "BEAM +2". The amount is balance. The words can move without this decision (finding 3).
