# Skybreaker audit: flow, fairness and frustration, perceived randomness (22/11/2026)

Scope: the game as it is in 1.0.1 (local build 40, TestFlight) plus the 1.1 tier plan (docs/PLAN_1_1.md).
Sources: docs/audits/AUDIT_CONTEXT.md, docs/PLAN_1_1.md, docs/TUNING_CHANGELOG.md (22/11 entry) and the code
in scripts/ (Boss.gd, Enemy.gd, Pickup.gd, Levels.gd, EnemySpawner.gd, Player.gd, autoloads/Dda.gd,
autoloads/GameRng.gd, autoloads/GameState.gd, autoloads/AudioManager.gd). No code was changed.

Method: three skills from ~/.agents/skills, each applied with its own process and response structure:
game-design-flow-audit, game-design-fairness-frustration-audit, game-design-perceived-randomness-audit.

## Numbers this audit relies on (computed from the code, 1.0.1)

Boss core HP = base x lerp(1.0, 1.6, sector) x `Boss.SECTOR_HP_POINTS`. Parts (Tortoise plates) use the same ladder.

| Sector | Boss | Core HP before 1.0.1 | Core HP in 1.0.1 | Factor |
|---|---|---|---|---|
| 4 | Hornet Queen | 345 | 863 | x2.5 |
| 8 | Iron Tortoise | 449 (+ plates) | 1,798 (+ plates ~280 each) | x4 |
| 12 | Hive Mother | 1,004 | 4,517 | x4.5 |
| 16 | Crystal Prism | 1,461 | 9,496 | x6.5 |
| 19 | Void Reaper | 1,984 | 15,871 | x8 |
| 22 | Null Archon | 2,477 | 22,289 | x9 |
| 24 | Herald (x0.75) then Skybreaker | ~5,300 total | ~53,000 total | x10 |

REAPER (kamikaze) per sector, from `Enemy._configure` + `_apply` scaling (hp_mul x pace x tough, contact x lerp(0.85, 1.8)):

| Sector | REAPER hull before 1.0.1 | REAPER hull in 1.0.1 | Ram damage | Player hull |
|---|---|---|---|---|
| 8 | ~10 | 12 | 17 | 20 (fixed) |
| 12 | ~13 | 23 | 20 | 20 |
| 16 | ~15 | 36 | 22 | 20 |
| 22 | ~17 | 59 | 27 | 20 |
| 24 | ~18 | 79 | 30 | 20 |

Rams at or above `HEAVY_HIT_BASE` (8 x damage mul) cost two shield pips; with one pip left the hull takes half.
Stock ship has 1 pip (`Player.max_shield = 1`), shop goes to 6. So from sector 12 a REAPER ram on a ship with no
shield upgrades is a full-hull kill; with one pip it takes 10 to 15 hull.

---

## 1. Flow audit (game-design-flow-audit)

### Audit Target
- The full 24-sector run in 1.0.1 (challenge curve, boss pacing, shop curve), the replay after a win, and the
  1.1 tier ladder (Cadet to Skybreaker) as planned.
- Player segments: (a) strong kid, the son (maxed shields and speed by sector 9-10, DDA pinned at max);
  (b) the new or weaker player (kids 8+, casual adults), represented by Yaniv's own Tortoise data
  (15 deaths, 133 s at sector 8, TUNING_CHANGELOG 21/11); (c) the returning winner (starts the next run with $24k).
- Timeline: first 5 minutes, sectors 1-8, midgame 9-15, endgame 16-24, post-win replay, tier 2 entry.

### Flow Curve Summary
- 1.0 shape (evidence): a gentle start, then skill pulls ahead of challenge from about sector 9 and never comes
  back. Bosses were 3 to 7 s events, shop maxed, $23-28k unspent, DDA pinned. The son still said "very fun",
  so the core loop carries a flat curve. That is the strong core: moment-to-moment shooting, kamikazes, cloakers.
