# Tuning change log

One entry per balance change: what changed, why, what we expect, when to look again and what
would make us undo it. Newest first. Numbers live in the files named here, not in this log.

## 2026-11-22 (evening): fixes from the design audits (docs/audits/, 13 design skills)
- **Win** (`Main`): the final kill holds 2.8 s (`FINALE_HOLD_SECS`, ship untouchable, bullets
  cleared) before the ending; then a VICTORY card (score/new best, time, deaths, veteran bonus,
  "harder challenges are coming"). `commit_high_score()` now runs on the ending path (sector 24
  never reached BEST RUN). Next run starts with `GameState.VETERAN_BONUS` ($2,000) instead of
  the whole bank (the son started his replay with $24k and maxed weapons in sector 2).
- **Game over card:** "SECTOR N REACHED" and "YOU KEEP $X (HALF YOUR FUNDS)".
- **Bosses:** `SECTOR_HP_POINTS` softened: 8 x4 -> x2.5, 12 x4.5 -> x3.5, 16 x5.5, 19 x7,
  22 x8, 24 x9. Mercy: each death on the sector takes 15% off the boss (max 45%), shown as
  "BOSS WEAKENED -N%" (`Boss.mercy_cut`, `GameState.sector_deaths`, solo only).
- **Escorts:** spawn beside the boss after a 1 s warning ring (`EscortMarker`), skip the 1.0.1
  pace/tough hull (`Enemy.escort`), banner "KAMIKAZES INCOMING!" when kamikazes come. Any single
  ram takes at most 75% of a full hull (`Player.RAM_CAP`).
- **Adaptive difficulty:** a window with more than 1 shield pip lost is no longer "clean"
  (shields hid every hit; shielded players climbed to the top in minutes). Repairs never below
  x1.0 while the hull is under 50%.
- **Drops:** power-ups roll only among uncapped weapons. Jackpot coins (4%) have a rainbow halo,
  are never merged, and pop "JACKPOT! +$N" with the extra-life sound.
- **Teach the boss weapon:** the run's first boss (sector 4) gives Beam +2 with "BEAM +2! HOLD IT
  ON THE BOSS" (once per run, `GameState.beam_gift_given`).
- **Friend challenges** start everyone on $400 (`CHALLENGE_START_MONEY`); before, one friend
  could start with $0 and the other with $24k.
- Tests: `AuditFixesTest` (14), `BossPhaseTest` (13), look checks `VictoryShot`, `GameOverShot`.
- **Look again:** boss sector `t` and deaths per boss in telemetry (mercy should end long walls),
  `dd` spread now that shields count, how often `run_start` follows a win.

## 2026-11-22: 1.0.1 balance pass, calmer screen, tougher enemies and bosses
Source: Yaniv's son's full win on iPhone (telemetry player 5a9d1e94, run acf8e67c, 21-22/11):
24 sectors in ~50 min, 2 deaths, never below 4 lives, DDA pinned at +3 from sector 3, bosses
dead in 3-7 s (analytic, his loadout), fps 25-36 in sectors 18-22. He said: "very fun", but
too many coins and shots, a little lag, enemies too weak, bosses very easy; shop prices fine.
- **Coins** (`Enemy._drop_money`, `Pickup`): one coin per drop again (the 20/11
  `Juice.split_coins` scatter is no longer used for enemy drops); max 10 coins on screen, a
  drop over that joins the nearest coin (`Pickup.merge_into_existing`, solo only). Coin looks:
  silver < 15, gold 15-59, sapphire gem 60+. Money totals unchanged (CoinMergeTest).
  Luck kept (Yaniv: "coins must have some randomness"): value x0.7-1.3, 4% jackpot = x3 gem,
  base scaled by 1/1.08 so the average is the same (`Pickup.roll_coin_value`); each coin pops
  sideways at a random angle.
- **Later the same day (Yaniv):** coin cap 10 -> 16; phaser max 5 -> 7 bullets (6 at L13-14,
  7 from L15, arc to 0.44 rad): the spray is the phaser's edge over the timed missiles. PerfProbe
  sector 20 L28: 4.7 ms avg, p99 7.1 ms, 83 player shots.
- **Player volleys** (`Player`): phaser max 5 bullets (from L11) and 12 volleys/s; missile
  salvo max 4. Lost bullets and rate go into per-bullet damage (stochastic rounding), so DPS
  per level is unchanged (FinaleTest checks L27). PerfProbe sector 20, weapons L28, windowed
  on the Mac: frame 13.9 -> 5.7 ms avg, p99 42.8 -> 11.6 ms; player shots 171 -> 58.
- **Pacing** (`Levels.PACE_TARGET`, `pace_for`, `tough_for`): sectors 1-5 untouched; from 6 on
  the enemy count per sector climbs to ~190 (was up to 428). Waves shrink by sqrt(pace) and are
  spaced to hit the target. Each enemy gets pace x hull and pace x money (HP and money per
  sector unchanged), plus `tough` hull: 1.0 to sector 4, 1.35 at 12, 1.6 at 24.
