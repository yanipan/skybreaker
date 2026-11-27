# Skybreaker peak-end audit

Audience: a new kid (about 8) and a casual arcade player. Solo portrait run. Free, no ads, no purchases. Evidence is only the files named in the task. "Inferred" marks anything the code does not state. Shop contents, death explosion audio, and whether the start screen opens the rank card were not in those files.

## Ranked findings

| # | Finding | Where | Evidence | Harm to a new kid | Concrete fix | Size | Changes gameplay or balance? | Risk to saves or revenue |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Game over's last beat is the money cut, then PLAY AGAIN, with no rank and no next goal. Victory has the same hole. | Game over card. Victory card. | Death with no lives left: `lost = GameState.money / 2`, money reduced by that, `_go_kept` is what remains (Main.gd:1199-1204). Card text is GAME OVER, score or NEW BEST, `SECTOR %d REACHED`, `YOU KEEP $%d (HALF YOUR FUNDS)`, PLAY AGAIN, MAIN MENU (Main.gd:1636-1683). `Online.finish_run(false)` runs at the wipe (Main.gd:1187). PLAY AGAIN calls `begin_run` and `reload_current_scene` (Main.gd:1689-1704) and never opens a rank view. Victory card lists score, time, deaths, veteran bonus, and "HARDER CHALLENGES ARE COMING" (Main.gd:1579-1612). Rank text exists only in `OnlineUI.open_last_run` (OnlineUI.gd:350-379). No call to it in Main.gd. | The ending they will actually hit is "I died and half my coins are gone." Rank, a friend to beat, and the best moment of the run are not on that screen. PLAY AGAIN starts over before any of that can show. | On both cards, under the score, add the rank line already written in OnlineUI.gd:372-379 (or "Sending your score..." / "Offline: score saved..."). Add `BEST COMBO xN` from `Juice.best_combo`. Keep the half-funds line, but under the score, not as the only story. Do not change the 50% rule. | medium | no | none |
| 2 | A death's 2.4s memory is "ship destroyed, whole sector again." Boss mercy is invisible until the boss returns. | Death dwell, then sector reload. | `DEATH_DURATION = 2.4` (Main.gd:26). Subtitle is only `%d LIFE/LIVES REMAINING` or GAME OVER (Main.gd:1241-1245). Then `reload_current_scene` at the same sector (Main.gd:1539-1542). Shake intensity 18 for the whole 2.4s (Main.gd:1222-1224). Time scale floors at 0.25 (Main.gd:1267-1268). Mercy is 0.15 per sector death, cap 0.45 (Boss.gd:313-320), applied to boss HP (Boss.gd:277-278). The only kid-facing line is `BOSS WEAKENED -%d%%` when the boss `_ready` runs (Boss.gd:129-130), life 2.2s. | Dying near a boss feels like the level was stolen. The retry help (up to 45% less boss HP) arrives later, so the wound owns the memory. | If `sector_deaths` will cut the boss, set the death subtitle to the same percent the banner will show (`mercy_cut() * 100`). Do not change 0.15 or 0.45. | quick | no | none |
| 3 | Every sector ends as a whoosh with no tally and no sound call. | Warp, 1.6s, then black reload. | Label is only `WARPING TO SECTOR %d` (Main.gd:961). `_warp_total = 1.6` (Main.gd:61). No AudioManager call in `_begin_warp_transition` or `_update_warp` (Main.gd:941-1036). Pickups magnet in at 700 to 3100 px/s (Main.gd:1011) but coins gained are not printed. Non-finale sectors wait out the mission timer after bosses die (Main.gd:835-837) before this warp. | The ending they see up to 23 times does not say "you cleared it" or what they earned. The boss "DESTROYED!" peak can be buried under leftover timer, then a wordless jump. | Under the warp label, one line: sector just cleared, score, money. No new payout. Leave the timer and the 1.6s alone. | quick | no | none |
| 4 | Quitting from pause, or the app closing on the shop, shows no progress and no reason to come back. | Pause overlay. App background while the shop holds pause. | Pause shows PAUSED, RESUME, MAIN MENU, and QUIT only if `app_can_quit` (Main.gd:1435-1467). No sector, score, or money. MAIN MENU snapshots, `commit_high_score`, `save_run_state`, then StartScreen (Main.gd:1501-1520). It does not call `Online.finish_run`. Comment says `has_active_run` stays true so Continue works (Main.gd:1503-1505). QUIT calls `get_tree().quit()` after the save inside `_open_pause` (Main.gd:1422, 1523-1531). Shop sets `paused = true` and opens StarbaseShop (Starbase.gd:105-116). If the app pauses while the tree is already paused, Main only `_snapshot_and_save` and returns (Main.gd:1397-1400). No overlay. | A kid who leaves remembers a blank pause menu, or the shop vanishing, not "sector N and your coins are saved." Mobile comment calls pause the usual quit (Main.gd:1416-1417). | One line on the pause card: sector, score, money, "saved." Do not write a second save format. Shop UI itself was not readable here. | quick | no | none |
| 5 | The win story can be skipped in one tap, then a silent card. The card also replaces the coin bank and does not say so. | Ending cutscene, then victory card. | Ending beats, sector 24: "It falls. The stars go quiet.", "You turn for home. The signal is gone.", "And then, from deeper out..." at 6.0s (CutsceneData.gd:14-16, 113-117). SKIP dismisses the whole cutscene (Cutscene.gd:383-391) and `end_cutscene_music` runs before `finished` (Cutscene.gd:407-423). Hold before the cutscene is 2.8s (Main.gd:54, 843-857). Card: VICTORY, `ALL %d SECTORS CLEARED`, score, time, deaths, `VETERAN BONUS: $%d`, "HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT.", CONTINUE, plus `Juice.flash` only (Main.gd:1562-1613). No AudioManager call on the card. `GameState.money = GameState.VETERAN_BONUS` (Main.gd:918) replaces the bank. The dollar value of `VETERAN_BONUS` is not in these files. | A first clear can be remembered as "the pictures vanished, the music stopped, and it said more is coming." If the bonus is smaller than the coins they had, the win also spent their fortune without saying so. Comparison: could not determine. | On the ending key only, SKIP jumps to the last beat instead of dismissing. Keep cutscene music until CONTINUE. On the card, say the next run starts on the veteran bonus and the run's coins are not kept. Do not keep the old bank (the comment at Main.gd:911-913 says the full bank made replay trivial). | quick | no | none |
| 6 | The loudest mid-run praise pays nothing and is missing from every ending. | Combo callouts. Absent on both end cards. | "Kill combos are a display: they pay nothing" (Juice.gd:4-7). Milestones 3, 5, 8, 12, 16, 20, then every 10 (Juice.gd:16-18). Tier 3 at 20+ uses UNSTOPPABLE / RAMPAGE / LEGEND (Juice.gd:21-26, 100-103). `best_combo` is stored (Juice.gd:85) and never read by the game over or victory card. | "LEGEND!" is the high point of a good minute, then the ending talks only about death, score, and lost coins. The praise does not survive into memory. | Print `BEST COMBO xN` on both cards when `best_combo >= 3`. Do not award coins. | quick | no | none |

