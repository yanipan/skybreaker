# Skybreaker design audit: motivation, core loop, goal density (22/11/2026)

Scope: the game as it is after 1.0.1 (local build 40) plus the 1.1 / 1.2 plan in docs/PLAN_1_1.md.
Evidence base: docs/audits/AUDIT_CONTEXT.md (the son's full win on build 35, telemetry and his words),
PLAN_1_1.md, and the code in scripts/ (Main.gd, autoloads/GameState.gd, StartScreen.gd, OnlineUI.gd,
StarbaseShop.gd, Levels.gd). Facts checked in code are marked (code).

Skills applied, in order:
1. game-design-player-motivation-audit
2. game-design-core-loop-extractor
3. game-design-goal-density-and-immediacy-audit

A summary of the top recommendations across all three is at the end.

---

## 1. Player motivation audit

### Target Behavior
- **Design being audited:** the full Skybreaker run (24 sectors, shop between sectors, lives, game over, win)
  plus the 1.1 meta layer (tiers, unlocks, chests, medals, radio story).
- **Target player behavior:** start a run, keep playing sector after sector, finish the run, and then start
  another run (today: the same game again; in 1.1: the next tier).
- **Time horizon:** immediate (one sector, 1-3 min), short (an act of 4 sectors, ~10 min), medium (a full run,
  50-60 min over one or several sittings), long (replaying after the win, the four tiers).
- **Primary player segment:** kids 8+ (the son is the one real data point) and casual / arcade adults.

### Amotivation Risks
- **Story is pure push-button-to-continue.** The son skipped every cutscene and "had no idea what it was
  about". Slides with a narrator after sectors 5, 10, 15, 19, 21 stop the action, so for a kid they read as
  a delay, not an invitation. Today the story contributes nothing to motivation. The 1.1 plan (radio lines in
  flight, boss intro card, shorter skippable cutscenes) is the right direction.
- **Late shop visits are empty taps.** Shield and speed hit their caps by sector 9-10 and $23-28k sat unspent
  late in the run. From then on "touch to enter the shop, nothing worth buying, leave starbase" is a chore
  repeated roughly 14 times. (code: StarbaseShop.gd shows MAXED on capped items, nothing replaces them.)
- **Low perceived agency when nothing can hurt you.** On build 35 the hidden difficulty was pinned at its max
  from sector 3, bosses died in 3-7 s and he never fell below 4 lives. When the outcome is never in doubt the
  player is not choosing anything that matters. 1.0.1 attacks this directly (bosses x2.5-x10 HP, escorts,
  ENRAGED phases, DDA to +5).
- **The replay after a win is meaningless.** The win keeps 100% of the money, so the next run starts with $24k
  and is trivial by sector 2. A run with no possible failure is the strongest amotivation signal in the
  evidence. This is still true in 1.0.1; the plan fixes it only in 1.1 ("shop starts fresh each tier").
- **New risk created by 1.0.1:** a game over still wipes the run back to sector 1 and burns 50% of the money
  (code: Main.gd _on_player_died). That was harmless when nobody died. With much tougher bosses and DDA to +5,
  a kid who game-overs at sector 18 after 40 minutes loses everything. That is helplessness, not challenge,
  and it lands on exactly the young audience the game targets.

### Motivation Breakdown
- **External regulation (Medium, rising in 1.1):** coins from every kill (silver / gold / gem, 4% jackpot),
  shop levels 1-30, the 50% money penalty on game over. Today the money loop is generous enough that it stops
  being a driver halfway through. 1.1 adds boss chests (with big money), stars and an unlock track. That is
  fine for activation but the plan adds money to a game whose evidence shows too much money.
- **Introjected regulation (Low-Medium):** BEST RUN on the start screen, weekly and all-time leaderboards, the
  VICTORY / RUN OVER panel with rank, "NEW BEST", challenge codes with "You beat NAME by N" (code:
  OnlineUI.gd open_last_run). This is healthy, opt-in comparison. Weak spot: one shared board means a casual
  player sees only scores he can never reach; per-tier boards in 1.1 help.
- **Identified regulation (Low):** almost nothing asks the player to believe a sector matters beyond the next
  reward. The story could carry this ("save the colony") but is skipped. Co-op with a partner (or the AI
  partner) is the one place where "my contribution matters" exists.
- **Integrated regulation (Low today, potential in 1.1-1.2):** there is no identity to own. Every run uses the
  same ship, the same three weapons, and every player ends with the same maxed loadout. Weapon choice (Phaser
  vs Plasma Beam vs Homing) is the seed of a playstyle, but maxing everything erases it. 1.2 ships with
  different stats and new weapons are the first real identity hooks.
- **Intrinsic motivation (High):** the son called it "very fun" and named specific moments: kamikazes and
  cloaking missile ships were "the deadly fun ones". He played 24 sectors in one go with no external
  pressure. The moment-to-moment shooting, dodging and threat-reading is the foundation, and it is strong.

### Need Satisfaction Check

| Need | Evidence of Satisfaction | Risk of Denial |
|---|---|---|
| Autonomy | Weapon choice and fire wheel, torpedo timing, what to buy and when, co-op vs solo, challenge codes. | Late run every choice collapses into "everything maxed". Hidden DDA means the game, not the player, sets the difficulty; no visible difficulty choice until 1.1 tiers. Cadet tier as planned removes the enemies the player liked most. |
| Competence | Clear hit feedback, ENRAGED phases (1.0.1), bosses with escorts, deadly enemy types he could read and beat. | Build 35: no threat, so no felt mastery. Hidden DDA hides improvement. Nothing measures skill per sector (no medals yet, no damage-taken counter). 1.0.1 harshness plus run wipe on game over may swing to helplessness for kids. |
| Relatedness | Co-op (2 players or AI partner), friend challenges with same seed, leaderboards, pilot names. | Story is skipped, so no characters to care about. Challenges need copy-paste codes, no tap-to-open link. Leaderboard ranks are global and remote. |

### Motivational Profile

| Motivation Type | Strength | Evidence | Design Implication |
|---|---|---|---|
| Amotivation risk | Medium | Story skipped, late shop dead, post-win run trivial, 1.0.1 harshness with full run wipe | Fix the post-win carry and add act checkpoints before 1.1 |
| External regulation | Medium | Coins, shop levels, money penalty; saturates mid-run | Keep money as a tool, do not make chests "big money" |
| Introjected regulation | Low-Med | Best run, leaderboards, challenges, NEW BEST | Per-tier boards, medals as visible skill proof |
| Identified regulation | Low | Story ignored; co-op only | Radio lines with stakes, a clear "why this sector" |
| Integrated regulation | Low | One ship, all players converge to the same max loadout | Ships, signature weapon, medal collection in 1.1-1.2 |
| Intrinsic motivation | High | "very fun", deadly kamikazes and cloakers loved | Protect and feature the threat-reading fun in every tier |

### Diagnosis
- **Likely player experience:** a genuinely fun arcade shooter whose meta layer runs out of meaning halfway
  through a run. "Deeply satisfying combat, hollow economy, no reason to replay."
- **Best-fit audience:** players who enjoy pure arcade action in one sitting. Kids get great moments but no
  story hook and, after 1.0.1, a real risk of losing 40 minutes on one bad boss.
- **Main retention strength:** intrinsic fun of the threats (kamikazes, cloakers, now bosses with phases).
- **Main motivational weakness:** nothing after the win, and nothing to want between sector 10 and 24 except
  the next sector. The 1.1 tiers answer the first; nothing in the plan yet answers the mid-run sag except
  "shop items unlock by sector".

### Recommendations
1. **Reduce amotivation, now:** cap the money carried over after a win (for example keep 10-20% or a fixed
   veteran bonus) already in 1.0.1. The plan does exactly this in 1.1, but every win in the meantime produces
   a trivial replay.
2. **Protect competence from helplessness:** with the 1.0.1 difficulty jump, make game over send the player to
   the start of the current act (sectors 1, 6, 11, 16, 20, 23) with the money penalty, not to sector 1.
3. **Feed intrinsic motivation, not external:** in 1.1, put the loved threats (one kamikaze type, one cloaker)
   into Cadet acts 3-6 in small doses instead of saving them for Veteran+. They are the fun, not a reward.
4. **Rebalance external rewards:** boss chests should give things money cannot buy (extra life, torpedo
   warhead tier, cosmetic, star), not "big money", because the evidence shows money oversupply.
5. **Build identified regulation through the radio:** one line per sector that states the stake of that sector
   ("the convoy is behind you, hold this lane"), voiced, in flight. Never pause for story.
6. **Start integrated regulation:** visible medals per sector and a choice of ship in 1.2 give the player
   something to be ("I am the no-damage pilot", "I fly the heavy ship").

---

## 2. Core loop extraction

### Extraction Target
- **Target:** the minute-to-minute and run-level loops of Skybreaker after 1.0.1, and the 1.1 tier meta.
- **Loop scope:** top-level game loop (sector loop), with the run loop and the tier loop as support loops.
- **Claimed loop if any:** the design docs never state one in one breath. CLAUDE.md and the GDD describe
  systems (weapons, shop, lives, DDA, story). PLAN_1_1 states a principle ("the game is fun, keep the core,
  spread it out") but not the loop.

### Extracted Core Loop
**Read the threat -> dodge and shoot -> kill and collect -> clear the sector (or the boss) -> spend at the
starbase -> fly the next, harder sector with a stronger ship.**

In one breath: "Survive a tougher sky with a ship you made stronger."

The pull comes from the race between two curves: threat grows per sector, the ship grows per purchase. The
loop is alive while those two curves are close. It dies when one runs far ahead.

### Loop Step Breakdown

| Step | Player action | Game response | Reward or consequence | Reason to continue |
|---|---|---|---|---|
| 1. Read threat | Spot enemy types, cloakers, kamikazes, boss patterns | Enemies enter in waves, each type with one trick | Knowledge, early warning | Danger that demands attention |
| 2. Dodge and shoot | Move, pick weapon, fire torpedo | Hits, explosions, enemy bullets | Kills, safety | Every kill reduces danger |
| 3. Collect | Fly over coins (now 1 per kill, magnet) | Coin sound, money counter | Money | Money is power at the next stop |
| 4. Clear sector / boss | Beat the last waves or the boss | Warp, "WARPING TO SECTOR N", cutscene every ~5 sectors | Progress, sometimes story | Next sector is new and harder |
| 5. Spend | Buy weapon levels, shields, speed, cells, torpedoes, sidekick, repair | Stats rise, LVL x/30 | Felt power | Want to try the new power |
| 6. Re-enter | Next sector | New wave mix, boss or mini-boss | Fresh threat | Test the new ship against the new sky |

Support loops:
- **Run loop:** 24 sectors, lives, game over (run wiped, -50% money) or win (ending, VICTORY panel, score,
  rank, challenge a friend). Ends after 50-60 min.
- **Social loop:** leaderboard, weekly board, challenge codes with the same seed, co-op.
- **Tier loop (1.1 plan):** win -> UNLOCKED -> next tier with new enemies, elites, bigger bosses, story chapter.

### Loop Drivers
- **Tension and threat novelty:** 18 enemy types, each with one trick; the deadly ones are what the son
  remembered. This is the main driver.
- **Power fantasy through upgrades:** the shop turns coins into a visibly stronger ship.
- **Escalation:** sector names, acts, bosses every 4 sectors, mini-bosses (old bosses returning).
- **Score and rank:** a light layer for competitive players.

### Loop Breaks and Dead Steps
1. **Power runs away from threat (trust-breaking for the loop, highest priority).** On build 35 DDA hit its
   max at sector 3 and stayed there, bosses died in 3-7 s, caps came by sector 9-10. Step 6 "test the new
   ship" has no answer because the test is always passed. 1.0.1 raises boss HP and toughness; whether the
   curves now cross correctly is unmeasured until telemetry comes back (the plan's 60-90 s boss target and
   "DDA mostly -1..+2").
2. **Step 5 goes dead mid-run.** Once shields and speed are maxed and money piles up ($23-28k unspent), the
   spend step changes nothing. The loop shrinks to "fight, fight, fight", and the starbase becomes a pure
   transition chore. This happens roughly at the run's halfway point.
3. **Step 3 was noise, not reward.** "Too many coins on screen" means collection competed with reading the
   threat (step 1). The 1.0.1 coin cap and one coin per kill fix this. Keep it fixed in all tiers.
4. **The run loop is too long to feel cyclical and ends in a dead re-entry.** 50-60 min is long for a
   repeatable loop on mobile, and after a win the re-entry is trivial (money carry). The run is closer to
   content progression than to a loop: you do it once.
5. **Story steps are bolted on.** Cutscenes sit between step 4 and step 6 and are skipped, so they are not
   part of the loop at all.

### Design Implications
1. **Issue:** power outruns threat. **Cause:** fixed sector scaling plus a DDA range that was too narrow, and an
   economy that funds max gear by mid-run. **Change:** keep the 1.0.1 boss and DDA work, and add the plan's
   telemetry checks (boss kill time, DDA band, deaths per sector) before tuning 1.1. **Expected effect:** step
   6 has a real answer again; every new purchase is tested.
2. **Issue:** dead spend step after ~sector 10. **Cause:** the shop has a finite list of items and the money
   faucet is generous. **Change:** stretch the shop over the run (the plan's "shop items unlock by sector"), and
   add one late, repeatable, meaningful sink (for example torpedo warhead tiers or a sidekick upgrade path,
   both already in the plan's candidate list) rather than more money. **Expected effect:** the starbase stays a
   decision until sector 24.
3. **Issue:** the replay re-entry is broken. **Cause:** 100% money carry after a win. **Change:** fix the carry in
   1.0.1, then the tier loop in 1.1 gives the run loop a renewed reason (new enemies, story chapter).
   **Expected effect:** the second run is a run, not a victory lap.
4. **Issue:** the run loop is long and failure is total. **Change:** act-start checkpoints after game over, and
   in 1.1 sector replay. **Expected effect:** players can live in the 10-15 min act loop instead of having to
   commit to the 60 min run loop.
5. **Separate the story from the loop's flow:** radio lines inside step 2, boss intro card at step 4. The loop
   never stops for story.

### Minimal Loop Fix
Make the starbase matter again and the threat answer back: in 1.0.1, reduce the money carried over after a win
and confirm via telemetry that bosses now take 60-90 s; in 1.1, unlock shop items across the run so the spend
step keeps a real choice through sector 24.

---

## 3. Goal density and immediacy audit

### Audit Target
- **What:** the whole session structure: start screen, run, sector, starbase, game over, win, and the 1.1 meta.
- **Expected session pattern:** mixed. A sector is 60-120 s plus the shop, so short bursts work; a full run is
  50-60 min, which most players will spread over several sittings using CONTINUE.
- **Design phase:** core loop and return-player experience; elder game does not exist yet (1.1 tiers are the
  first elder layer).
- **Player context:** kids 8+ playing in pockets of time on a phone, and casual adults.

### Goal Immediacy
- **Strengths:**
  - The start screen has one obvious action: CONTINUE when a run is active, NEW GAME otherwise (code:
    StartScreen.gd). Returning players are back in a fight in seconds.
  - The current sector goal is always clear: survive the waves, kill the boss.
  - After a run, the VICTORY / RUN OVER panel shows score, rank, challenge result and offers CHALLENGE A FRIEND
    (code: OnlineUI.gd open_last_run). That is a good immediate next goal for competitive players.
  - BEST RUN on the start screen is a visible personal target.
- **Weaknesses:**
  - CONTINUE does not tell the player where they are ("Sector 14, Act 4, boss next"). The returning player has
    to remember, and the next milestone is invisible.
  - Nothing shows the next boss or next act. "Boss in 2 sectors" is a strong immediate goal the game already
    knows (Levels.gd has_boss) but never displays.
  - After a win there is no new goal at all: the game returns to the start screen with a full wallet and the
    same 24 sectors.

### Goal Density
- **Strengths:** inside a sector the density is high: kill this squad, catch that gem, save the torpedo for the
  boss, keep the sidekick alive. Between sectors the shop gives a few clear buys early on.
- **Weaknesses:**
  - From about sector 10 the meta goals thin out to one (reach the next sector): shop maxed, money unspent,
    story skipped. Classic goal drought in the second half.
  - All goals are the same size class: "clear this sector". There is no optional goal inside a sector (no
    damage, all kills, speed). The 1.1 medals add exactly this.
  - Before 1.0.1, the screen itself was goal smog: too many coins and bullets made it hard to see what mattered.
    1.0.1 calms this.

### Time-Horizon Breakdown

| Horizon | Examples Present | Strength | Main Issue |
|---|---|---|---|
| Short-term (1-3 min) | Clear a sector, beat a boss, buy an upgrade, survive a meteor shower | Strong | All goals are mandatory; no optional skill goals until medals |
| Mid-term (10-15 min, several sectors) | Reach the next act boss, reach the next cutscene, max a weapon | Weak | Acts are not shown as milestones; story beats skipped; shop saturates by S9-10 |
| Long-term (run, days) | Win all 24, beat the best score, weekly board, beat a friend's challenge | Medium | One 50-60 min run with total failure; after the win nothing new; boards are global |

1.1 plan coverage: tiers and the unlock track fill the long term, medals fill the short term, boss chests add
mid-run spikes. The mid-term horizon is still the thinnest in the plan.

### Session Flexibility
- **2 minutes:** works. One sector plus a shop visit, then quit; CONTINUE restores the sector with gear
  (code: _on_main_menu snapshots the player, no penalty).
- **10-15 minutes:** works mechanically but there is no named goal of this size. An act (2-5 sectors: 1-5, 6-10, 11-15,
  16-19, 20-22, 23-24, each with a boss or mini-boss) is the natural unit and is invisible.
- **45-60 minutes:** works, this is the son's session. But it is the only length where the big payoff (the win)
  exists, and the only length where the big loss (game over to sector 1) hurts.
- Verdict: session mismatch in reverse. Short sessions are supported, but only the longest session has
  meaning. A kid who plays 10 minutes a day spends a week on one run that can be wiped by one bad boss.

### Session Closure
- Safe stopping points exist and are good: every sector end and every starbase visit, plus mid-sector quit
  without penalty (CONTINUE keeps gear). The game is never "on fire" while the player is away.
- The win is a strong closure: ending cutscene, VICTORY panel, score, rank.
- Weak: the game over after a long run is the opposite of a safe close. The player leaves with nothing kept but
  half the money, which is a reason not to return.

### Return Triggers
- **Present:** an unfinished run (CONTINUE), the weekly leaderboard reset, challenge codes from friends, BEST
  RUN. All are player-owned and anticipation-based. No energy, no timers, no FOMO. This is healthy and right for
  a free, no-ads, kids game.
- **Missing:** a reason to return after the win (tiers in 1.1), and a small daily reason. The plan lists a
  daily challenge (same seed for everyone, GameRng exists) as a candidate. It is the best fit: self-chosen,
  short, social, no punishment for skipping.
- **Watch:** do not convert the daily challenge into a streak with loss. For kids 8+ a streak is an obligation
  loop.

### Failure Patterns
- **Goal drought** in the second half of a run (shop maxed, story skipped, one goal left). Present today.
- **Mid-term gap:** strong sector goals and a big run goal, but nothing named in between. Present today and
  only partly addressed in the plan.
- **Long-term fog after the win:** present today (trivial replay), addressed by 1.1 tiers.
- **Session mismatch:** meaning only lives at the 50-60 min length. Present, and made sharper by 1.0.1's harder
  bosses combined with the full run wipe.
- **Unsafe exit:** not present for quitting, but present for failing (game over late in a run).
- **Obligation loop:** absent. Keep it absent.

### Recommendations
1. **Issue:** mid-term gap. **Why it hurts:** a kid has no named 10-minute goal and no milestone to feel done.
   **Horizon:** mid. **Change:** make acts visible: an act banner at act start ("ACT 3, boss in 2
   sectors"), a small act progress bar on the starbase and the CONTINUE button ("Sector 14 · Act 3 · mini-boss here").
   **Effect:** every session has a clear "finish this act" goal. [1.1, S]
2. **Issue:** late-run game over wipes 40+ minutes. **Horizon:** long, session closure. **Change:** after game
   over, offer "RESTART ACT N" (start of the current act, gear reset to what you had at act start, -50% money)
   next to NEW GAME. **Effect:** short-session players can actually finish a run; the money penalty keeps
   stakes. [1.0.1 or 1.1, M]
3. **Issue:** goal drought after sector 10. **Horizon:** short and mid. **Change:** medals per sector (no damage,
   all kills, speed) shown on the warp screen, plus shop items unlocked by sector. **Effect:** each sector has
   optional goals of different difficulty; the starbase stays a decision. [1.1, M]
4. **Issue:** no reason to return after the win. **Horizon:** long. **Change:** tiers as planned, plus the
   UNLOCKED moment showing the next tier's new enemy silhouettes. **Effect:** the win becomes a door, not an
   end. [1.1, L, already planned]
5. **Issue:** no small daily return reason. **Horizon:** return trigger. **Change:** daily challenge on a shared
   seed, 3-5 sectors long (not a full run), its own board, no streak penalty. **Effect:** a 10-minute
   anticipation-based reason to open the game every day. [1.1 or 1.2, M]

---

## Contradictions with PLAN_1_1 (flagged)

1. **Tier unlock only by winning a full 50-60 min run.** "Each win unlocks the next" means most casual players
   and kids, who will not finish 24 sectors after 1.0.1's harder bosses, never see any 1.1 content. Suggest a
   second path: stars from medals also unlock the next tier, or Veteran opens after clearing act 3 of Cadet.
2. **Cadet "~10 basic types" removes the fun.** The son's favourite moments were the kamikazes and cloaking
   missile ships, and the plan's own principle is "keep the core". Cadet should keep a light dose of both in
   its later acts; save the elites and new tricks for Veteran+.
3. **Boss chest = "big money".** The evidence is $23-28k unspent and a maxed shop. Chests should give what money
   cannot buy (extra life, warhead tier, cosmetic, stars), with only a small money part.
4. **Money carry after a win stays broken until 1.1.** The plan schedules "shop starts fresh each tier" for 1.1;
   1.0.1 keeps the 100% carry and the trivial replay. This is a small change and belongs in 1.0.1.
5. **1.0.1 raises difficulty but keeps the full run wipe on game over.** The plan adds sector replay only for
   cleared sectors in 1.1 and has no failure softening. With bosses x2.5-x10 HP and DDA to +5, the harshness and
   the wipe arrive together in 1.0.1.
6. **Daily challenge is "a candidate, pick ~6".** It is the only healthy daily return trigger in the plan and
   reuses GameRng and the leaderboard server; it should be a pick, not a maybe.

## Top recommendations overall

| # | Recommendation | Release | Effort |
|---|---|---|---|
| 1 | Cut the money carried over after a win (fixed veteran bonus or 10-20%) so the replay is a real run | 1.0.1 now | S |
| 2 | Game over offers RESTART ACT (start of the current act, -50% money) next to NEW GAME | 1.0.1 now (or 1.1) | M |
| 3 | Show acts as milestones: act banner, "boss in N sectors", act progress on CONTINUE and the starbase | 1.1 | S |
| 4 | Keep kamikazes and cloakers in Cadet's later acts; tier unlock also via stars or act clear, not only a full win | 1.1 | S |
| 5 | Medals per sector plus shop items unlocked by sector, with boss chests giving non-money rewards | 1.1 | M |

Also worth doing in 1.1-1.2: daily challenge (short, shared seed, no streak penalty) [1.1-1.2, M]; ships with
different stats as the first identity layer [1.2, L].