- **Late favourites:** from sector 18 REAPER (kamikaze) and SHADE (cloaker) weigh double.
- **Bosses** (`Boss.SECTOR_HP_POINTS`): extra hull x2.5 at sector 4, x4 at 8, x4.5 at 12,
  x6.5 at 16, x8 at 19, x9 at 22, x10 at 24 (minis and parts too). Target with the son's
  loadout: ~10 s at 4, 25-35 s from 8 on; a weaker loadout about twice that.
- **Boss phases** (`Boss._on_phase_up`, `escort_types`): the existing speed-ups at 66% / 33%
  now show a banner ("ESCORTS INCOMING!", "ENRAGED!"), shake, and call 2 / 3 escorts: grunt +
  dodger before sector 8, a kamikaze + dodgers 8-15, kamikazes 16-21, kamikazes + a cloaker
  22-24. Minis only get the banner. Escorts use randf (challenge waves stay seeded). Test
  `BossPhaseTest`.
- **DDA** (`Dda.LEVEL_MAX`): +5 (was +3); repair drops floored at x0.2.
- **Expected:** fewer, chunkier fights; no frame drops late; bosses are a real fight; money per
  sector and shop progress about the same as before.
- **Look again:** first full runs on 1.0.1 (telemetry now has the build number, a final-win
  event and real `dmg`): deaths per sector (should cluster at bosses), boss sectors' `t`,
  `dd` spread (mostly -1..+3), fps late.
- **Undo or change if:** new players die at the sector 4/8 bosses (lower the early points),
  money falls short of the shop by sector 16 (raise pace money), or sectors feel empty
  (raise PACE_TARGET from 9 on).
- **Not changed:** co-op room server has the same Levels/Enemy code, so it gets this too once
  the server build is pushed; the AI partner was not re-tuned.

## 2026-11-20: shop prices +15% (`StarbaseShop.PRICE_SCALE`, commit after 4cb6cf4)
- **Changed:** every upgrade price x1.15, rounded to 5 (shield 220 -> 255, first power level
  180 -> 205, first energy cell 300 -> 345, sidekick 1500 -> 1725). Repair (80) and torpedo
  refill (140) are exempt.
- **Why:** Yaniv's playtest on build 29: buying felt too easy once money drops scatter into
  several coins. The scatter does not add money (`Juice.split_coins` keeps the total, tested),
  so part of this is perception. The recorded runs do show a late surplus though: sectors 16 to
  20 ended with 14,000 to 38,000 unspent against 235 to 2,400 in sectors 1 to 7. Caveats: those
  runs are testers only (one to two runs per late sector), and money carries over between runs
  (50% after game over, 100% after a quit), which inflates it on its own.
- **Expected:** a player buys about one upgrade in eight fewer for the same money; early sectors
  (where money was already tight after a shop visit) feel slightly leaner; the late surplus
  shrinks but does not disappear.
- **Look again:** after the next few full runs on a build with this change. Compare
  `sector_clears.avg_money` from sector 8 on.
- **Undo or change if:** players are short of repairs or stuck under-powered at the sector 4
  and 8 bosses (deaths there go up), or the late surplus is unchanged, in which case the real
  fix is the money carry-over between runs or a steeper late ladder, not a flat scale.
- **Not changed:** the AI partner in co-op has its own price table (`AiPilot.gd`), left as is.

## 2026-11-20: adaptive difficulty added (`scripts/autoloads/Dda.gd`)
- **Changed:** new. Level -3 .. +3, judged every 5 waves. Per level: enemy shot damage 4%,
  time between enemy shots 3%, repair drop chance 20%. Easier after one struggling window (40%
  of the hull lost, or hit and down to 25%) or a death; harder after two clean windows in a row
  (no hull damage, 70%+ hull).
- **Why:** Yaniv asked for a mild nudge between waves, easier or harder by how the run is going.
- **Expected:** invisible. A struggling player gets up to 12% softer hits, 9% slower fire and 60%
  more repairs within about a minute; a strong player the reverse over two to three minutes.
- **Look again:** telemetry field `dd` on sector_complete / death / game_over events. If most
  runs sit at -3 or +3 the base difficulty is off, not the nudge; if deaths per sector do not
  move at all the steps are too small.
- **Does not touch:** wave seeds, enemy hull, score, drops other than repairs. Off in co-op, on
  the room server and in friend challenges.
- **Known limits:** not saved (a continued run restarts at 0); small base damages barely move
  after rounding (3 stays 3 at every level), so fire rate and repairs carry most of the effect
  against weak enemies.

## 2026-11-21 -- pickups another 10% bigger (Pickup.SIZE_SCALE 1.25 -> 1.375)
- **Why:** Yaniv asked for coins and bonuses 10% bigger again after seeing build 33.
- **Side effect:** the collect circle grows with the picture, so pickups are a touch easier to grab.
- **Check:** on a phone, that a scatter of coins does not look crowded. Not in a build yet.

