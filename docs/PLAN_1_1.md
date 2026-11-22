# Skybreaker 1.1 plan: replayability (draft 22/11/2026)

Source: Yaniv's son finished all 24 sectors in ~50 min, 2 deaths, "very fun".
Feedback: too many coins and shots on screen, a little lag, S12 already looks like the
end game, enemies and bosses too weak, story skipped. Shop prices were fine.
Liked most: kamikazes and the cloaking missile ships.

Principle: the game is fun, keep the core. Spread it out. Tier 1 is calmer and
simpler, and every win opens new enemies, tricks and features. Keep something back for later.

## Step 1: balance pass (1.0.1, after Apple approves 1.0)
- Coins: one coin per kill (undo the 21/11 split-and-scatter), denominations
  silver / gold / gem, magnet pull. Same money total.
- Player shots: after weapon level ~10, upgrades add damage and size, not more bullets.
- Calmer screen: on-screen caps for enemies, enemy bullets and coins. S12 density
  = today's S6-7; today's S12 density is the S20-24 peak.
- Tougher, fewer enemies: HP grows with sector; armoured / shielded variants late.
- Bosses: HP from the expected weapon level at that sector, phase 2 at 50%,
  target 60-90 s to kill.
- More kamikazes + cloaking missile ships late; more beam and missile enemies.
- Wider DDA range (today pinned at +3 from sector 3).
- Telemetry: event on the final win, real damage-taken counter, build number.
- Perf: hold 60 fps in S18-24 (today 25-36).

## Step 2: four tiers (1.1), each win unlocks the next
Cadet -> Veteran -> Ace -> Skybreaker.

| | Cadet | Veteran | Ace | Skybreaker |
|---|---|---|---|---|
| Screen | calm, few bullets | busier | busy | full chaos |
| Enemies | ~10 basic types | + elites (armour, shields) | + cloakers, missile and beam squads | everything, elite mixes |
| Bosses | 1 phase | 2 phases | new attacks | new attacks + escorts |
| Story | chapter 1 | chapter 2 | chapter 3 | chapter 4 + true ending |
| Unlocks on win | (below) | | | |

Shop starts fresh each tier with a small veteran bonus (fixes the full money carry after a win).

### Features that unlock as you progress (candidates, pick ~6)
- Sidekick in the shop (today available from the start).
- Torpedo warhead tiers, the 4th weapon slot or a new weapon (e.g. homing laser).
- New ships with different stats (fast/fragile, heavy/slow), skins.
- Sector select / replay a cleared sector for medals.
- Daily challenge (same seed for everyone, GameRng exists) + its leaderboard.
- Medals per sector (no damage, all kills, speed) -> cosmetic rewards.
- Within a tier: shop items unlock by sector (e.g. shields after S4), so early sectors stay simple.

### More enemies (Yaniv 22/11)
- ~3 NEW enemy types per tier from Veteran on (~9-10 new in all), each with one clear
  trick. Ideas: shield-bearer (protects neighbours), carrier (launches kamikazes),
  mirror (reflects phaser shots, beam/missile needed), cloaking kamikaze, missile
  frigate (big, slow, 3 turrets), beam pair (two ships with a beam between them).
- Elite versions of existing types per tier (recolour + one trick).
- Art through the ChatGPT pipeline (docs/ART_PROMPTS_24.md style), cut-outs.

### Bigger bosses
- New tier bosses are big multi-part bosses (2-3x today's size, scrolling partly
  off-screen): turrets, plates, weak point, phases, as built for the Iron Tortoise
  (BossPart, see BOSS_DESIGNS.md). Each tier finale = a new giant boss.
- Existing bosses come back in later tiers with new parts and attacks.

### Better rewards
- Boss kill: a reward chest (big money + a guaranteed drop: torpedo warhead tier,
  extra life, or a free weapon level), shown on its own reward screen.
- Tier win: a permanent unlock (new ship, new weapon, skin, sector replay), shown
  as a big "UNLOCKED" moment.
- Medals per sector (no damage / all kills / speed) -> cosmetic rewards + stars
  toward the next unlock.
- Fewer but bigger coins (step 1) so each pickup feels worth more.

### Story, so it is not skipped
- Radio lines in flight: portrait + one sentence, 3 s, game keeps running.
- Boss intro card: name + one threat line.
- Cutscenes shorter, skippable; ending 10 s.
- One story told in four chapters; each tier answers the last tier's question.

## Measure (telemetry, before step 2)
DDA mostly between -1 and +2, deaths cluster at bosses, boss kill 60-90 s, 60 fps late game.

## Open questions for Yaniv
- Tier 1 for new players: as hard as today, or easier but calmer?
- Which unlocks matter most to the kids (ships? weapons? medals?).

## How we build it (22/11, from reading the code)

### Core idea: one map, four overlays
Do NOT write 96 sectors. `Levels.ENTRIES` (24 sectors) stays the base map. A new
`scripts/Tiers.gd` table holds per-tier knobs, and `Levels.get_level(n)` returns
`Tiers.apply(base, GameState.tier, n)`. Only hand-write overrides where a tier
introduces something (new enemy, new boss, story line).

