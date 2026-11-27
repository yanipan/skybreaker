# Skybreaker audit: first launch, meta-progression, story barks, pacing (22/11/2026)

Scope: design only. Sources: docs/audits/AUDIT_CONTEXT.md, docs/PLAN_1_1.md, and the code
(StartScreen.gd, Boot.gd, Main.gd, CutsceneData.gd, Cutscene.gd, Levels.gd, EnemySpawner.gd,
StarbaseShop.gd, GameState.gd, GameRng.gd, AudioManager.gd, Lang.gd, i18n/). No code or i18n
file was changed. Skills applied: game-design-ftue-hero-journey-audit, roguelike,
dialogue-systems, level-design.

Key evidence used throughout: the son's full win on build 35 (24 sectors in ~50 min, 2 deaths,
DDA pinned at max from sector 3, bosses dead in 3-7 s, $24k carried into the next run, story
skipped, "no idea what it was about"), plus the 1.0.1 changes already on TestFlight.

---

## 1. FTUE through the Hero's Journey (Boot, intro, sectors 1-3, first shop)

### FTUE scope
First launch to the end of the first shop visit: Boot splash (2.4 s, skippable) and title hold
(1.5 s), start screen, NEW GAME, the 4-beat intro cutscene (about 19 s scripted, longer with
narration and the 10 s launch clip), sector 1 (60 s, GRUNT only), sector 2 (65 s, + DODGER),
sector 3 (70 s, + STRAFER, first meteor shower), the first Starbase (45% chance in sector 2,
guaranteed in sector 3 because sector 4 is a boss). Roughly the first 5 minutes. The most likely
bounce points are the intro (paused, cryptic) and the first shop (11 items at once).

### Part 0 / Framing
- Strengths: there is no pre-play bureaucracy at all. No login, no ads, no IAP, no account,
  no permission prompts; the first tap on NEW GAME leads to play within about 30 s. The game
  treats story as part of the experience (intro, act cutscenes, narration in 19 languages planned).
- Weaknesses: the FTUE is two separate things that never touch: a story told while the game is
  paused, and a game played without any story. The first arc is not designed as one arc; it is a
  slideshow followed by an untaught shooter.

### Call to Adventure
- Strengths: the fantasy is clear from the first second of flight (one ship, waves of enemies,
  coins). The menu tagline "24 SECTORS · ONE SHIP · BREAK THE SKY" promises scale. The single
  best heroic line is in the intro: "You're the only pilot close enough. Launch."
- Weaknesses:
  - Lore before investment. The intro opens with a timestamp and a dead colony
    ("Earth orbit. 03:47 UTC. A signal from a dead colony." / "Forty years of silence.") before
    the player has done anything. This is the "lore drowning" pattern in miniature: mood and
    mystery, but no stake an 8-year-old can hold (who is in danger? what do I win?).
  - The call is a word ("SKYBREAKER"), not a goal. Nothing says what to do or why the player
    matters beyond being nearby.
  - The intro replays on every NEW GAME (`_prepare_new_run` resets `intro_seen`), so a returning
    player hits the same paused slideshow each fresh run. PLAY AGAIN skips it; NEW GAME does not.

### Meeting the Mentor
- Strengths: the game already has one emotionally legible character, the alien Starbase trader,
  with four excitement stages of lines and portraits ("BEST. CUSTOMER. EVER."). He is funny,
  he reacts to the player, and his lines are already in the translation pipeline.
- Weaknesses:
  - There is no mentor in flight. No one explains, frames or reacts during sectors 1-3. The
    narrator voice exists only in cutscenes.
  - The trader is a shopkeeper, not a guide: he appears by chance (45% in sector 2), and his
    first appearance is the biggest information dump in the game: 11 items (repair, shield,
    3 weapon power-ups, torpedo refill, bay, warhead, thrusters, energy cell, sidekick) on the
    first visit. That is the "overloaded onboarding" and "gift without meaning" pattern: the
    player gets a catalogue, not a gift.
  - No starter gift moment. The ship starts with everything (three weapons on the fire wheel,
    torpedoes) instead of receiving tools one at a time from someone who cares.