## 2026-11-21 -- vibration everywhere (`AudioManager.haptic`, `GameState.haptics_enabled`)
- **Before:** vibration only on being hit, pickups, torpedoes, weapon and pause buttons; none in menus, none on kills; no off switch.
- **Now:** four strengths through one gate: tick 12 ms/0.35 (every Button, wired automatically), light 20/0.5, medium 45/0.75, heavy 95/1.0. New kicks: heavy kill (size >= 108) medium, combo callout light (medium from tier 2), boss death heavy plus a medium per follow-up blast, big pickups (power, full repair, 1UP, wingman) medium. Ordinary kills stay silent on purpose: a buzz per grunt would be constant.
- **Gate:** a weaker or equal vibration within 70 ms of, or during, another one is dropped.
- **Setting:** SETTINGS > VIBRATION: ON/OFF, saved in settings.cfg (`feel/haptics`), default on.
- **Check on a real phone:** that the four strengths feel different on iPhone, and that boss death is a rumble, not a rattle. Test `HapticsTest.tscn` (13).

## 2026-11-21 -- torpedo: stronger, and a bigger button in a better place
- **Why:** Yaniv: "I need a better place for the torpedo, make its base damage stronger and also the other levels, now it is very weak."
- **Damage:** 24 / 34 / 46 / 60 -> 45 / 65 / 90 / 120. Before, a stock torpedo could not kill a mid-game tank (16 hull x about 1.8).
- **Bosses:** take 60% of the blast (27 / 39 / 54 / 72, was 24-60), so the gain against them is +12 to +20%. Ten level-3 torpedoes = 720 of a late boss's roughly 1,600.
- **Button:** wheel and torpedo swapped pockets. Wheel in the corner; torpedo 38% bigger, up and inward of the wheel. A thumb sliding from M to the torpedo now crosses P or B and switches weapon on the way.
- **Not changed:** prices, ammo, blast radius. If torpedoes now feel too cheap, raise the refill (140) first.
- **Check on a phone:** reach of the torpedo with the firing thumb, and accidental torpedoes when sliding off the wheel between P and B.

## 2026-11-21 (second pass) -- torpedo 120 / 170 / 230 / 300, bosses take half
- **Why:** Yaniv compared it with the guns: a 2-missile volley (26-34, about three a second) did almost what the 45-damage torpedo did. A 3-missile volley does 48-63 to a boss.
- **Now:** 120 / 170 / 230 / 300 to ordinary enemies (toughest hull about 80, so the blast kills them all); bosses and parts take 50% = 60 / 85 / 115 / 150.
- **Scale:** stock torpedo on boss 1 (320 hull) = 19%. Ten level-3 torpedoes on a late boss (about 1,600) = 94%, after roughly 14,000 credits of bays and warheads.
- **Watch:** boss 1 with two stock torpedoes (38% of it), and whether the 140 refill is now too cheap.

## 2026-11-21 -- Iron Tortoise: readable shell, softer fight
- **Why:** Yaniv: hardest boss in the game, and "I never knew it had plates, I always shoot it as a single unit, it's very unclear". Stats (his real plays): sector 8 = 15 deaths, 133 s to clear against about 83 s for its neighbours.
- **Cause:** the three plates were purple-grey on a purple body with no cue, and until all three are gone the core takes 15%. So most of his fire did almost nothing.
- **Clarity:** plates are amber with pulsing target brackets and an always-on health ring; "BREAK THE SHELL PLATES!" when the boss arrives and again after repeated blocked hits; "SHIELDED" on a blocked hit; the boss bar is steel blue and reads "IRON TORTOISE · SHELL 3" while plates stand; missiles no longer lock onto a shielded core.
- **Softer:** plates 75 -> 55 hull; turret cooldowns 2.4 -> 3.0 and 3.2 -> 4.0 s; speed-up when the shell cracks x1.6 -> x1.3. Must-destroy hull at sector 8: about 715 -> 645.
- **Check:** sector 8 clear time and deaths after the change. The mini-boss Tortoise at sector 10 gets the same changes.

## 2026-11-21 (second pass) -- Iron Tortoise: the shell takes the hit
- **Why:** after the readable-plates build Yaniv: "still no idea how to hit the plates directly, with missiles for example". Shots fly straight up, the boss drifts, the side plates sit 74 px off centre and after the front plate dies a centred ship hits the shielded core. Aiming at a plate was a puzzle.
- **Now:** a hit that lands on the core while plates stand goes, in full, to the weakest plate (leftover spills to the next plate, then the core). Shooting the boss anywhere breaks the shell plate by plate. The 15% sliver rule is gone (`SHIELDED_CORE_MUL` unused).
- **Also:** missiles strongly prefer a shell plate (-400 on the target score); the blue boss bar shows shell hull while it holds; banner is "BREAK THE SHELL!"; the "SHIELDED" callout is removed.
- **Effect on difficulty:** all fire is now effective, so the fight is clearly easier than before on top of the softening. If it becomes too easy, raise plate hull (55) first.