Boss kill itself is a real positive peak and is not a defect. See notes. Do not thin it.

## Skill notes

### Audit target
One solo run: first drag-and-shoot through whatever ending happens. Window starts at sector 1 (intro once) and ends at game over, pause MAIN MENU or QUIT, victory CONTINUE, or the app leaving during or just after the shop. Primary segment: a new kid. A clear of all sectors is the other ending, rare for that kid.

### Peak-end profile
Rise: intro stills, first boss gift, combo words, boss phases, boss death shower, warp. Sag: leftover mission time after a non-finale boss, wordless warp, blank pause. Worst spike: SHIP DESTROYED for 2.4s, and on the last life the half-funds card. Final note depends on the exit. Most new kids end on game over. The designed triumph (sector 24) is a short hold, three stills, then a quiet card.

### Positive peaks
- First boss, sector constant `FIRST_BOSS_SECTOR = 4`: Beam +2 and the line "BEAM +2! HOLD IT ON THE BOSS", pickup sound key `power_beam` (Boss.gd:645-657). Teaching peak. Clear and on-fantasy.
- Boss death: explosion key `boss` (Boss.gd:925), `Juice.boss_death` flash alpha 0.5 for 0.45s, shake 16 for 0.9s, hit-stop 0.12s at time scale 0.08, heavy haptic, "DESTROYED!" for 1.6s, 7 later blasts (Juice.gd:197-208). Score popup uses `reward`. Full boss also drops full repair, one power-up, a torpedo, and money 200 three times (Boss.gd:959-966). Score rewards in `_configure`: Hornet Queen 400, Iron Tortoise 700, Hive Mother 900, Crystal Prism 1200, Void Reaper 1600, Herald 1800, Null Archon 2000, Skybreaker 3000 (Boss.gd:184-270). Mini reward is 0.25 of that, plus 150 money (Boss.gd:57, 947-952). This is the peak worth remembering.
- Phase callouts at under 66% and under 33% HP, shake 10 for 0.35s, banner 1.4s: ENRAGED, or KAMIKAZES INCOMING from sector 8 when a REAPER is called, else ESCORTS (Boss.gd:595-628, 660-672). Warning ring is 1.0s (Boss.gd:35). Intense, but it is a threat peak. Fire cooldown becomes 0.55s then 0.35s (Boss.gd:684-688).
- Shell crack: "SHELL CRACKED!", shake 14 for 0.6s (Boss.gd:423-438).
- Warp flight and the 1.4s arrival (`_entry_total`, Main.gd:76) feel like progress. They do not state a reward.
- Act stills after sectors 5, 10, 15, 19, 21, played after the warp (CutsceneData.gd:59-64, Main.gd:859-860, 161). Strong sentences. A tap skips a beat; SKIP skips the set (Cutscene.gd:236, 374-391). Music: `play_cutscene_music` and per-beat `narration_for` (Cutscene.gd:87-90, 262-269). Whether those audio files exist: could not determine.
- Combos: visible, voiced via `play_combo(tier)`, pay 0. See finding 6.

