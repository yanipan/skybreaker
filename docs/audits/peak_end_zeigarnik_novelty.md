# Skybreaker: peak-end, Zeigarnik and novelty audit (22/11/2026)

Scope: the game as it is after 1.0.1 (local build 40) plus the 1.1 / 1.2 plan in `docs/PLAN_1_1.md`.
Evidence: `docs/audits/AUDIT_CONTEXT.md` (the son's full win on build 35, 21-22/11), and the code:
`scripts/Main.gd` (sector end, ending, death, game over), `scripts/CutsceneData.gd`, `scripts/Boss.gd`,
`scripts/autoloads/Juice.gd`, `scripts/autoloads/GameState.gd`, `scripts/OnlineUI.gd`, `scripts/StartScreen.gd`.
Skills applied: game-design-peak-end-audit, game-design-zeigarnik-effect-audit, game-design-novelty-spectrum-audit.
No code was changed.

---

## 1. Peak-end audit

### Audit Target
- **Audit target:** the remembered shape of a Skybreaker run: boss deaths, sector ends, the final win and ending, game over, and the moment a session closes (quit, win, loss).
- **Experience window:** from NEW GAME to the start screen after the run ends, plus the first minutes of the next run.
- **Primary player segment:** kids 8+ who skip story (the son is the reference player); second, casual adults.

### Peak-End Profile
The run as the son lived it on build 35, phase by phase:

| Phase | What happens | Emotional note |
|---|---|---|
| S1-S3 | Learning, cheap upgrades, DDA climbs to max by S3 | rising, fun |
| S4 first boss | Hornet Queen dies in seconds | small peak, over too fast |
| S5-S12 | Screen fills with coins and bullets; caps on shield and speed by S9-10 | busy, "S12 already looks like the end game" |
| S13-S22 | Kamikazes and cloaked missile ships are the danger; fps drops to 25-36 in S18-22 | the real positive peak (named as the best part), dragged down by lag |
| S24 finale | Boss pair dies in ~3-7 s | should be the biggest peak; was not |
| Ending | 3 slides (~16 s), skippable; he skipped | nothing |
| After | Start screen, generic VICTORY! popup, new run starts with $24k, weapons maxed by S2 | flat, then trivial |

1.0.1 already attacks the middle (calmer screen, tougher fewer enemies, bosses x2.5-x10 HP with escorts and "ENRAGED!" at 66% and 33%, lag fix). It does not touch the end of the run, which is where memory is decided.

### Positive Peaks
- **Kamikazes and cloakers late (S13+).** The only moments the son named unprompted. They are tension peaks: sudden threat, fast reaction, relief. They support the fantasy (ace pilot surviving). 1.0.1 adds more of them late, which is right.
- **Boss death juice is good in isolation.** `Juice.boss_death` gives a flash, 0.12 s hit stop, heavy haptic, 7 delayed blasts, a "DESTROYED!" popup, an 18-strength shake, and a drop shower (full heal, power-up, torpedo, 3 money piles) in `Boss._die`. The ceremony exists. On build 35 it fired after a 3-7 s fight, so it had nothing to pay off. With 1.0.1 HP it should start to land.
- **ENRAGED / ESCORTS INCOMING banners (1.0.1).** Mid-fight peaks that turn a boss into a short story with acts. Good.

### Negative Peaks
- **Lag in S18-22 (build 35).** A late frustration that sits right before the ending. Fixed in 1.0.1; keep PerfProbe as a release gate, because a late stutter is the worst possible place for a negative spike.
- **The finale boss explosion is cut off.** In `Main._check_level_complete` the finale ends "the moment its last boss dies": once the boss frees itself the next frame sees `boss_sequence_done()` true and `_begin_cutscene(ENDING_KEY)` starts at once and pauses the tree. The 7-blast chain, the "DESTROYED!" popup and the money shower of the last boss of the game get roughly one frame on screen. The single highest-stakes moment of a 50 minute run is the one boss kill with the least payoff.
- **Second run after a win is trivial.** Money is kept 100% on win (`clear_carry` is called but money is not touched), so the new run started at $24k and maxed weapons in S2. That second run is part of the "end" of the first one: the player tests what winning bought them, and the answer is "the game stopped pushing back". This is the aftertaste.
- **Game over hides its own cost and its own progress.** `_on_player_died` silently takes 50% of money (only a `print`). `_show_game_over` shows GAME OVER, SCORE or NEW BEST, PLAY AGAIN, MAIN MENU. It does not say which sector was reached, how far that is versus the best, or what was kept. The player discovers the 50% loss later in the shop, which is a delayed negative surprise detached from its cause.

### Ending Quality
- **Win ending, as shipped:** final boss pops (cut off) -> 3 slides "It falls. The stars go quiet." / "You turn for home. The signal is gone." / "And then, from deeper out..." -> straight to `StartScreen.tscn`. On the start screen `OnlineUI.open_last_run` shows a popup titled "VICTORY!" with score, "Reached sector 24", rank, CHALLENGE A FRIEND, LEADERBOARD, CLOSE. That is the same panel layout as "RUN OVER", so a win and a loss close with the same visual weight.
- For a story skipper the win is: boss vanishes, tap SKIP, a popup, the same menu as before. No time, no deaths, no "24/24", no medal, no unlock, nothing on the start screen that changes because you won (`StartScreen.gd` has no `won_once` branch).
- **Bug that weakens the win:** the ending path in `_begin_cutscene` never calls `GameState.commit_high_score()`. The last commit happened in `_finish_warp_transition` after S23. So the points from S24 (including the finale boss rewards) never reach BEST RUN on the start screen. The best run of a winner is understated by exactly the most rewarding sector.
- **Game over ending:** better than the win in one way (it stays on the wreck and offers PLAY AGAIN at once, good for momentum), worse in another (no progress framing). It ends on irritation rather than "so close".
- **Sector end:** sector clear goes straight into the warp banner "WARPING TO SECTOR n" with no tally. It is a clean, quick transition, which is fine for pace, but it means 24 identical micro-endings with no memory hook. The Starbase shop is mid-sector (~45% of non-boss stages), not at sector end, so the sector end has no reward beat either.
- **Session close (quit mid-run):** pause -> MAIN MENU saves and keeps Continue. Clean and safe. One nit: `GameState.last_run` is only cleared when the popup is closed, so a game over followed by PLAY AGAIN can show a stale "RUN OVER" popup on the next visit to the start screen.

### Likely Remembered Story
- Son, build 35: "It was really fun, the kamikazes were cool, the bosses were super easy, and then it just ended. The second time was too easy."
- New player after 1.0.1 who wins: "The last part was hard and the bosses got angry, then the big one died and it went to some pictures and back to the menu." Better middle, same flat close.
- New player after 1.0.1 who loses at S14: "I lost and it took half my money." The loss of money is remembered; the progress is not.

### Recommendations
1. **Give the win its own ceremony, separate from the online popup.**
   - Issue: the final win closes with the same panel as a loss, after a skipped cutscene.
   - Cause: the ending routes straight to `StartScreen`, and the only result UI is the generic `open_last_run`.
   - Change: after the finale boss dies, hold 2-3 s of gameplay (explosion, slow motion, money shower, "SKYBREAKER DESTROYED") before the cutscene. After the cutscene, show a full-screen victory card before the menu: "ALL 24 SECTORS", time, deaths, score / NEW BEST, kamikazes destroyed. Call `commit_high_score()` there. In 1.1 this card ends with the "VETERAN UNLOCKED" moment.
   - Expected effect: the run ends on its highest peak instead of a fade, and a story skipper still gets a closing beat.
2. **Make the second run start honest.**
   - Issue: winning hands the player a broken next run.
   - Cause: money kept 100% on win.
   - Change: in 1.0.1, on win keep a fixed veteran bonus (for example $3-5k) or 15-20% of money, not all of it. In 1.1 this becomes the planned "fresh shop per tier with a small veteran bonus".
   - Expected effect: the aftertaste of winning becomes "I earned a head start", not "the game is solved".
3. **Reframe game over as a near miss.**
   - Issue: game over is remembered as a 50% money tax.
   - Cause: the penalty is silent and the progress is not shown.
   - Change: add two lines to `_show_game_over`: "SECTOR 14 REACHED  ·  BEST 17" and "YOU KEEP $X" (show what stays, not what was lost). Needs a persisted best-sector value.
   - Expected effect: the last thing a losing player reads is how close they got and what they keep. That is a reason to press PLAY AGAIN.
4. **Boss chest in 1.1 should be a pause in the fight's aftermath, not another pile of pickups.** The plan's reward screen is right; keep it to one tap, one big reveal, under 3 s, and never put it on the finale (the victory card owns that).
5. **Sector end tally in 1.1 with medals.** A 1.5 s strip during the warp ("NO DAMAGE  ·  ALL KILLS  ·  2:01") turns 24 blank transitions into 24 small peaks. Keep it non-blocking so pace is not hurt.

### Minimal Fix
- [1.0.1] Delay the ending cutscene ~2.5 s after the finale kill, add a simple victory card (24/24, time, deaths, score, NEW BEST) before the start screen, and call `commit_high_score()` on the ending path. Small, all inside `Main.gd`, and it fixes the single most important memory of the game.

---

## 2. Zeigarnik effect audit

### Audit Target
- **Audit target:** what pulls a player back after winning or quitting, today and under the 1.1 / 1.2 tier and unlock plan.
- **Open-loop type:** interrupted runs, story cliffhangers, score chase (best run, weekly board, friend challenges), and in the plan: locked tiers, medals, stars, unlock track, boss chests, daily challenge.
- **Primary concern:** retention after the first win, without creating chores or guilt for a kids audience.

### Open-Loop Profile
Today (1.0.1):

| Loop | Type | State |
|---|---|---|
| Unfinished run (Continue) | completion | healthy: saved every sector, Continue button, resume countdown |
| Story cliffhangers ("It's awake.", "And then, from deeper out...") | curiosity | strong writing, but invisible to skippers; the final hook points at content that does not exist yet |
| BEST RUN score on start screen | competence | weak for kids; and understated for winners (S24 not committed) |
| Weekly / all-time board, friend challenge code | social / competence | good for adults; the challenge code after a run is the best existing return hook |
| Game over at sector N | competence | not surfaced: no "best sector", so the "I almost made it" loop is lost |
| After a win | none | the loop is closed; the game says nothing about what is next |

After the son's win, nothing in the game was unfinished. He had seen all 24 sectors, all bosses, maxed the shop. The only open thing was the last caption, and he skipped it. That is the core retention gap the 1.1 plan is aimed at, and it is aimed correctly.

Planned (1.1 / 1.2): next tier locked and greyed on the start screen, story chapter per tier, medals (3 per sector), stars toward unlocks, boss chests, sector replay, daily challenge with its own board, ship and weapon unlocks.

### Tension Type and Quality
- **Next tier (completion + curiosity):** the healthiest loop in the plan. Finite (4 tiers), legible, self-directed, clear payoff. This should be the primary loop.
- **Story chapters (curiosity):** the ending already plants the hook ("from deeper out..."), so chapter 2 can answer it. That only works if the hook reaches the player in a form they do not skip. Radio lines in flight (planned) are the right vehicle.
- **Medals and stars (completion):** 3 medals x 24 sectors x 4 tiers = 288 slots. For a kid that is either a fun collection or a wall. Healthy only if the player sees one number moving toward one named reward.
- **Boss chests (reward anticipation):** healthy, short, resolved in the moment. Not an open loop at all, which is fine.
- **Daily challenge (scarcity / FOMO):** the riskiest loop for kids 8+. Healthy if it is a bonus with no streak and no loss for missing a day; unhealthy if it becomes a streak counter.
- **Weekly board (competence / social):** healthy for adults, mostly irrelevant for kids.

### Clarity and Resume Path
- Mid-run resume is clear and robust (save at each checkpoint, Continue, countdown). Nothing to fix.
- After a win, the resume path is unclear: NEW GAME starts the same 24 sectors, rich. The player is not told that anything new exists or will exist.
- In 1.1 the tier picker gives a clear next step. It becomes much stronger if the locked tier shows *what* is behind it: a silhouette of the new giant boss, the 3 new enemy icons, the reward ship. "Veteran: locked" is a label; "Veteran: 3 new enemies, the Carrier boss, a new ship" is a hook.
- Game over: PLAY AGAIN is one tap, good. Missing: the number that makes PLAY AGAIN feel like a target (best sector).
- Lapsed players returning in 1.1: a 1.0 winner's save has no `won_once` (the flag was added on 22/11 in the 1.0.1 work, after build 35 shipped), so their win is forgotten and Veteran stays locked. They come back to the biggest new loop and find it closed for them.

### Clutter and Coercion Risks
- **Too many loops land at once in 1.1.** Tier + medals + stars + chests + unlock track + radio + (later) daily. For a kid after one 50 minute run, that is a backpack. The plan's own "pick ~6 unlocks" instinct is right; apply the same restraint to loops.
- **Medal grid as a guilt screen.** A grid of 72 empty medal slots per tier on the start screen reads as chores. Show earned medals, a total, and the next reward; keep the full grid one tap deeper.
- **Near-completion bait:** "stars toward the next unlock" is healthy only if the unlock is concrete and the gap is reachable in one or two sessions. A star bar that needs a full replay of a tier is bait.
- **Daily challenge streaks:** do not add streaks, missed-day penalties or "your streak will be lost" messages. The audience is children; the game's identity is "no ads, no IAP, no pressure".
- **The cliffhanger that cannot be resolved.** "And then, from deeper out..." in 1.0 / 1.0.1 points at nothing. A curiosity loop with no closure path decays into "the story just stops". Pair it with a visible "Veteran tier coming" note, or soften it until 1.1 ships.

### Audience Sensitivity
- **Kids 8+ (son):** respond to the next tier, a new ship, new enemies with a clear trick, and a big UNLOCKED moment. They ignore score boards and skip text. Medal grids and dailies can overwhelm.
- **Casual adults:** respond to the friend challenge, weekly board, medals, and the daily seed. They can carry more parallel loops.
- **Completionists:** will enjoy 288 medals; let them, but do not make the main path depend on it.
- **Lapsed 1.0 winners:** need their win recognised on update or they bounce.

### Recommendations
1. **One primary loop, one secondary, the rest silent.**
   - Issue: the plan adds 6+ open loops in one release.
   - Cause: every system in the plan is good alone; together they compete.
   - Change: primary = next tier (shown big on the start screen with what it contains). Secondary = one star bar toward one named unlock. Medals, chests and the daily stay quiet until the player opens them. Ship the daily in 1.2, not 1.1.
   - Expected effect: the player leaves each session with one clear "next thing", not a list.
2. **Make the win open the next loop on screen, in the same moment.**
   - Issue: today a win closes every loop.
   - Change: the victory card ends with "VETERAN UNLOCKED" and a preview of what is new (1.1). In 1.0.1, a one-line "New tiers, enemies and bosses are coming" on the victory card is enough to keep the loop open honestly.
   - Expected effect: the strongest moment of closure is also the start of the next desire.
3. **Recognise 1.0 winners.**
   - Issue: `won_once` did not exist on build 35.
   - Change: in 1.0.1, set `won_once` on load if the save shows evidence of a finished run (for example a high score above what 23 sectors can produce, or an `all-time` board entry with `won = true` for this player id), or unlock Veteran for anyone whose save predates 1.1 and reached sector 24. Decide the rule once and write it down.
   - Expected effect: early fans return to an open door instead of a locked one.
4. **Track and show best sector.** A persisted best sector feeds the game over line and the tier picker ("Cadet: best sector 17"), creating a clean competence loop for players who have not won yet.
5. **Deliver the story loop where it cannot be skipped.** Radio lines in flight (planned) should carry the chapter question, especially in the last 3 sectors of each tier, so the hook reaches skippers.

### Minimal Fix
- [1.0.1] On the victory card, one line saying more tiers are coming, plus a `won_once` backfill for existing winners. Then in 1.1, the tier picker shows the contents of the next locked tier.

---

## 3. Novelty spectrum audit

### Concept Read
Skybreaker is a premium-feel mobile vertical shoot-'em-up, free with no ads or IAP, for kids 8+ and casual adults. One 50-60 minute campaign of 24 short sectors with a between-runs upgrade shop, hidden adaptive difficulty, a narrated sci-fi story, online boards, friend challenges and co-op. The 1.1 plan turns one campaign into four tiers of the same map with rising content.

### Familiarity Anchors
- **Genre (vertical shmup, mobile):** portrait, drag to move, auto-fire, bosses, power-ups, coins, a shop. Instantly readable to anyone who has seen Sky Force, 1945 Air Force or Galaxy Attack.
- **Progression:** weapon levels 1-30, shields, thrusters, lives, sector-by-sector campaign. Standard.
- **Planned meta:** difficulty tiers unlocked by winning plus per-stage medals (no damage, all kills, speed) is almost exactly the Sky Force model (Normal / Hard / Insane / Nightmare unlocked by stage medals). Daily seeded challenge is a roguelite and arcade convention.
- **Fiction:** derelict colony signal, ancient weapon, hive, "the heart". Familiar space horror, easy to read.
- **Video game medium:** responsive feedback, readable threats (armed variant ring marker), clear boss HP bars with names.

### Novel Elements
- **Packaging / framing:** free with no ads and no IAP in a genre dominated by energy, gacha ships and ad walls. This is the strongest differentiator and it is not in-game novelty; it is a trust promise to parents.
- **Interaction:** three weapons on a fire wheel with distinct jobs (spray, boss-killer beam that drains charge, homing) plus a torpedo button. More choice than most mobile shmups, which usually auto-fire one gun.
- **Enemy tricks:** REAPER kamikaze, SHADE cloak, HUNTER homing missiles, JINKER dodging shots, BEAMER. These are the moments players remember (son's evidence). Dodging and cloaking enemies are uncommon in the mobile genre.
- **Mid-sector starbase shop:** a friendly ship that flies in during a stage. A small structural twist.
- **Social:** same-seed friend challenge codes and co-op with an AI partner. Uncommon on mobile shmups.
- **Hidden DDA:** systemic, but invisible by design, so it adds no perceived novelty.
- **Planned:** multi-part giant bosses (BossPart: plates, turrets, weak point, shell), shield-bearer, carrier, mirror enemy (reflects phaser, forces weapon switch), beam pair. Mirror and shield-bearer are the most novel because they make the weapon wheel matter.

### Innovation Pattern
- **Dominant: incremental innovation.** The core is a well-built lineage shmup with a few sharper enemy tricks and a richer weapon choice.
- **Secondary: recombination at the edges.** Roguelite seed and daily challenge, co-op, story chapters per difficulty tier.
- **The 1.1 tier plan is incremental on purpose** ("one map, four overlays"). That is the right build strategy for a solo dev, but it carries the genre's known risk: replaying the same 24 sectors four times.

### Novelty Spectrum Verdict
- **Today (1.0.1): 2, familiar with light differentiation.** Players understand it in seconds; the hooks (kamikaze, cloaker, weapon wheel) are real but buried in a single 50 minute run that shows everything by S12-S13.
- **With the 1.1 / 1.2 plan: 3, healthy novelty balance, if the new content is concentrated.** ~3 new enemy types per tier plus elite tricks plus a new giant boss per tier finale plus a story chapter is *above* the genre norm (Sky Force tiers add almost no new enemies, only numbers). The amount is enough. The distribution is the risk.

### Where Player Expectations May Clash
- **"Harder version of the same map" fatigue.** Mobile players expect a tier to feel different within the first minutes. If Veteran's new enemies first appear in S8, the first 10-15 minutes of tier 2 are a replay with bigger numbers. That is where the plan can feel derivative of itself.
- **The best content is held back too far.** The plan's tier table puts cloakers and missile squads at Ace (tier 3). Those are exactly what the son loved most. A new player would need two full wins (~100+ minutes) to meet the game's strongest moment. "Keep something back" is right; keeping back the signature enemy is not.
- **Cadet "~10 basic types" may read as thin** to adults who arrive from the store screenshots of a busy shooter. Calm is right for kids; empty is not. Calm should mean fewer bullets, not fewer ideas.
- **Mirror enemy vs kids' weapon literacy.** Reflected phaser shots punish the default weapon. Novel and good, but it needs one clear teach (radio line + a lone mirror before a group) or it reads as unfair.
- **Giant off-screen bosses in portrait.** Partly off-screen bosses fight the narrow portrait view; the player must still see every bullet origin. Prototype one first (the plan already says so).
- **Tier length.** A 50-60 minute campaign per tier means a new tier is a multi-session commitment for kids. Genre peers use 3-8 minute stages with replay; sector replay (planned) partly covers this.

### Recommended Adjustment
1. **Front-load each tier's novelty.** Each tier shows one new enemy in S1-S2, one by S5, one by S9, plus elites from S1. The first 5 minutes of a new tier must prove it is new. Later sectors combine them; the finale brings the new giant boss.
2. **Give Cadet a taste of the signature enemies.** Introduce REAPER (kamikaze) and SHADE (cloaker) in Cadet's last act, singly and readable. Ace then brings cloaked kamikazes, missile squads and elite mixes. The best moment of the game should be in the first win.
3. **Spend novelty where it makes the weapon wheel matter.** Of the candidate enemies, prioritise mirror (forces beam or missiles), shield-bearer (forces target priority) and carrier (forces killing a source). Pure recolours are surface novelty; use them only as elites.
4. **One new verb per tier, not one new system per tier.** Keep the core controls fixed across tiers; let each tier add one thing to do (for example torpedo warhead tiers in Veteran, a new ship in Ace). Stacking a new ship, a new weapon and a new enemy mechanic in the same tier is where it would tip to "too much at once".
5. **Communicate the novelty.** The tier picker, the store page and the UNLOCKED screen should name the new enemies and boss. Novelty that is not shown before play does not pull anyone into a fourth run.

---

## Top recommendations across the three audits

| # | Recommendation | Release | Effort |
|---|---|---|---|
| 1 | Win ceremony: 2-3 s hold after the finale kill, victory card (24/24, time, deaths, score), `commit_high_score()` on the ending path, one "more tiers coming" line | 1.0.1 now | S |
| 2 | Win money carry: keep a fixed veteran bonus instead of 100% (becomes the 1.1 fresh shop per tier) | 1.0.1 now | S |
| 3 | Game over as near miss: persisted best sector, "SECTOR N REACHED · BEST M", "YOU KEEP $X"; plus `won_once` backfill for 1.0 winners | 1.0.1 now | S |
| 4 | Tier novelty front-loaded: a new enemy in S1-S2 of every tier; kamikaze and cloaker introduced in Cadet's last act, not held back to Ace | 1.1 | M |
| 5 | One primary loop: tier picker shows what the next locked tier contains, the win ends on "VETERAN UNLOCKED"; one star bar to one named unlock; medal grid one tap deep; daily challenge deferred to 1.2 with no streaks | 1.1 (daily 1.2) | M |