### Crossing the Threshold
- Strengths: control comes immediately after the intro. Sector 1 is a genuine safe teach beat
  (GRUNT only, waves of 1-3, 4.5 s apart, about 26 enemies, light volleys through sector 7,
  `EARLY_FIRE_MUL` 2.4 slows early fire). Feedback is fast and rich (Juice kill feedback, combos,
  coins). Threshold humiliation is unlikely.
- Weaknesses:
  - Nothing is taught. Three weapons on a wheel, a torpedo button, beam charge, energy, shields
    and coin pickup all arrive at once with no hint. The weapon roles (Phaser spray, Beam is the
    boss killer and drains charge, Missiles home) are only discoverable by accident. A child
    who never tries the Beam reaches the first boss without the tool built for it.
  - Competence trap in reverse for skilled players: DDA pinned at its max from sector 3 means
    sectors 1-3 are below the floor for a good kid. The opening is safe but not interesting
    after the first minute; the first real test is the sector 4 boss at about 5 min.
  - First loss is silent. The game over screen shows "GAME OVER" and the score; it never says
    that 50% of the money was just burned, or what was kept. A loss that is not explained
    reads as unfair.

### Psychological need check
- Autonomy: high in flight (move, pick weapon, spend money). Low in the story (pure watching).
  The first shop offers choice but too much of it to be meaningful.
- Competence: early sectors are achievable, but the player is not shown how to be good
  (weapon roles). Competence is felt as "I survived", not "I used the right tool".
- Relatedness: the weakest need. The only character the player meets in the first five minutes
  is the trader, by chance. No voice says "nice shot" or "help us". The story has no named
  person until the grandmother hologram after sector 19, which most players will skip.

### Drop-risk diagnosis
1. Intro (paused, cryptic, ~20 s, replays on NEW GAME): story skipped, mystery never lands.
2. First shop overload: 11 choices, no recommendation, random arrival.
3. Sectors 2-3 for skilled players: below their level, DDA at max, nothing new to learn.
4. First game over: unexplained money loss.

