# Skybreaker: context for design audits (22/11/2026)

Game: Skybreaker, mobile portrait vertical shoot-'em-up (Godot). Solo dev Yaniv. Free, no ads, no IAP.
1.0 on Google Play; Apple review pending. Audience: kids 8+ and casual/arcade adults.
Read for details: ~/Skybreaker/CLAUDE.md (systems), ~/Skybreaker/docs/PLAN_1_1.md (replayability plan),
~/Skybreaker/docs/TUNING_CHANGELOG.md (balance history), ~/Skybreaker/GAME_DESIGN_DOC.md (original design, partly stale).

## How it plays today
- 24 sectors in 6 acts, ~50-60 min for a full run. Sector = ~60-120 s of waves; bosses at 4, 8, 12, 16, 19, 22,
  24 (pair); mini-bosses (earlier bosses returning) at 6, 10, 14, 17, 21, 23; meteor showers, mega asteroids.
- 18 enemy types incl. REAPER (kamikaze), SHADE (cloaks), HUNTER (homing missiles), BEAMER, JINKER (dodges shots).
- Weapons: Phaser (spray), Plasma Beam (boss killer, drains charge), Homing Missiles; torpedo button; fire wheel.
  Levels 1-30 per weapon bought in the Starbase shop between sectors; shield pips, thrusters, energy cells,
  torpedo bay, sidekick, repair. Coins drop from enemies (now 1 per kill, silver/gold/gem, luck +-30%, 4% jackpot).
- Lives (3, max 5); death restarts the sector with gear kept. Game over = run wiped, 50% money lost.
  WIN = all 24 sectors: ending cutscene, back to the start screen, money kept 100% (so replay starts rich).
- Story: slide cutscenes with an English narrator after sectors 5, 10, 15, 19, 21 and an ending (10 s clips).
- Adaptive difficulty (hidden), -3..+5. Online: weekly/all-time leaderboard, friend challenge codes (same seed),
  co-op (2 players or AI partner). Telemetry: anonymous events.

## Evidence: Yaniv's son's full win (telemetry, 21-22/11, on build 35)
- 24 sectors in ~50 min of play, 2 deaths, never below 4 lives, hull mostly full.
- Adaptive difficulty pinned at its max from sector 3 to the end.
- Bosses died in ~3-7 s to his loadout (analytic). Shield/speed caps by sector 9-10; $23-28k unspent late.
- New run after the win started with $24k -> maxed weapons in sector 2 (trivial).
- Frame rate fell to 25-36 fps in sectors 18-22 (lag).
- What he said: "very fun". Too many coins on screen, shots too fast, a little lag, enemies too weak, bosses
  very easy. Shop costs OK (nearly full shop by the end). Kamikazes and the cloaking missile ships were the
  deadly fun ones. He skipped the story completely and had no idea what it was about.

## Already changed in 1.0.1 (local build 40, on TestFlight)
Calmer screen (coin cap, phaser max 7 bullets, missiles max 4, same DPS), fewer but tougher enemies from
sector 6, bosses x2.5..x10 HP with escorts + "ENRAGED!" at 66%/33%, DDA to +5, more kamikazes/cloakers late,
lag fixed, 19-language translation in progress.

## Plan for 1.1 / 1.2 (docs/PLAN_1_1.md)
4 tiers (Cadet/Veteran/Ace/Skybreaker) unlocked by winning, each with new enemies, elites, bigger bosses,
story chapter; calmer screen in low tiers; unlocks (ships, weapons, medals, sector replay, daily challenge);
boss reward chests; story as in-flight radio lines.