- 1.0.1 shape (predicted): the wave curve is better (fewer, chunkier enemies, a calmer screen), but the boss
  curve now climbs 2.5x to 10x on a fixed ladder that was fitted to one loadout (the son's). For him the curve
  becomes "flat waves, then a 25-35 s boss". For weaker players it becomes "flat waves, then a wall" at sector 8,
  and the walls get taller every act. The difficulty mostly rises as stat inflation (HP x pace x tough x boss
  ladder), not as new demands. The skill's warning applies directly: raw stat inflation breaks flow worse than
  richer decision-making does.
- 1.1 shape (planned): the right structural answer. Tiers move the "new demand" axis (elites, new enemy tricks,
  boss phases) instead of only HP. The risk is that tier 2 starts with eight sectors the player has already
  mastered, and that tier HP knobs stack on top of the 1.0.1 boss ladder.

### Phase Breakdown

| Phase | Key challenge | Expected player skill | Likely state |
|---|---|---|---|
| First 5 min (S1-3) | Grunts, dodgers, slow fire (`EARLY_FIRE_MUL` 2.4), 26-55 enemies per sector | Learning to move and fire, fire wheel | Flow for most; slight boredom for the son |
| S4 boss (Hornet Queen) | 863 HP, soft bullets (x0.6), 2 escorts (grunt + dodger) | Low weapon levels (soft cap 7) | Flow; new players will take roughly 20-30 s, fine as a teaching fight |
| S6-8 | Pace starts, tough hull 1.09-1.18, bomber fans, first mini-boss | Shop habit forming | Flow for the son, rising anxiety for weaker players |
| S8 boss (Iron Tortoise) | Core 1,798 + plates ~280 each, kamikaze + dodgers at 66% and 33% | Plate rule just made readable 21/11 | Son: flow (12-28 s). Weaker: anxiety. This was the hardest boss before it got x4 |
| Midgame S9-15 | HP x pace (1.4-1.7) x tough (1.2-1.4), armed variants (rings) | Son caps shields/speed by S9-10 | Son: boredom between bosses (no new shop decisions). Weaker: grind |
| Endgame S16-24 | REAPER 36-79 hull, rams 22-30, REAPER/SHADE weighted double from S18, bosses 9.5k-53k | Son: maxed. Weaker: under-shielded | Son: flow at last (bosses are a fight). Weaker: anxiety and long retries |
| Post-win replay | Start with all money (100% carry), maxed in S2 | Full mastery | Boredom (evidence: "trivial") |
| 1.1 tier 2 entry | Same map, +elites, shop reset with small bonus | Mastery of S1-8 | Boredom risk for the first 10-15 min of every new tier |

### Critical Breakpoints
1. **Sector 8, Iron Tortoise at x4.** The one boss with hard data against it (15 deaths and 133 s for Yaniv
   before the 21/11 softening) now has 4x core and 4x plate hull. The softening ("all fire now effective",
   plates 75 to 55) was then multiplied away the next day. Flow breaks here for every non-expert player, and
   it is the first moment the game punishes a weak loadout hard. It is also the first boss with kamikaze escorts.
2. **The long third phase of every boss.** Fire cadence goes 0.85 to 0.55 to 0.35 s (`Boss._update_firing`)
   at 66% / 33%. The last third of the HP bar is the densest bullet phase, and with x6.5 to x10 HP it is now
   the longest stretch of real time too. A weaker player spends 30-60 s at the boss's peak cadence, with
   kamikazes, which is the anxiety peak of the run.
3. **Sector 9-10 cap point for strong players.** Shields and speed max out, money piles up ($23-28k) and the shop
   stops offering decisions. Nothing new enters the skill demand until the S18 favourites weighting. 1.0.1 adds
   HP, not decisions, so the midgame stays flat for exactly the player who reached it.
4. **The win screen to the next run.** 100% money carry means the replay is trivial (evidence: maxed in S2).
   1.0.1 adds `won_once` but does not change the carry, so every 1.0.1 winner meets the same boredom cliff
   until 1.1 ships.
5. **1.1: start of tier 2 (Veteran).** Shop resets, which is good, but the first 8 sectors are content the player
   just cleared. If the elites and new types are placed where the base map places their parents (armed variants
   start at S8-16 in `ARMED_TABLE`), the new demands arrive late and the first 15 minutes of each tier are a
   victory lap.

### Skill vs Challenge Analysis
- **Mechanical execution (dodging, aiming):** well supported early (slow fire, light volleys to S7, telegraphed
  beams, ring markers on armed variants). Late, the main new mechanical demand is the kamikaze, which the son
  loves. Good.
- **Tactical judgment (target priority):** the best part of the late game (kill the REAPER before the boss,
  wait out the SHADE cloak). 1.0.1 raises REAPER hull 2.5x to 4.5x (36-79 from S16), which turns a priority
  decision ("kill it first") into a DPS check ("can I even kill it in time"). The code comment still says
  "squishy enough that focused fire kills it before impact"; with the new multipliers that is only true for
  strong loadouts.
- **Strategic planning (shop):** under-used. It is solved by S9-10 for strong players, and for weak players the
  answer to every boss is "buy more damage", which is one decision repeated.
- **System comprehension:** bosses are mostly "shoot the big thing"; the Tortoise shell was the one rule and it
  was simplified away. Fine for kids, but it leaves HP as the only knob.
- **Attention management:** better in 1.0.1 (coin cap 16, phaser max 7 bullets, missiles max 4, fps fixed).
  Phase changes now stack shake + banner + immediate volley (`_fire_timer = 0.4`) + escorts in the same second,
  which is an attention spike at the moment the player should read new threats.
- **Adaptive difficulty does not track skill for shield players.** `Dda.judge` counts only hull damage
  (`Player._take_damage` calls `note_hull_damage(remaining)` after shields). A player with 3+ pips has clean
  windows almost always and climbs to +5 in about 10 windows (around 3-4 minutes), the same as the 1.0 evidence
  of "pinned from sector 3". At +5 the damage step is nearly meaningless to them because pips count hits, not
  damage. So DDA cannot raise challenge for the strong player and, because it never touches boss HP or ram
  damage, it cannot lower the boss wall for the weak one.

### Segment Sensitivity
- **Strong kid:** 1.0.1 helps most at bosses (25-35 s fights are a real fight) and late (more REAPER/SHADE).
  The midgame stays flat and the replay stays trivial. DDA adds almost nothing.
- **New / weaker player:** 1.0.1 is a net risk. Sectors 1-5 are untouched, then the HP ladder and the boss ladder
  rise faster than a weak player's DPS, with no catch-up. The changelog's own estimate ("a weaker loadout about
  twice that") assumes half the son's DPS; a kid who never buys the beam may have a quarter, which means
  60-140 s per late boss attempt, and a death restarts the whole sector including the boss at full HP.
- **Returning winner:** boredom until 1.1.
- **1.1 tiers:** Cadet is the only entry for new players. If Cadet inherits the 1.0.1 base unchanged, new
  players get the harder curve, not the "calmer, simpler" Cadet the plan describes.

### Recommendations
1. **Issue:** boss HP ladder is fitted to the son's loadout and is now the main flow-breaker for everyone else.
   **Cause:** `SECTOR_HP_POINTS` is a fixed multiplier by sector, not by expected or actual DPS.
   **Change:** [1.0.1 now] lower the early points before release (S8 x4 to about x2.5, S12 x4.5 to about x3.5) and
   keep the late points; add a per-attempt boss discount (each death in a boss sector takes 15% off that boss,
   up to 45%, shown as "BOSS DAMAGED: -15%"). [1.1] Cadet uses about half the 1.0.1 boss ladder; Skybreaker
   tier uses the full one. **Expected effect:** removes the S8 cliff, keeps 25-35 s fights for strong players.
2. **Issue:** DDA is blind to shields and pinned for strong players.
   **Cause:** only hull damage is counted; the effects (damage +20%) do not matter to a pip shield.
   **Change:** [1.0.1 now] count each shield pip lost as hull damage (for example 25% of max hull per pip) in
   `judge`. [1.1] let the upper DDA levels act on something shield players feel: wave size, elite chance or
   escort count, not shot damage. **Expected effect:** DDA spread lands in the -1..+3 target the plan wants to measure.
3. **Issue:** midgame (S9-15) has no new demands for strong players. **Cause:** shop solved, new types come at S18.
   **Change:** [1.1] in each tier introduce that tier's new trick in act 1-2 (S3-8), not late; move one late
   favourite (SHADE or HUNTER) earlier in Veteran. **Expected effect:** the "you can stretch a bit further"
   signal returns in the middle of the run.
4. **Issue:** replay after a win is trivial. **Cause:** 100% money carry. **Change:** [1.0.1 now] cap the money
   carried after a win (for example $3,000) until 1.1's fresh-shop-per-tier exists. **Expected effect:** the
   second run has a curve again.
5. **Issue:** tier 2+ starts with mastered content. **Change:** [1.1] let a tier start at the first sector that
   has a new trick, or offer sector select for tiers already won, and make S1-4 of Veteran shorter.

### Minimal Fix
- Before 1.0.1 ships: soften `SECTOR_HP_POINTS` at 8 and 12 and add the per-death boss discount. One table edit
  and about ten lines in `Boss._configure`, with the existing BossPhaseTest extended.

---

## 2. Fairness and frustration audit (game-design-fairness-frustration-audit)

### Audit Target
- (a) The 1.0.1 boss fights (x2.5 to x10 HP, phase escorts, "ENRAGED!") and the death-restart loop around them.
- (b) Kamikaze (REAPER) and cloaker (SHADE) escorts at boss phase changes, and REAPERs in late waves.
- (c) The hidden systems that touch survival: DDA repair scaling, power drop rolls.
- Player segment: weaker players and kids first; the strong kid second.
- Observed complaint or risk: the son said bosses were too easy and loved kamikazes. The risk is that the fix
  for him produces "this boss is impossible" for everyone else, and kamikazes that feel like ambushes.

### Fairness Assessment
- Overall: **Questionable** for 1.0.1 (Fair for the strong kid, trust fragile for weaker players).
- Why: the threats are readable (banners, telegraphed beams, ring markers, the Tortoise shell UI), and there is
  real counterplay. But two things push toward unfair for a weak player: a long, punishing retry loop around
  sponge bosses, and a late kamikaze that one-shots an unshielded ship while being much harder to kill than
  its design intent.

### Frustration Profile
- **Attrition frustration at bosses:** not "I got cheated" but "this takes forever and one mistake sends me
  back". Death reloads the sector (`Main._on_player_died`), the boss enters at 35% of the sector
  (`_boss_spawn_time = dur * 0.35`), so each retry replays 25-42 s of waves and then the full boss HP. At S24 that
  is about 53,000 HP across two bosses per attempt.
- **Ambush frustration from escorts:** at each phase change the boss fires an immediate volley (`_fire_timer = 0.4`),
  the screen shakes (10, 0.35 s) and 2-3 escorts spawn just above the top edge (`y = -70 to -130`) at random x.
  Kamikazes then pass behind the boss body (boss sits at y 200 with a 320-480 px hull), so the player's shots are
  likely absorbed by the boss until the REAPER clears it, leaving a short kill window. At S16-21 all 3 escorts
  at the 33% phase are REAPERs (`Boss.escort_types`), each with 36-59 hull and a 22-27 ram.
- **Low-grade suspicion from hidden helpers:** repairs fall to x0.2 at DDA +5 and power-ups sometimes turn into
  money for reasons the player cannot see (see section 3).

### Attribution Diagnosis
- Boss sponge: likely player sentence, weaker player: "My guns are too weak, I need to grind, but I can't grind."
  External (the boss), stable (it is the same every attempt), partly controllable only through the shop, and the
  shop is reached only by clearing the sector. That is the frustration-to-quit pattern: repeated failure plus a
  stable external attribution.
- Kamikaze at 33%: "It came out of nowhere and killed me." External, unstable, uncontrollable in the moment.
  The son's version is different ("deadly fun") because he has 6 pips and the DPS to kill a 59-hull REAPER in
  its window. For him it is internal and controllable, so fair.
- Iron Tortoise: after the 21/11 fixes the cause is understandable ("break the shell"), which is good; the x4
  HP brings back "it never dies" without any new clarity problem.

### Randomness Diagnosis
- Combat itself is low-randomness and seeded per sector (`GameRng.seed_sector`), so a retry of a sector meets
  the same waves. That is a fairness strength: failure can be learned. Escort positions use `randf`, but the
  REAPER tracks the player's x (`movement = chase`, strafe 0.7 x speed), so spawn position barely matters.
- The randomness that touches survival is hidden and contextual: repair drops scaled by DDA and power-ups that
  can turn into money. These are low-stakes per roll but land at moments of need (see section 3), which is where
  "the game is withholding" stories start.

### Flow Diagnosis
- Challenge exceeds skill sharply at S8 and from S16 for players below the son's loadout, with no teaching beat in
  between: the only new skill the late bosses ask for is "more DPS".
- Repetition at bosses produces punishment more than learning, because the boss patterns are short cycles of
  three (`_pattern_idx % 3`) that are learned in the first minute; extra HP only repeats them.
- DDA cannot cushion this: its levers (12% softer shots, 9% slower fire, more repairs) do not touch boss HP, ram
  damage or the retry length, and it reacts during bosses only every 5 waves, which is about 45 s
  (`_boss_wave_interval` = max(3 x interval, 9 s)).

### Root Causes
- Punishment and pacing combined: long retry cycle + low learning value + HP as the only lever.
- Control: kamikaze hull raised 2.5x to 4.5x by pace x tough multipliers that were meant for wave enemies,
  while its ram (22-30) already exceeds the fixed 20 hull.
- Clarity at phase changes: four signals in the same second, and the 33% banner says "ENRAGED!" without naming
  the kamikazes that come with it.

### Recommendations
1. **Problem:** boss retries are long and identical. **Why it feels unfair:** each death erases all progress on a
   10x boss. **Change:** [1.0.1 now, S] per-death boss discount (see flow rec 1), and [1.1, M] restart a boss
   sector at the boss (checkpoint) instead of at sector start. **Expected emotional effect:** "one more try" instead of "not again".
2. **Problem:** kamikaze escorts feel like ambushes. **Change:** [1.0.1 now, S] exclude escorts from the
   pace/tough hull multipliers (or cap REAPER hull at the old ladder value), delay escorts 1.0-1.5 s after the
   banner, spawn them beside the boss rather than behind it, and show a short marker at their entry x (the
   mega asteroid already has an alert system, `_show_warning`). Change the 33% banner to name them ("KAMIKAZES!").
   **Expected emotional effect:** same deadly-fun threat, but the player authors the outcome.
3. **Problem:** a REAPER ram kills an unshielded ship from full hull from S12 on. **Change:** [1.0.1 now, S] cap
   contact damage from a single enemy at about 75% of max hull, or [1.1] gate REAPERs in Cadet until the shop has
   offered a second shield pip. **Expected emotional effect:** a ram is a punishment, not an execution.
4. **Problem:** the phase change stacks shake, banner, volley and escorts. **Change:** [1.0.1 now, S] skip the
   immediate volley when escorts are called, or delay it until the banner is gone. **Expected effect:** the
   phase change reads as a warning, then the threat.
5. **Problem:** boss rewards did not grow with the fight. A 10x fight pays the same 600 money plus one power-up.
   **Change:** [1.1] the planned reward chest; in [1.0.1] at least scale the score reward with the HP ladder so
   leaderboards credit the longer fight. **Expected effect:** effort and reward line up again.

### Minimal Fix
- Exclude boss escorts from pace/tough hull, delay them 1 s with a marker, and give each boss attempt a visible
  15% discount after a death. All three live in `Boss._on_phase_up` and `Boss._configure`.

---

## 3. Perceived randomness audit (game-design-perceived-randomness-audit)

Systems in scope: coin luck and jackpots, coin merge, health / power / torpedo drops, adaptive difficulty, boss
escorts, seeded waves and friend challenges, plus the 1.1 plan (reward chests, daily challenge, medals).

### System Read
- **Coin value** (`Pickup.roll_coin_value`): each money drop is base x 0.7..1.3, and 4% of drops are x3,
  with the base divided by 1.08 so the average is unchanged. Base already includes pace (x1.4 to x2.4 from S9).
  Coin look by value: silver under 15, gold 15-59, gem 60+. Sound: the "big coin" flourish at 30+
  (`AudioManager.COIN_BIG_VALUE`). No value popup on pickup.
- **Coin merge** (`Pickup.merge_into_existing`): with 16 coins on screen, a new drop adds its value to the
  coin nearest the kill, which grows and can change metal.
- **Drops** (`Enemy._maybe_drop_pickup`): money rolled on its own; then one roll for health (70% small / 25% medium
  / 5% full), power or torpedo. A power drop picks one of three weapons at random; if that weapon is at the
  sector soft cap (3 + sector) it pays money instead, even if the other two weapons are below the cap.
  Repair chance is multiplied by DDA (x1.6 at -3 down to x0.2 at +5). Boss drops are fixed (full repair, power
  for the weakest weapon, torpedo, 600 money). All drop rolls use the global RNG, not the seeded one.
- **Adaptive difficulty** (`Dda.gd`): hidden, steps every 5 waves, -3..+5. Not saved, off in co-op and challenges.
- **Boss escorts:** fixed types per sector band, random x at the top edge, global RNG.
- **Seeded waves** (`GameRng`): per-sector seed from the run seed. Wave timing, sizes, types, positions,
  asteroids, starbase visits (45% on normal sectors, guaranteed before a boss), extra life (12%) and sidekick
  (22%) bonuses and armed variants are seeded; combat noise and drops are not.
- **Not random:** boss HP, patterns (fixed cycle of 3), enemy hull, shop prices, DDA steps.

### Player Expectation Read
- Coins: players expect "gem = special". In practice gems become ordinary late (S20 pace ~1.94 turns a 50-base
  bomber coin into ~97, always a gem; merged coins are gems too), so the 4% jackpot is visually identical to a
  normal late coin, and the big-coin flourish plays on most late coins. Yaniv wanted coins to "have some
  randomness"; the player will not perceive any of it. The ±30% spread is invisible noise without a number shown.
- Power drops: players expect a power-up to be a power-up. "It turned into a coin" while my missile is still low
  reads as "the game gives me what I do not need". The rule (rolled weapon is capped) is invisible.
- Repairs: a strong player who takes a rare big hit late will expect a repair soon and get one fifth of the
  normal chance (DDA +5). That is the classic "the game knows and withholds" moment, and here it is literally true.
- Friend challenges: players are told it is the same game (same seed). They will expect the same power-ups and
  repairs. Drops are not seeded, so one player can get 2-3 more power-ups in the first sectors, which changes
  DPS for the rest of the run.
- Sector retries: players will notice the waves are identical. Good: it supports "I learned it".

### Perceived Fairness Risk
- Most likely frustration story, weaker player: "Every time I need health I get coins, and my power-ups turn into
  money." (DDA repair scaling at the strong end, soft-cap money swap at the weak end.)
- Most likely story in challenges: "My friend got lucky drops, that's why they won." Plausible and partly true.
- Coin luck is perception-safe in the bad direction (no one will feel robbed) but fails in the good direction:
  the jackpot exists for excitement and generates none.
- Merge: a merged gem that falls off the bottom loses 5-10 kills of money in one miss. Rare with the magnet, but
  it is a streak-like loss the player will remember.

### Randomness Placement
- Coins and drops: output randomness on reward after the kill, low stakes, frequent. Healthy placement for
  excitement, as long as it is visible.
- Power drop weapon choice: output randomness on a mid-stakes outcome, plus a hidden rule that converts it.
  The riskiest placement in the drop system.
- Escorts and waves: input randomness (the player sees them and reacts). Escort position is nearly irrelevant
  because REAPERs home on x. Supports skill.
- DDA: hidden, continuous, between waves, never mid-fight. Placement is good; the issue is what it moves (repairs).
- 1.1 boss chest ("guaranteed drop: warhead tier, extra life, or free weapon level"): if random, it is output
  randomness on the biggest reward in the game, right after the hardest effort.

### Competence and Agency Read
- The player's actions resolve predictably: shots, damage and boss patterns are not random. Competence is safe.
- Agency is weak around drops: no way to steer which power-up drops, no way to know why one became money.
- Seeded sector retries are the strongest agency feature in the game. Protect them in 1.1 (tier must be part of
  the seed, as the plan already notes).

### Risk Diagnosis
1. **Invisible jackpot.** The 4% x3 coin has no unique look, sound or number, and gems are the default late.
   Expectation mismatch in the positive direction: wasted excitement, and Yaniv's intent is not delivered.
2. **Power-up turns into money while another weapon is still under cap.** Hidden rule plus moment of need:
   the "withholds what I need" story.
3. **DDA repair scaling at +5 (x0.2).** True withholding at the moment a strong player is hurt; and because DDA is
   blind to shields (section 1), most shielded players sit at +5 all game.
4. **Unseeded drops in friend challenges (and the 1.1 daily challenge).** The "same game" promise is broken in a
   way players can see and argue about.
5. **1.1 chest as a random pick** after a 60-90 s boss: high-stakes output randomness; a "free weapon level" on a
   maxed weapon or a life at max lives would feel like a dud.

### Recommendation
Must fix:
- [1.0.1 now, S] Power drop: roll only among weapons under the soft cap (weighted to the weakest), and drop money
  only if all three are capped. Same economy, removes the "withholds" story.
- [1.0.1 now, S] Repairs: let the DDA repair multiplier apply only while hull is above 50%; below that use at
  least x1.0. Pity by context, not by hidden level, and not exploitable in any useful way.
- [1.0.1 now, S] Jackpot: give the 4% coin its own look (rainbow or star coin, not the gem), its own sound and
  a "+$value" popup; or, if that is too much now, drop the ±30% spread (nobody can see it) and keep only a
  visible jackpot. Re-base the metal thresholds by sector (relative to the sector's average coin) so silver /
  gold / gem keep meaning something late.
- [1.1, M] Challenges and daily challenge: draw drop rolls from a second seeded stream per sector (indexed by
  kill count), so two players killing in a similar order get the same drops. Include tier in the seed.
- [1.1, S] Boss chest: show three options and let the player pick one (choice injection), filtered to useful ones
  (no weapon level on a maxed weapon, no life at max lives).

Optional polish:
- [1.0.1, S] Merged coins: never fall off-screen (or get a stronger magnet), since they hold many kills' worth.
- [1.1, S] Medals are deterministic: keep them that way; they are the counterweight to drop luck.
- Escort positions and wave seeds are perception-safe as they are; no change needed beyond the telegraph in
  section 2.

---

## Top recommendations overall

| # | Recommendation | When | Effort |
|---|---|---|---|
| 1 | Soften the boss ladder early (S8 x4 to ~x2.5, S12 to ~x3.5) and add a visible per-death boss discount (-15%, max -45%) | 1.0.1 now | S |
| 2 | Boss escorts: no pace/tough hull, 1-1.5 s delay with entry marker, spawn beside the boss, banner names kamikazes; cap single-hit ram at ~75% of hull | 1.0.1 now | S |
| 3 | DDA counts shield pips lost; repairs never scaled below x1.0 while hull is under 50%; power drops roll only uncapped weapons | 1.0.1 now | S |
| 4 | Cadet tier uses about half the 1.0.1 boss ladder and gates REAPERs until 2 shield pips are on offer; each tier's new trick appears by S3-8; boss-sector checkpoint | 1.1 | M |
| 5 | Make luck visible and fair: distinct jackpot coin + popup now; seeded drop stream for challenges / daily; boss chest as pick-1-of-3 | 1.0.1 (jackpot S) / 1.1 (seeding M, chest S) | S-M |

Also worth doing now (S): cap money carried after a win until 1.1's shop reset exists.

## Risks in the 1.0.1 balance numbers
- **Boss HP x10 is fitted to one player.** The targets in the changelog ("25-35 s from 8 on, a weaker loadout about
  twice that") assume half the son's DPS. A kid without beam upgrades may have a quarter: 60-140 s per late boss
  attempt, and a death restarts the sector with the boss at full HP. DDA does not touch boss HP.
- **Sector 8 is the most likely new churn point:** the boss with 15 recorded deaths for Yaniv is now x4.
- **Kamikaze escorts:** REAPER hull is x2.5 to x4.5 of its old value from S12 (pace x tough apply to escorts too),
  the ram (20-30) exceeds the fixed 20 hull from S12, and escorts arrive in the same second as an immediate boss
  volley and screen shake, partly hidden behind the boss body. Fair for a 6-pip player, an ambush for a 1-pip one.
- **DDA +5 changes little for strong players** (shield pips ignore the damage step) and will read as pinned again,
  so the telemetry target "dd mostly -1..+3" will likely fail for reasons unrelated to base difficulty.
- **Boss reward is flat** (600 money, one power-up) while fights are 3-10x longer.
- The changelog's own undo trigger ("new players die at the sector 4/8 bosses") needs new-player telemetry that
  will not exist before release; the S8 softening is cheaper to do now than to measure later.