### Recommendations
1. Cut the intro to one or two beats (the launch clip plus "You're the only pilot close
   enough. Launch.") and move the mystery into flight as radio lines (section 3). Do not reset
   `intro_seen` on NEW GAME; offer the full intro from a STORY entry in the menu instead.
2. Give the game an in-flight mentor voice (CONTROL) that speaks three times in the FTUE:
   sector 1 start (the goal), first boss intro (use the Beam), first shop (buy one thing).
   Emotional effect: someone is on the player's side.
3. Teach weapons by gift: sector 1 starts with the Phaser only; the Beam is handed over by
   CONTROL before the sector 4 boss ("This is the Beam, it melts big ships"); Missiles arrive in
   act 2. The fire wheel can show locked wedges. This turns UI into starter gifts.
4. First shop: guarantee it in sector 2, open with the trader recommending one item
   ("First time? Take the shield, pilot."), and show only 4-5 items in the first act (the plan's
   "shop items unlock by sector" idea). Emotional effect: a gift from a friend, not a catalogue.
5. Game over screen: show sector reached, best sector, "Money kept: $X (half)", and progress
   toward the next unlock (ties into section 2).

---

## 2. Meta-progression (roguelike lens)

Type settled: Skybreaker is a real-time roguelite. Run length 50-60 min (the top of the 20-60
min band), run state = sector, lives, gear; death of the run = game over. Lives inside the run
work like checkpoints (death restarts the sector with gear kept). This is a deliberate,
kid-friendly "checkpointed run" rule and should be written down as such.

### What survives today (from the code)
| Event | Gear (weapon levels, shield, thrusters, cells, sidekick) | Money | Profile |
|---|---|---|---|
| Death with lives left | kept (respawn snapshot) | kept | n/a |
| Game over | wiped (`clear_carry`, `clear_respawn`) | 50% kept | high score only |
| Win (sector 24) | wiped | 100% kept | `won_once`, high score |
| NEW GAME / challenge / PLAY AGAIN | wiped | **kept, never reset** | unchanged |

### Findings
1. **Money is the only meta-currency, and it is a flat stat boost.** Carried money converts
   straight into weapon levels in the first shop. The roguelike rule is the opposite: new
   options before flat boosts, because flat boosts make early acts trivial. The evidence is
   exact: $24k carried after the win maxed the weapons in sector 2. The 50% carry after a loss
   has the same shape at a smaller size: each loss makes the next run's opening easier, which is
   a grind, not progression the player can see.
2. **Seeded runs are not comparable.** `GameRng` correctly splits wave randomness (per-sector
   seed from the run seed) from combat noise (global RNG); this is the skill's per-purpose
   sub-seed pattern and it is good. But `begin_run` and `_prepare_new_run` never reset money,
   so a friend challenge with the same seed starts one player with $0 and another with $24k.
   The same bug would break a daily run. Any seeded mode must start from a fixed loadout and
   fixed money.
3. **Losses produce nothing visible.** The skill asks the death screen to show depth, cause
   and what was unlocked. Today a loss yields a score and a silent money cut. With tiers in
   1.1, losing a Cadet run should still move a profile bar (medals, stars) so every run counts.
4. **The 4-tier plan is the right ladder** (it is Slay the Spire's Ascension / Hades' Heat
   shape), and "shop starts fresh each tier with a small veteran bonus" is the right fix for
   finding 1. Two risks: four tiers of 50-min runs is about 3.5 hours to the true ending, and
   each tier as a whole new difficulty may feel like a repeat. Ascension works because each
   step adds one named, visible rule; each tier should be announced as "new this tier: X, Y, Z".
5. **Profile and run share one save** (`SaveSystem` writes run fields and `won_once` together).
   The plan already wants a PROFILE section; keep it a separate section (or file) so a wiped run
   can never touch unlocks.

### Recommendations
- 1.0.1 now (S): reset money to a fixed amount (for example $0 or a small stipend) at the start
  of every challenge run, so seeded comparisons are fair. Cap money carried after a WIN (for
  example to what roughly 3-4 early upgrades cost) until tiers ship, so the son's second run is
  not trivial. Keep the 50% after a loss but say it on the game over screen.
- 1.1 (M): the profile layer: tiers_unlocked, stars from per-sector medals (no damage, all
  kills, time), unlock track shown on the game over and win screens. Meta currency = stars,
  spent on options (ships, a 4th weapon, sidekick type, cosmetic), never on raw damage.
  Veteran bonus = a starting choice ("start with Beam lvl 3 OR +1 shield"), not cash.
- Daily run (1.1 or 1.2, M): seed = stable hash of ("daily", UTC date, tier); fixed loadout and
  fixed starting money; one ranked attempt per day; a short format (for example 4 sectors from a
  rotating start sector with a boss at the end, about 6-8 min), because a 50-min daily will not
  be finished by kids. Add the tier and a build number into the seed and into the leaderboard key.
  Note: Godot's `hash()` on strings is stable per engine version; pin the algorithm (or write a
  small FNV hash) so a Godot upgrade cannot silently change every daily seed.
- Tests the skill asks for, adapted: same seed twice gives the same wave log for sectors 1-N
  even when sector 1 is played differently; a challenge run always starts at the fixed money;
  game over leaves the profile section byte-identical.

---

## 3. Story as in-flight radio barks (dialogue-systems lens)

### Findings
1. **The story lives only where the player is not.** Six paused cutscenes (intro, after
   sectors 5, 10, 15, 19, 21, ending) and nothing in the ~50 minutes of flight. A child who taps
   SKIP once per cutscene gets zero story. This is a delivery problem, not a writing problem.
2. **The captions are written for adults who already know the plot.** Pronouns without
   referents ("It's awake.", "It was built from hers."), no named characters, no stated goal.
   The key reveal (the player's grandmother built the Skybreaker and asks you to kill it) is
   introduced and resolved in one slide after sector 19, with no set-up earlier. Even a kid who
   watches will not connect it.
3. **Story and level are out of step.** The act 1 cutscene says "The pirates aren't attacking.
   They're running." and then sector 6 is "Pirate Skies" with pirates attacking. Act 4 (Crystal
   Dominion, sectors 16-19) has no story line at all until it ends. The cutscene after sector 21
   ("the heart is empty") plays in the middle of act 5, before its boss.
4. **Reading while dodging is not possible for an 8-year-old.** The plan's "one sentence, 3 s"
   is too short for a young reader under fire. Voice must carry the story; the text is a backup.
   Each line must make sense alone, because some will be missed.
