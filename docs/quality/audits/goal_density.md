# Goal density and immediacy audit (Skybreaker solo)

Target: one portrait run for a kid about 8 or a casual player. Free, no ads, no purchases, so revenue risk below is none. Sessions are mixed: each sector timer is 60s to 120s (Levels.gd entries). Sum of the 24 `duration` fields is 2250s (37.5 min) before deaths, the 1.6s warp, the 1.4s fly-in, cutscenes, and the shop. PLAN_1_1.md line 3 records one full clear in about 50 min. A 2-minute pocket fits sector 1 (60.0s). It does not fit a late sector (120.0s) plus a death, because death reloads that whole sector (Main.gd:1539-1542).

## What each moment shows

Menu, no run: short = NEW GAME (StartScreen.gd:223). Long = tagline "%d SECTORS · ONE SHIP · BREAK THE SKY" (178, MAX_LEVEL 24) and LEADERBOARD (260). Medium = none. Footer BEST only if high_score > 0 (286-288). Next want: start.
Menu, run saved: CONTINUE is enabled (227-231) but the label is only "CONTINUE". No sector, lives, or money. Next want is remembered, not shown.
First 60s: sector 1 name for 3.0s (Main.gd:783-794; Levels.gd:64-69, duration 60.0, no boss), then HUD only. New Game forces the intro again (StartScreen.gd:447-451). Intro length: could not determine.
Mid sector: $N, SCORE, BEST, up to 5 hearts (Main.gd:634-727; STARTING_LIVES 3, MAX_LIVES 5). Survival score +1/s (Main.gd:10). No sector index, no time left. Challenge runs add "BEAT name score" (675-687). Otherwise the next want is "shoot what appears" (inferred from waves, not a label).
Shop: 11 cards, FUNDS, prices, some [LVL n/n]. No next sector. Open timing: could not determine (shop script has no caller in these files). Main.gd:1283 says LEAVE counts the player back in.
After a death (lives left): 2.4s "SHIP DESTROYED" plus "N LIVES REMAINING" (Main.gd:26, 1226-1242), then the same sector reloads. No "try this sector again".
After game over: SCORE, "SECTOR %d REACHED", "YOU KEEP $%d (HALF YOUR FUNDS)", PLAY AGAIN, MAIN MENU (1616-1682). Next want is clear.
After victory: VICTORY, all 24 cleared, score, time, deaths, "VETERAN BONUS: $2000", "HARDER CHALLENGES ARE COMING" (1562-1606, GameState.gd:48). Next campaign is not named.
Second session: CONTINUE if has_active_run, else NEW GAME. last_run card (score, sector, rank, maybe challenge a friend) only if last_run is non-empty (StartScreen.gd:277-278, OnlineUI.gd:350-401). Nothing in these files writes last_run.

Moments with no completion goal on screen: mid sector after the 3s banner; the pause card (PAUSED / RESUME / MAIN MENU / QUIT, Main.gd:1436-1466); the death dwell; the shop header. Score, BEST, money, and hearts can still be on the HUD. Pause has none of those.

## Ranked findings

| # | Finding | Where | Evidence | Harm to a new kid | Concrete fix | Size | Gameplay or balance? | Save or revenue |
|---|---|---|---|---|---|---|---|---|
| 1 | Sector goal is a hidden timer | Mid sector, first 60s | Banner fades after 3.0s (Main.gd:794-821). Stage ends only when bosses are done and mission time reaches duration, except a finale kill (825-837). Sector 24 sets ends_on_boss (Levels.gd:268). Durations 60.0 to 120.0. HUD never prints sector n/24. | Cannot see "almost done". A long sector feels endless. Cannot choose a short session on purpose. | Persistent "SECTOR n/24" plus a time bar (time / duration). Second line "BOSS" when has_boss. Display only. | quick | no | none |
| 2 | CONTINUE hides the destination; NEW GAME wipes with no ask | Menu, second session | CONTINUE text is only CONTINUE, on when has_active_run (StartScreen.gd:227-231). NEW GAME sets level 1, clears carry, saves at once (413-455). No confirm. | Kid cannot tell sector 3 from sector 15. One tap on NEW GAME drops the run. | Button text "CONTINUE SECTOR %d" from GameState.current_level. Confirm when has_active_run. | quick | no | low (confirm only; no save-format change) |
| 3 | Shop is a catalog, not a next step | Shop | 11 items (StarbaseShop.gd:442-453). Title is only "STARBASE SHOP" (308). FUNDS line (695). Repair base 80, exempt from PRICE_SCALE 1.15 (585-605). Shield bases 220, 420, 700, 1000, 1400, cap 6 (609). Sidekick base 1500 (655). Level suffixes (708-723). Broke and maxed are jokes (174-187), not a savings target. | Eleven equal cards. No "buy this before the next sector". A kid scrolls and leaves, or buys at random. | One line: next sector name, and highlight a single affordable card (repair if hurt, else the cheapest shield or weapon). Do not change prices. | medium | no | none |
| 4 | Death does not say what happens next | After a death | 2.4s labels, then reload (Main.gd:1226-1242, 1539-1542). stash_respawn keeps weapon levels and refills HP and shields (GameState.gd:263-269). An older comment still says half gear (139-141). The screen says neither. | "SHIP DESTROYED" reads like the run ended. The restart, with upgrades kept, is a surprise. | Subtitle: "SAME SECTOR. UPGRADES STAY. N LIVES LEFT." Do not mention a gear cut. The live function does not cut weapons. | quick | no | none |
| 5 | Bosses and acts are not a visible ladder | Mid sector, menu | has_boss on sectors 4, 8, 12, 16, 19, 22, 24. Mini-boss at 0.5 on 6, 10, 14, 17, 21, 23 (Levels.gd entries). Banner is only the sector name for 3s. Act titles are comments, not labels. | No "reach the boss at sector 4". The 24-sector tagline is the only campaign goal, and it is on the menu, not in flight. | On the sector banner, add "BOSS SECTOR" or "MINI-BOSS HALFWAY" from those flags. A 24-pip strip on the menu can wait. | quick | no | none |
| 6 | A win names no next campaign | Victory, second session | Card offers $2000 and "HARDER CHALLENGES ARE COMING" (Main.gd:1587-1588). won_once is set (908) and StartScreen never reads it. Tiers, sector select, dailies, and medals are PLAN_1_1.md candidates (lines 25-45), not these screens. | After the best moment, the next want is a vague promise. The menu looks like day one, plus BEST. | Until tiers exist, menu line when won_once: "YOU CLEARED 24. NEXT RUN STARTS WITH $2000. BEAT BEST %d." Do not build the tier mode in this fix. | quick | no | none |
| 7 | Leaving does not say the sector clock resets | Pause, continue, app background | Pause saves a full loadout (Main.gd:1416-1422, GameState.gd:285-290) and shows no sector and no progress. Every Main boot calls reset_mission_stats and a new spawner (Main.gd:125-143). Inferred: the sector timer starts over. EnemySpawner.gd was not read. | A kid who quits at second 50 thinks the place is saved, then replays the whole 60 to 120s. Late sectors do not fit a short sitting, and a death repeats them. | Pause line: "Sector N starts over. Your ship and money are saved." A real mid-sector checkpoint would be large, would change play, and is a medium save risk. Not the recommended fix. | quick | no | none |