Per-tier knobs (all have a hook in code already or one obvious place):
| Knob | Where it plugs in |
|---|---|
| enemy HP mul | `Enemy._apply_sector_scaling` (hp_mul lerp 0.70-2.90, line ~545) |
| enemy damage mul | `GameState.difficulty_damage_mul` (exists, unused) |
| fire interval mul | same place as EARLY_FIRE_MUL |
| wave size / spawn interval mul | `EnemySpawner` reading the level dict |
| on-screen caps (enemies, enemy bullets, coins) | new: spawner skips a wave / bullets pooled with a max |
| extra pool types per sector | merged into `enemy_pool` |
| elite chance + which tricks | extends `Enemy.ARMED_TABLE` / `roll_armed` (armed variants already work) |
| boss: hp, phases, extra parts, replacement boss | `EnemySpawner._boss_queue` entries + `BossPart` |
| DDA range | `Dda` (today -3..+3) |
| story chapter | `CutsceneData` key + new radio table |

### Persistent progress (new, separate from the run save)
`GameState.tier` (0-3) for the run; a PROFILE section in the save (SaveSystem,
SAVE_SCHEMA.md): tiers_unlocked, stars, medals per tier+sector, unlocks
(ships, weapons, skins), chests opened. Old saves load with defaults. Players
who already beat the game: unlock Veteran if their save shows the finale was won
(add a `won_once` flag now in 1.0.1 so 1.1 can read it).

### Systems to build, in order
1. Tier framework: Tiers.gd, apply(), save fields, tier picker on the start
   screen (locked tiers greyed), win -> UNLOCKED screen -> next tier.
   With existing enemies only it is already "4 difficulties".
2. Caps + coin merge + shot cap (shared with 1.0.1, PerfProbe before/after).
3. Elites: per-tier tricks on existing types (armour plates, front shield,
   missiles, cloak). Reuse the armed-variant ring marker so players can read them.
4. New enemies, 3 per batch: same recipe as the 9/11 batch (7 types in a day):
   enum entry, `_setup` block, behaviour func, sprite (art.mjs + cutout_sprite.py),
   Levels/Tiers pools, EvasionShot-style look check, one headless test each.
5. Rewards: boss chest (new Pickup type or an overlay after `boss_death`),
   reward screen, medals computed at sector end (dmg, kills %, time; needs
   the real damage counter), stars -> unlock track.
6. Story radio: `Radio.gd` overlay (portrait + line, 3 s, no pause), table per
   tier+sector, voice through narration_tts.mjs (voice Eldrin + 1-2 more),
   portraits through ChatGPT. Shorter cutscenes.
7. Giant bosses: one template first (2-3x size, partly off-screen, scrolls in,
   turrets/plates/weak point/phases on BossPart, shielded-core rules from
   CLAUDE.md). Then one per tier finale.

### Things that break if we forget them
- Leaderboards: score per sector is capped on the server; higher tiers score
  more -> server cap must know the tier, boards per tier (lb.php + Online.gd).
- Co-op: tier 0 only at first (room server has its own spawner).
- Friend challenges use a fixed seed: the seed must include the tier.
- Telemetry: add `tier` + build number to every event, the win event, real dmg.
- Save: tier switch mid-run is not allowed; Continue keeps the run's tier.
- Store copy + screenshots mention tiers/unlocks.

### Testing and tuning
- Headless test per system (repo pattern: XxxTest.tscn with N checks) +
  ScriptLoadTest.
- Balance sim: a scripted autopilot (CoopDevPilot exists) plays each tier
  headless at 3 skill levels; measure deaths per sector, boss kill time,
  money vs shop. Targets: Cadet beatable by a new player, Skybreaker hard for
  Yaniv's son; boss 60-90 s; DDA mostly -1..+2.
- PerfProbe: 60 fps budget at Skybreaker-tier caps.
- Real test: the son plays each tier on TestFlight; telemetry confirms.

### Who does what
- Me (Claude): Tiers framework, caps, rewards, radio, giant boss template.
- Grok/Codex lanes: tests from assertion lists, data tables, new enemy
  behaviours from a spec, reviewed by me.
- ChatGPT (art.mjs, needs unlocked Mac screen): enemy sprites, elite recolours,
  boss art, radio portraits.
- Yaniv + son: playtest each milestone, pick unlock order.

### Milestones
| Release | Content | Rough size |
|---|---|---|
| 1.0.1 | balance pass, caps, coin merge, telemetry fixes, `won_once` | 2-3 sessions |
| 1.1 | tier framework + 4 tiers with existing enemies + elites + boss chests + medals + radio chapter 1-2 + 3 new enemies | 5-7 sessions + art |
| 1.2 | giant tier bosses, 6 more enemies, chapters 3-4, ship/weapon unlocks | 6-8 sessions + art |