5. **Localization keys are the English text** (`source.json`: "The key IS the English text";
   voice files are keyed by cutscene image name, `Lang.narration_path` falls back to the English
   mp3). For barks this is fragile: editing one English line orphans 19 translations and its
   voice files, and an English voice over Hebrew text is a worse experience than no voice.
6. **Branching tools are not needed.** No choices, only lines with conditions and once-flags.
   The skill's rule applies: a small data table plus a runner, not Ink or Yarn, and no new
   scripting language.

### Proposed data shape
One table per tier (tier 0 = chapter 1), loaded by a `Radio` overlay. Each entry:

```json
{
  "id": "RADIO_C1_S04_BOSS",
  "speaker": "CONTROL",
  "trigger": "boss_spawn",
  "sector": 4,
  "tier": 0,
  "delay": 1.5,
  "priority": 3,
  "once": "profile",
  "if": "",
  "en": "That's the Hornet Queen! Switch to the Beam, it melts big ships.",
  "context": "Radio, mentor voice, first boss; teaches the Beam. One sentence, max 70 chars.",
  "max_chars": 70
}
```

- `id`: stable, never derived from text. Pattern RADIO_C<chapter>_S<sector>_<TAG>.
- `trigger`: a small fixed set the game already knows how to detect: `sector_start`,
  `sector_progress` (with `at` 0-1), `boss_spawn`, `boss_enraged` (66%/33% exist), `boss_dead`,
  `first_seen_enemy` (with enemy type), `low_hull`, `death`, `shop_open`, `sector_clear`.
- `once`: `profile` (first time ever, for story), `run` (once per run, for tips), or `always`.
  Seen-flags live in the profile section of the save, not in the UI.