### Negative peaks
- Death dwell, sector restart, no mercy line. Finding 2.
- Last life: 50% of money removed with integer division (`money / 2`), then GAME OVER. Finding 1. The card does say the sector and the cash kept, which stops it being a blank wipe.
- Kamikaze / ENRAGED banners can be the moment a kid remembers if they die in that phase. Mercy helps the next try and is not said during the death.
- Iron Tortoise at sector 8 is named in a comment as a former quit point; HP ladder was softened (Boss.gd:305-310). Whether it still is the quit: could not determine from play, and the game was not run.
- Intro and act copy include "her ship cracks apart", "kill it", rewritten humans (CutsceneData.gd:86, 93, 105). For about age 8 that is a darker peak than the shooting. Inferred from the captions only.

### Ending quality
Game over: sees the red title, score, sector, half funds, two buttons. Hears: no AudioManager call in `_show_game_over` or the death labels. Other music may still be playing; that bed was not in these files. Takes away a loss and half the coins. Progress (sector, score, best) is shown. A reason to return is not, unless they hit MAIN MENU and the start screen opens `open_last_run`. That auto-open is only a comment: "the online result shows as before" (Main.gd:1559-1561). StartScreen was not read. Inferred.

Quit from pause: sees PAUSED and buttons. Hears nothing from this code. Takes away an unfinished run that the save calls try to keep. Progress and a return reason are not on screen. Continue-from-menu is comment-level (Main.gd:1503-1505), not shown here.

Victory: sees three stills (skippable), then the gold card and a white-gold flash. Hears cutscene music and narration until dismiss, then `end_cutscene_music`, then no new sting in `_show_victory`. Takes away "you cleared every sector" plus a bonus and a promise of harder challenges. Whether those challenges exist: could not determine. Rank is not on the card. Coins are replaced by `VETERAN_BONUS` (amount not in these files).

App closed after shop: closing the shop is not a session end. It shows "SAFE TRAVELS", fades the station over 0.9s after 0.5s, then GET READY 3, 2, 1, GO (0.85s, 0.85s, 0.85s, 0.55s) (Starbase.gd:119-163, Main.gd:1306-1336). No shop sound call in Starbase.gd. If the OS backgrounds the app during the shop, the code saves the loadout and does not show pause, rank, or a return line (Main.gd:1397-1400). What the shop lists, prices, and plays: could not determine (StarbaseShop.gd was not in the read list). A kill that never sends the pause notification: could not determine; the shop open path itself does not save.

### Likely remembered story
New kid, usual run: "I blew up, the sector started over, then it took half my coins."
Kid who quits at pause: "I stopped. I am not sure it saved how far I got."
Kid who wins: "The last boss exploded, the story said something else is out there, and then a quiet victory screen."
The boss explosion is strong enough to share that memory if the ending card repeats it. Right now the card does not mention the boss, the combo, or the rank.

### Experience-shape risks
A strong negative spike (death, half funds) sits on the common exit. Positive peaks (combo, DESTROYED) are mid-run and unpaid or untallied at the exit. Sector endings are momentum with no ceremony. Admin sludge is light (two big buttons). The sour note is missing information, not a long menu. Victory trades the coin fortune for a bonus and does not say so.

### Segment differences
New kids meet death and game over. They may never see act stills (first at sector 5) or the sector 24 card. A player who clears sector 24 gets the only full ceremony, then loses the bank they learned to hoard. Co-op is a different exit: "RUN COMPLETE" or "RUN OVER", both scores, a team total, CONTINUE, auto-leave after 20s (Main.gd:333-334, 370-434). Not the solo kid path. Co-op mercy is 0 (Boss.gd:317-319).

### Recommendations
1. Put rank (or the offline/sending line) and best combo on the game over card and the victory card. Finding 1 and 6.
2. Say the boss-weaker percent on the death subtitle. Finding 2.
3. One tally line on the warp and on pause. Findings 3 and 4.
4. Ending: skip goes to the last beat, music holds through the card, the card tells the truth about the veteran bonus. Finding 5.

### Minimal fix
The smallest change that improves the usual aftertaste: on `_show_game_over`, add two lines, best combo and the rank/sending text, and move "YOU KEEP" under them. No economy change, no save change.

### Not determined
StarbaseShop layout, prices, and audio. Player death sound (no call in Main's death sequence; Player.gd not read). Whether level music keeps playing under death, warp, and the cards. Numeric `VETERAN_BONUS`, `STARTING_LIVES`, `MAX_LIVES`, `MAX_LEVEL` (the card prints the constants; sector 24 is the ending trigger in CutsceneData.gd:65). Whether StartScreen auto-opens `open_last_run`. Whether a hard kill during the shop persists if the OS never notifies. The game was not run.