## Skill notes

Audit target. Solo campaign plus a light score chase. Not an elder game. FTUE and return play share one menu. Co-op rescue text exists (Main.gd:283, from search) and was not audited as the kid path.

Goal immediacy. Strength: NEW GAME, PLAY AGAIN, game-over sector line, and (only on a challenge) "BEAT name score" are instant. Weakness: the thing that actually ends a sector is invisible after 3 seconds. Returning players must remember the sector. The shop does not pick a priority. First-launch name prompt can cover the menu (StartScreen.gd:279-283, comment says first launch; Online.should_ask_name was not read). LATER exists (OnlineUI.gd:281).

Goal density. In flight the set is small: stay alive (hearts), raise SCORE toward BEST, collect $ (number only). That is sparse, not smog. The shop flips to smog: 11 upgrades, no ranking. Overlap of combat and meta is only the $ label. Weapon meters are spawned (Main.gd:521-529). What they show: could not determine (WeaponMeters.gd not read).

Time horizon.

| Horizon | Examples on screen | Strength | Main issue |
|---|---|---|---|
| Short | One sector (60 to 120s), one shop buy, one life retry | Sector 1 fits a short sitting. Game over offers PLAY AGAIN. | Completion is invisible. Death repeats the whole sector. |
| Mid | Next boss (every few sectors), shop ladders (shield to 6, speed 3 tiers, 8 cells, warhead 3, sidekick once) | Ladders show [LVL n/n] inside the shop. | Boss steps and act names are never on the HUD or the menu. |
| Long | 24 sectors, BEST, leaderboard, friend code | Tagline and BEST are real. Empty board says "Finish a run to take #1!" (OnlineUI.gd:171). | After a win, won_once unlocks nothing on screen. "Challenges are coming" is fog, not a goal. |

Session flexibility. Stop between sectors is safe: warp saves the new level (Main.gd:1055-1061). Stop mid sector keeps the run and the ship, and (inferred) drops the timer. No sector select in these files. A 45-minute sitting can clear the campaign. A 2-minute sitting cannot finish sector 24, and a death makes that worse. Design forces "one full sector" as the unit of progress.

Session closure. Safe: pause, home swipe (Main.gd:1376-1412), game over, and victory all save before the player can lose the app. Game over states the half-funds cost (money/2, Main.gd:1199-1204). Satisfying stop: sector clear ("WARPING TO SECTOR %d", 961) and the victory card. Unmarked: pause never says "you may leave". Warp and death ignore the background snapshot (1389-1390), so a kill in that 1.6s or 2.4s is a hole. How often that hits: could not determine.

Return triggers. Self-owned, not appointment-based. No daily timer in these files (daily is only a plan candidate). Pulls that the screen actually states: sector reached and money kept (game over); $2000 next run (victory); BEST on the HUD and, if > 0, on the menu; rank and "challenge a friend" on the last-run card when that card exists; an unfinished run via CONTINUE, with the target unnamed. Unfinished shop ladders pull only while the shop is open. No obligation loop. The weak return is memory: the menu does not restate the open sector.

Failure patterns. Goal drought on the completion goal during play. No immediate hook on CONTINUE. Goal smog in the shop. Mid-term gap (boss ladder invisible). Long-term fog after a win. Bad fit for fragmented time past the early sectors. Exit is mechanically safe and verbally silent (unsafe feeling, not an unsafe save). Not an obligation loop.

Recommendations.
1. Show sector n/24 and a time bar in flight, plus BOSS on boss sectors (findings 1 and 5).
2. Name the sector on CONTINUE and confirm NEW GAME (finding 2).
3. One recommended shop card and the next sector name (finding 3).
4. Death and pause lines that state the restart and that upgrades stay (findings 4 and 7).
5. One menu line for winners until a real second tier exists (finding 6). Do not ship tiers, dailies, or a checkpoint inside this pass.

Not determined: intro length; who fills last_run; which sectors open the shop; weapon-meter contents; whether SaveSystem restores current_level (Continue implies it does; SaveSystem.gd was not read); boss health bars; coin popups; EnemySpawner timer reset (inferred from a new spawner on every boot).