- `if`: optional condition over a few declared variables only (`tier`, `won_once`, `deaths_run`,
  `lives`), evaluated with a whitelisting evaluator (the skill's `evaluate`), never `eval`.
- `priority` and a global cooldown: at most one line on screen, a new line waits for the
  current one, story lines (priority 3) beat tips (2) beat flavour (1); minimum 8 s between
  lines; nothing during the warp or the death sequence; story lines are queued, not dropped,
  if a higher event is on screen.
- Display time = max(4.0 s, voice length + 0.8 s); text-only fallback = 3.0 s + 0.06 s per
  character, capped at 6 s. The game keeps running (no pause).
- Speaker = portrait + name colour. Keep the cast tiny: CONTROL (Earth relay, the mentor),
  NANA (the grandmother's recorded logs, crackly), VEX (a pirate pilot, act 2 only),
  TRADER (the shopkeeper, already exists). Four portraits through the ChatGPT pipeline.

Translation and voice:
- Add the lines to a separate radio source file (for example i18n/radio_source.json) as
  {id, en, context, max_chars}, and translations to i18n/radio/<code>.json as {id: text}. This
  keeps the existing key-is-English pipeline untouched for UI strings while barks get stable ids.
  The translator brief needs two extra rules: respect `max_chars` (German runs about 30% longer;
  allow max_chars x1.3 for de/ru/pt_BR/fr and flag anything over), and keep speaker names as the
  glossary says.
- Voice: assets/audio/radio/<code>/<id>.mp3 generated by narration_tts.mjs per language.
  Fallback order: language voice, then a short radio-chatter sound (not the English voice),
  plus the text. For ar and he, mirror the portrait side and right-align the text.
- Validation (the skill's `validate_graph` idea, adapted for a flat table): every id unique;
  every trigger in the known set; every `if` parses and names only declared variables; every
  locale file has every id (missing = visible `<MISSING:id>` placeholder in QA, never a crash);
  every locale line within its char budget; every voice file present or listed as missing;
  per sector, at most 3 lines and no two with the same trigger and delay. Run it in the headless
  test suite next to the translation checker.

### Draft radio lines (chapter 1, about 15 lines across the 6 acts)
Written for an 8-year-old: one sentence, a named speaker, a clear subject. Each line works alone.
The six existing cutscenes stay as optional rewards; these lines carry the plot.

| # | Act / sector | Trigger | Speaker | Line |
|---|---|---|---|---|
| 1 | Act 1, S1 | sector_start | CONTROL | A dead colony is calling for help with one word: Skybreaker. Go find out why. |
| 2 | Act 1, S4 | boss_spawn | CONTROL | That's the Hornet Queen! Switch to the Beam, it melts big ships. |
| 3 | Act 1, S5 | sector_progress 0.5 | CONTROL | Strange... these raiders are not chasing you. They are running away from something. |
| 4 | Act 2, S6 | sector_start | VEX | Turn back, kid! Something woke up out there, and it eats ships like ours. |
| 5 | Act 2, S10 | sector_start | CONTROL | The colony lights just switched on, after forty years. Someone is home. |
| 6 | Act 3, S11 | first_seen_enemy SWARMER | CONTROL | These bugs fly like guards. They are protecting something buried in the colony. |
| 7 | Act 3, S13 | sector_progress 0.3 | NANA | Log seven. The swarm keeps the Skybreaker asleep. Never let the swarm fall. |
| 8 | Act 3, S15 | sector_clear | CONTROL | The swarm is breaking up. Pilot, I think we just woke the Skybreaker. |
| 9 | Act 4, S16 | sector_start | CONTROL | These crystals are new. The Skybreaker is growing itself a body. |
| 10 | Act 4, S19 | boss_spawn | NANA | If you can hear me, little star: I built the Skybreaker. Please stop it. |
| 11 | Act 5, S20 | sector_start | CONTROL | You are inside the Skybreaker now. Everything you see is part of it. |
| 12 | Act 5, S20 | first_seen_enemy SHADE | CONTROL | Ships that vanish! Watch for the shimmer, then shoot. |
| 13 | Act 5, S22 | boss_dead | CONTROL | The heart is empty. It escaped while you fought. Follow it! |
| 14 | Act 6, S23 | sector_start | NANA | Past the last beacon there is no map. Trust your ship. I'm proud of you. |
| 15 | Act 6, S24 | boss_spawn | CONTROL | That is the Skybreaker. All of Earth is listening, pilot. Bring it down. |

Optional tag after the ending (sets up tier 2): CONTROL: "Wait... a new signal. From much deeper
out." Lines 2 and 12 double as tutorials (mentor as teacher, not textbox). Lines 7 and 10 plant
the grandmother before the act 4 reveal, so the existing "It was built from hers" slide finally
lands. Line 13 moves the "heart is empty" beat to after the act 5 boss, where it belongs.

---

## 4. Pacing inside a sector and across 24 sectors (level-design lens)

### The run as a beat list (from Levels.gd)
| Act | Sectors | Boss / mini | New enemy types | Story beat | Base length |
|---|---|---|---|---|---|
| 1 Earth Defense | 1-5 | B4 | DODGER 2, STRAFER 3, BOMBER 4 | after S5 | 340 s |
| 2 Outer Colonies | 6-10 | m6, B8, m10 | TANK 8, LANCER 9, JINKER 10 | after S10 | 420 s |
| 3 Insectoid Swarm | 11-15 | B12, m14 | SWARMER 11, HUNTER 13, BROODER+PULSAR 14 | after S15 | 480 s |
| 4 Crystal Dominion | 16-19 | B16, m17, B19 | REAPER+MINELAYER 17, BEAMER 18, SPLITTER 19 | after S19 | 430 s |
| 5 The Heart | 20-22 | m21, B22 | SHADE 20, ARTILLERY 21 | after S21 | 340 s |
| 6 Null Reach | 23-24 | m23, B24 pair | none | ending | 240 s |

Base length excludes boss time, shop and warps; with 1.0.1's longer bosses (target 60-90 s)
the total is about 50 min, matching the telemetry.

### Findings
1. **Acts 1-3 peak early and end on a dip.** The act boss sits at sector 4, 8 and 12, then
   1-3 ordinary sectors follow before the act's story beat. Act 3 is the worst: boss at 12, then
   13, 14, 15 (about 5 min) with only a mini-boss, ending on "The Spire", a normal sector, and
   then a cutscene. The act's emotional close lands after its filler, not after its climax.
2. **The middle sags in novelty, not in danger.** By sector 15 the pool holds 11 of 17 types,
   and sectors 15 and 16 add nothing new. The son's "S12 already looks like the end game" is
   this: every later sector is the same full mix, denser. Sectors 9-16 are about 13 minutes with
   two bosses and no change of rules (no new mechanic, no new location feel beyond the tint).
3. **The back half has no rest beats.** From 16 on: B16, m17, -, B19, -, m21, B22, m23, B24.
   Run through the skill's `pacing_problems` check with boss = 1.0, mini = 0.8, normal = 0.5,
   it flags three high runs (16-17, 21-24) and no rest before the S19 and S22 climaxes. The only
   rest is the shop, which is random except before a boss. The same boss also returns twice in a
   row late (Null Archon boss at 22, mini at 23), which reads as repetition, not escalation.
4. **Mechanics are introduced during tests.** TANK debuts on the S8 boss sector and SPLITTER
   on the S19 boss sector; JINKER, BROODER, PULSAR, REAPER, MINELAYER and ARTILLERY debut on
   mini-boss sectors; S14 and S17 introduce two new types plus a mini-boss at once. The skill's
   rule is "a new mechanic meets the player before a lethal test, never during one." The
   kamikaze and the cloaker (the son's favourites) both arrive into a full pool with no moment
   to admire them.
5. **Inside a sector, intensity is flat.** The spawner uses one constant `spawn_interval` for
   the whole sector, drawing random types from the full pool. Structure comes only from the
   set pieces (meteor shower at 0.25-0.40, mini-boss at 0.5, mega asteroid at 0.45-0.75,
   Starbase at random 0.30-0.65). There is no "introduce, build, peak, release" inside a sector,
   and the Starbase window can overlap the mini-boss or a shower.
6. **Act 6 is the right length** (two sectors, a finale pair) and the act 1 curve
   (one new type per sector, boss at 4) is a textbook teach-then-test sawtooth. Keep both.

### Recommendations
- Within-sector shape (1.0.1 or 1.1, S-M): drive the wave interval from a three-part curve over
  the sector: opening 20% at 1.3x the interval (the teach or warm-up wave), middle 60% at 1.0x,
  last 20% at 0.8x (peak), then a 4-6 s quiet before the sector clear. Same enemy total, so the
  1.0.1 balance holds. Put the Starbase in the quiet after the peak, never on top of a set piece.
- Debut waves (1.1, S): the first time a type appears, spawn it alone (2-3 of it, nothing else
  on screen) at the start of the sector, with a radio line (line 12 is the model). Move the
  debut of TANK to S7 and SPLITTER to S18 so no type debuts on a boss sector; split S14's
  and S17's double debuts over two sectors.
- Act closes (1.1, S): end each act on its climax. Either move the act story beat to the boss
  sector (radio `boss_dead` line plus the short cutscene) or give the post-boss sectors a
  "release then twist" role: S5 a short victory lap with a surprise, S13-15 a new location
  rule (for example the swarm sector where only the Missile can hit drones).
- Middle novelty (1.1-1.2, M): every second sector from 9-16 needs one new thing the player can
  name: a new type, a set piece, a hazard rule, a location gimmick. The plan's elites and new
  enemies are the content; place them here first, not only in higher tiers.
- Late rest beats (1.1, S): guarantee the shop and a calm opening in S18 and S20, and swap the
  S23 mini-boss from Null Archon to an older boss in its enraged form, so 22-23 is not the same
  fight twice.
- Playtest questions for the son (per the skill's "playtest by proxy"): which sector felt like
  a chore; which new enemy he noticed first and where; whether he could name the boss of act 3;
  where he wanted a breather.

---

## 5. Top recommendations (overall)

1. **[1.0.1 now] S** Fix seeded fairness and the win carry: challenge runs start at a fixed money
   amount; money carried after a win is capped until tiers ship; the game over screen says what
   was kept.
2. **[1.1] M** In-flight radio with stable line ids, per-language voice, cooldown and priority
   (section 3 data shape), chapter 1 lines as drafted, cutscenes trimmed and not reset on NEW GAME.
3. **[1.1] S** Teach by gift and by debut wave: Beam handed over before the first boss, a solo
   debut wave plus radio line for every new enemy type, no debuts on boss sectors.
4. **[1.1] M** Profile meta layer: medals to stars to option unlocks, shown after every run
   (win or loss); veteran bonus as a starting choice, not cash. Separate profile from run save.
5. **[1.2] M** Short daily run (4 sectors, fixed loadout and money, seed from UTC date + tier
   with a pinned hash) and middle-act novelty (one nameable new thing every second sector 9-16).
