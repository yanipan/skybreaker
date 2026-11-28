# Finale locks: "Free the giant" (28/11/2026)

THE SKYBREAKER (Boss.Type.FINAL, sector 24) now fights the way the story tells it (STORY_RACE2 section 5,
BOSS_BIBLE 2.8): the four gold locks painted on `finalboss.png` are the enemy, the giant is the victim.

## Current state (last round 28/11, after the kid panel): the fourth lock IS the victory

Later sections keep the history of each round; where they disagree, this section wins.
- **No open-core finish.** The four locks carry the whole fight: each holds a quarter of the old hull (31,680 solo =
  4 x 7,920; any rounding remainder goes on the last lock in spill order, upper right). The giant keeps a token 1,
  stays shielded and is never hit. The hit that breaks the last lock ends the fight.
- **Victory = the normal boss death** (`Boss._die`, once): score 3000, the same drops, `defeated`, the sector end and
  the ending cutscene (Main's finale hold, then the ENDING) exactly as before. Display only: no blasts and no
  DESTROYED!; gold bursts at the four locks, the giant fades away and rises gently, THE GIANT IS FREE! where
  DESTROYED! stood, and Main's end card says THE GIANT IS FREE! instead of BOSS DEFEATED! (`Boss.victory_card_text`).
- **Talk window:** the defeat line already replaces any line; for the Skybreaker it is line 7 "Free! Thank you,
  little stars!" with the freed-smile portrait. For every boss the window now fades out if the end card would touch
  it (`BossComm._yield_to_end_card`, display only).
- **Bar:** gold, four segments (one per lock), "THE SKYBREAKER · LOCKS n", locks' health only. Other bars unchanged.
- **Fire budget** `FINAL_FIRE_RATE` = 9.0 / 13.6 / 22.4 shots per second (no silent finish to make up for any more).
- **Co-op:** a phone sees the last lock arrive broken (lock bursts, `giant_free`), then the server's KILL plays the
  victory (`net_kill`). An OLD phone on a NEW server: the server's boss dies when its last lock breaks and sends the
  normal KILL, so the old phone plays its normal boss death and victory (its bar showed full until then). A NEW phone
  on an OLD server drops the locks and plays the old fight to its old end.

| Build, ships (simulated) | Total HP (exact) | Time to kill HEAD -> now | Shots/s per phase HEAD -> now (share) |
|---|---|---|---|
| phaser, solo | 31,680 | 242.6 -> 243.8 s | 9.70 / 14.68 / 24.40 -> 8.72 / 13.53 / 22.19 (90 / 92 / 91%) |
| phaser, co-op | 53,856 | 412.3 -> 413.6 s | 9.69 / 14.70 / 24.54 -> 8.85 / 13.49 / 22.23 (91 / 92 / 91%) |
| beam, solo | 31,680 | 371.4 -> 372.9 s | 9.70 / 14.68 / 24.47 -> 8.86 / 13.41 / 22.25 (91 / 91 / 91%) |
| beam, co-op | 53,856 | 631.4 -> 632.9 s | 9.71 / 14.74 / 24.50 -> 8.89 / 13.47 / 22.25 (92 / 91 / 91%) |
| phaser, solo, 2 deaths | 22,176 | 169.8 -> 171.0 s | |

Time to kill +0.5% = the 1.2 s longer slide to y 360. Phase 2 starts at about 67% of the fight, during lock 3,
well before the end. Torpedo: 232 per max torpedo (x1.63 of 142), a full bay 7.3% of the fight.
Frames (small, tall): 01 start, 02 two locks broken, 03 last lock about to break, 04 giant free, 05 end card,
07/08 drift ends.

## The design as built

- **Four locks** = `BossPart` (kind PLATE, `shields_core`), the Iron Tortoise rule unchanged: while any lock stands the
  giant takes no damage; a hit on the giant goes in full (after the giant's armour) to the weakest lock, so no aiming
  is ever required (a player who shoots only the middle still breaks every lock). Shielded hits show the existing
  shield ring and block sound; the body never flashes "hurt" while locked.
- **Positions:** the art pass's painted centres (1024 px canvas) scaled to `boss_size` 480: upper left (-66.6, -66.6),
  upper right (66.6, -66.6), lower left (-71.3, -0.9), lower right (71.3, -0.9).
- **Hit boxes:** 84 x 68 units per lock (Tortoise plate 76 x 68). Upper and lower boxes of a side share a 2 unit sliver
  (3.3% of a box); `HitCheck` stops at the first target, so one shot never takes two locks. The giant's own box is
  unchanged (408 x 360).
- **Look:** `final_lock.png` / `final_lock_cracked.png` (under half hull) / `final_lock_broken.png`, drawn 55 units wide
  (118 px of the sprite) so each covers its painted disc; amber code plate if a file is missing. New generic
  `BossPart.look_side`: the painted size, HP ring and target brackets follow the look, the hit box stays generous
  (default 0 = old behaviour, every other part unchanged).
- **Weapons:** the old patterns keep their angles, damage and bullet styles; each fires from the lock that carries it,
  a broken lock's weapon is gone, and the cadence follows the fix round's per-phase budget (below):

  | Lock | Weapon | Spill order |
  |---|---|---|
  | lower left | shell volley (4 SHELL) | 1st |
  | lower right | spiral (5 SPARK) | 2nd |
  | upper left | homing pair (2 DART, homing); old rule "last third only", now also once 2 locks or fewer stand | 3rd |
  | upper right | ring (16 ORB) | last |

  Spill order = the weakest-lock order for hits on the giant, and also the order a player's shots coming up meet the
  locks (lower first). The ring is last so the last third keeps the most fire.
- **Free:** (see the fix round below for firing, the 5% finish, torpedoes and the stop height) the fourth lock breaks -> `giant_free`, banner THE GIANT IS FREE! (existing banner style, bigger punch-in),
  a gold burst and a shake. The core is open at once (never a moment where nothing can be hit). The freed giant fires
  nothing (BOSS_BIBLE 2.8), the enraged red pulse stops. Escorts already on screen keep fighting.
- **HP:** whole hull T = the old formula (base 2200 x level ladder x `sector_hp_mul` x `hp_scale` x co-op x mercy).
  Each lock = round(T x 0.2375), the core = T minus the locks (5%): a short open-core finish, the last hit is the
  player's. Lock armour = the giant's armour (8), so every weapon loses the same per hit as before.
- **Phases:** follow the WHOLE fight (`Boss.phase_frac`: each lock weighs 23.75% by its own hull share, the core 5%),
  66% and 33% as before (`phase_of_frac`, same thresholds as `phase_for`). Phase 1 lands during lock 2, phase 2 at the
  end of lock 3; both fire their banner, shake and escorts. The bar shows the same whole-fight share, so its notches
  are the phases; label "THE SKYBREAKER · LOCKS n" in the shell colour while locked.
- **Hint:** SHOOT THE GOLD LOCKS! at arrival (solo, and on a co-op phone when the puppet arrives).
- **Score and money:** locks pay nothing (no part score, no money pickup): sector 24's score (3000 on the kill) and
  economy are unchanged, so the leaderboard's per-sector cap is safe.
- **Stop height:** the finale stops at y 360 (others 200; 300 in the first round). At 200 its upper body ran under the lives and score panels
  on a phone (first frames, 750 x 1334). Shots leave from the locks, about 190 units higher than the old hull ring, so
  the ship still has more warning than before.

## Fix round (supervisor, 28/11): what changed

- **The locks fight back:** the live locks take turns (ring, spiral, shell, homing; homing only in the last third or
  once two locks or fewer stand), and the wait after each volley = its shot count / the phase's target rate
  (`Boss.FINAL_FIRE_RATE` = 9.0 / 13.6 / 26.6 shots per second). Fewer locks = each fires more often; the incoming
  fire per phase stays at about 90% of HEAD's. Phase 2's target is above HEAD's 24.4 while firing because the silent
  open-core finish (5% of the fight, about 15% of phase 2) counts in its average; the measured phase-2 average stays
  under HEAD's.
- **Open-core finish 5%:** locks 23.75% each (`FINAL_LOCK_SHARE` 0.2375). Solo: core 1,584, each lock 7,524.
- **Torpedoes** (`Boss.torpedo_blast`, one hook in `Torpedo._detonate` used only when `Boss.takes_torpedo_whole()`,
  true for the finale while it has its locks): full damage to the nearest standing lock in the radius, 25% to each
  other lock in it, nothing to the shielded giant; once free, the old rule. Other bosses take the old loop (tested on
  the Iron Tortoise: core and every part identical to a by-hand copy of the old loop).
- **Stop height 360** for the finale on every device (`FINAL_TARGET_Y`). The entrance slide is about 1.2 s longer.

## Baseline (HEAD, before) against now: measured

`FinaleLocksTest -- --baseline` on HEAD (`docs/quality/after/locks/baseline_head.txt`), then the same simulation in the
full test. Sector 24, sector deaths 0, 60 fps. Reference builds: PHASER L25 (7 bullets per volley carrying the old 8,
18.66 volleys/s, every bullet landing: 130.6 hits/s x 3.43 dmg, 1 per hit after armour 8) and one centre BEAM L25
(165.3 dps in 0.1 s ticks). "locks" = aims at the lower locks first; "core" = only the giant's middle (same numbers:
the spill order is the aim order).

| Build, ships | Total HP | Time to kill before -> now | Shots/s phase 0 / 1 / 2 before -> now (share) | Boss shots | Open-core finish |
|---|---|---|---|---|---|
| phaser, solo | 31,680 = | 242.6 -> 243.8 s | 9.70 / 14.68 / 24.40 -> 8.67 / 13.41 / 21.94 (89 / 91 / 90%) | 3,928 -> 3,555 | 12.1 s |
| phaser, co-op | 53,856 = | 412.3 -> 413.6 s | 9.69 / 14.70 / 24.54 -> 8.80 / 13.49 / 22.01 (91 / 92 / 90%) | 6,698 -> 6,074 | 20.6 s |
| beam, solo | 31,680 = | 371.4 -> 373.0 s | 9.70 / 14.68 / 24.47 -> 8.83 / 13.43 / 22.00 (91 / 91 / 90%) | 6,022 -> 5,473 | 18.6 s |
| beam, co-op | 53,856 = | 631.4 -> 632.9 s | 9.71 / 14.74 / 24.50 -> 8.83 / 13.50 / 21.94 (91 / 92 / 90%) | 10,258 -> 9,293 | 31.6 s |
| phaser, solo, 2 deaths | 22,176 = | 169.8 -> 171.0 s | | | |

- Time to kill +0.5%: the extra 1.2 s of entrance slide to y 360 (the damage race itself is identical).
- Torpedo, max warhead (300, 150 to a boss, 142 after armour): HEAD 142 per torpedo (4.5% of the solo fight per
  bay of 10). Before this round 5 x 142. Now 232 (x1.63, cap x1.75); a full bay of 10 = 7.3% (under 9%).
- Escorts 2 + 3 as before; `GameRng` untouched.

## Frames and clearance (750x1334, 1290x2796, 2048x2732; `-- --view=small|tall|tablet`)

Measured in canvas units with the boss at both drift ends and the middle, bob +-18:
- Boss in the middle of its drift: all four locks clear of the lives panel and the score backing on all three sizes.
- At the LEFT drift end the upper-left lock still runs under the lives/shield/coins panel: by 34 (750x1334), 63
  (1290x2796) and 16 (2048x2732) units. Full clearance on every size would need y about 424 (tall is the limit).
  Not changed: the owner's call (one constant).
- Narrowing the drift (supervisor's second option, 64 per side) was built, measured and taken out: it cannot work on
  a phone. The lives panel spans x 8-340 on every size and reaches y 313 / 392 / 295; the upper-left lock (66.6 left of
  centre, 31.7 half-size with brackets) clears it only with the boss centre at x 438 or more, right of the 816 canvas
  centre (408). The score backing never touches a lock at y 360 (its bottom is 160 / 239 / 142, a lock's top 244 at
  the highest bob). Frames at both drift ends: `05_drift_left_end`, `06_drift_right_end` per size.
- Bar and name above the comm window: 7.4 units gap on all three. Comm window above the ship: 201 (small),
  448 (tall), 201 (tablet) units.

## HUD fade (display only, supervisor 28/11)
While a live finale lock is under the lives/shield/coins column, that column's dark backing fades to 0.15 alpha
(`Main.HUD_BACK_UNDER_LOCK`, hook in `Main._update_hud_backing`, `Boss.live_lock_canvas_rects`); the hearts, bars,
labels and coin count are untouched. Same fade speed as the backing itself; reduce motion switches at once. Lock
brackets are brighter (alpha 0.9 to 1.0) so they read through. Frame `tall/05_drift_left_end`.

## Review fixes (Codex static review, 28/11)
- Scope: one predicate `Boss.is_finale_encounter()` (FINAL, not mini, sector 24) decides the build; everything after
  keys on `_has_locks()`. A FINAL mini and a FINAL at sectors 23 and 12 match a record taken from HEAD's Boss.gd
  (`head_final_negative.txt`).
- Older server: the dropped-lock puppet goes back to the old stop height (200) and arrives at once on a mid-fight
  join.
- A lock removed without breaking (freed, co-op DESPAWN) counts as broken: `_reconcile_locks` (the one place that
  frees the giant) and a fixed lock weight in `phase_frac`.
- Co-op torpedo: the phone chooses the nearest lock from its last snapshot. If the server broke it a moment ago, the
  full share hits a dead lock and only the 25% shares land. Client-only easing: a lock whose snapshot shows 1 hull
  or less is skipped as "nearest". What is left is a small one-blast disagreement that heals with the next
  snapshot (no server or wire change).
- Evidence: the time-to-kill and fire-rate numbers above are SIMULATIONS (a damage stream on the boss, no ship). The
  test also sends a real phaser volley, a real beam and a real flying torpedo through collision: each hurts a lock,
  none takes hull off the shielded giant. Total HP is checked exactly against HEAD.

## Co-op and online

No protocol change. The room server builds the locks from the boss type like the Tortoise's parts; their ids travel
inside the boss SPAWN (`ServerWorld._register_parts`), HP as the snapshot byte, broken = snapshot flag 2. The phone
builds the same four locks, takes the ids, reports hits (`Net.report_hit`), turns a lock into a wreck when flag 2
arrives, and runs THE GIANT IS FREE! itself when its last lock arrives broken. Phases on the phone use the same
share-weighted `phase_frac`, so both devices agree even though co-op part HP differ.
Mixed versions: a NEW phone on an OLD server gets no lock ids; `Boss.drop_unsynced_parts` (one line in
`NetClient._spawn`) removes the locks and the phone plays the server's old fight. An OLD phone on a NEW server sees no
locks; its hits on the giant still go to the server's locks, but its bar stays full until the giant is free. Push the
server build first, as for any boss change.

Who depends on the server: solo runs never touch it. There is no device-hosted co-op: every online co-op room runs on
the deployed room server (GCP `skybreaker-coop`, `server/deploy/push_build.sh`). Until that server is updated, live
co-op plays the OLD finale for everyone (new phones drop the locks). AFTER a server update, players still on an old
app build see a boss bar that stays full until the giant is free (the fight itself works). That is the owner's call
when to push the server.

## Tests

`scenes/tools/FinaleLocksTest.tscn` (90 checks): builds, every weapon type on the giant and on a lock, each lock's
weapon removed, free banner and open core, the simulated fights above (solo + co-op, both aim modes, retry), other
seven bosses and the six mini-bosses against `head_bosses.txt` recorded on HEAD (HP, armour, boxes, parts, a hash of
every shot over 30 s at three hull levels, solo/co-op, 0/2 deaths), co-op puppet sync and the older-server fallback, a
parked sector 24 save resuming into the locked fight. Modes: `-- --baseline`, `-- --record=PATH`, `-- --view=small|tall`
(frames in `docs/quality/after/locks/`).
