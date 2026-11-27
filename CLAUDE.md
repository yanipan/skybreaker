# Skybreaker

Mobile vertical shoot-'em-up, Godot 4.3+, GDScript. iOS + Android, portrait, 60fps.
Solo project by Yaniv. Nearly complete — bug fix + fire-balance pass remaining.

**GitHub:** https://github.com/yanipan/skybreaker (remote not yet wired — set up when repo is created)

## Architecture

### Autoloads (always in scope, no `get_node` needed)
| Singleton | File | Purpose |
|-----------|------|---------|
| `GameState` | `scripts/autoloads/GameState.gd` | All runtime state: money, score, lives, weapon/shield/carry slots |
| `SaveSystem` | `scripts/autoloads/SaveSystem.gd` | JSON save/load. Call `GameState.save_run_state()` — don't call SaveSystem directly |
| `EventBus` | `scripts/autoloads/EventBus.gd` | All cross-system signals. Emit here instead of coupling nodes |
| `AudioManager` | `scripts/autoloads/AudioManager.gd` | SFX + music |
| `Fonts` | `scripts/autoloads/Fonts.gd` | Font resources |
| `Juice` | `scripts/autoloads/Juice.gd` | Game feel (20/11): kill combos + callouts, hit-stop, screen flash, floating words, sparkles, staged boss death, coin scatter. Picture and sound only: never changes score, damage or a drop's total |
| `AudioManager` haptics | `scripts/autoloads/AudioManager.gd` | 21/11: all vibration goes through `haptic(ms, strength)` (obeys `GameState.haptics_enabled`, drops a weaker buzz within 70 ms of or during another). `haptic_tick/light/medium/heavy`. Every `BaseButton` is wired to `haptic_tick` automatically through `node_added`, so never add a per-button call. Setting: SETTINGS > VIBRATION. Test `HapticsTest.tscn` (13) |
| Game over screen | `scripts/Main.gd` `_show_game_over` | 21/11: a solo game over no longer bounces to the start screen. The tree pauses under GAME OVER + score with PLAY AGAIN (`_on_play_again`: same fresh start as NEW GAME, ordinary run even after a challenge, intro not replayed, `run_start` kind `again`) and MAIN MENU. Co-op is unchanged. Test `DeathReloadTest.tscn` (3 paths), look check `GameOverShot.tscn` |
| Shielded boss cores | `Boss.gd`, `BossPart.gd` | A part with `shields_core` must READ as a target: amber colour, `_draw_target_marks` brackets, always-on health ring, entry banner, bar label `SHELL n` and shell hull on the bar (21/11, Iron Tortoise: the player never noticed the plates, then could not aim at them). Rule: a hit on a shielded core is passed to the weakest plate in full (`Boss._apply_core_damage`, `BossPart.take_raw`), so no aiming at parts is ever required. `Missile` skips a shielded core and prefers shell plates. Reuse all of this for any new multi-part boss. Look check `BossShot.tscn` |
| `Dda` | `scripts/autoloads/Dda.gd` | Adaptive difficulty (20/11): level -3..+5 (+5 since 22/11; shield pips lost count since 22/11, repairs >= x1.0 under half hull) judged every 5 waves; nudges enemy shot damage (through `GameState.enemy_damage_mul`), fire interval and repair drops (read at enemy spawn). Off in co-op, on the room server and in friend challenges. Never touches `GameRng`, enemy hull or score. Test `DdaTest.tscn` (56) |

### Scene Tree
```
Boot.tscn → StartScreen.tscn → Main.tscn (gameplay)
```
- `scenes/main/` — Boot.tscn, Main.tscn, StartScreen.tscn
- `scenes/player/` — (player scene dir)

### Key Scripts (`scripts/`)
| Script | extends | Role |
|--------|---------|------|
| `Player.gd` | Area2D | Drag-to-move, auto-fire, weapon/shield/torpedo/energy logic. Self-constructs collision on `_ready` — no .tscn needed |
| `Main.gd` | Node | Game loop, wave orchestration, level transitions |
| `Levels.gd` | Resource | Level/wave definitions, 24 sectors in 6 acts (1-5, 6-10, 11-15, 16-19, 20-22, 23-24); bosses at 4, 8, 12, 16, 19, 22, 24 (pair); MINI-BOSSES (`mini_boss` key, an already-beaten boss returns at 50%, `Boss.mini` = 78% size, slower fire, 25% reward, torpedo + health + money drops, sector cannot end while it lives, no asteroids meanwhile) at 6 Hornet, 10 Tortoise, 14 Hive, 17 Prism, 21 Reaper, 23 Archon. Test `MiniBossTest.tscn` |
| `Enemy.gd` | Node2D | Base enemy logic. 16 pooled types + SHARD. Added 9/11: SHADE (cloaks, untouchable), ARTILLERY (holds, fused mortar), MINELAYER (sideways, fused mines), SPLITTER (dies into 2 SHARDs), PULSAR (ring volleys), HUNTER (homing missiles), BEAMER (holds, telegraphed `EnemyBeam`). Each loads `assets/sprites/enemy_<name>.png` if present, else a tinted stand-in. 11/11: JINKER (17, from sector 10) side-jinks out of incoming player shots (`_update_jink`, JINK_* consts; homing missiles + beam counter it). ARMED VARIANTS: `alt_pattern`/`alt_every` (set by EnemySpawner from `Enemy.ARMED_TABLE` via `roll_armed`): beam TANKs from 10, homing BOMBERs from 8, homing STRAFERs from 14, beam LANCERs from 16, marked by a cyan (beam) / orange (homing) ring. Test `EvasionTest.tscn`, look `EvasionShot.tscn` |
| `Boss.gd` | Node2D | Boss phases and patterns. 8 types: BOSS1-5, FINAL, ARCHON (sector 22, sweeping beam, `boss6.png`), HERALD (finale escort, homing volleys, `boss7.png`) |
| `BossPart.gd` | Area2D | Breakable boss part (turret, plate, segment, weak point): own HP or `core_transfer` to the core, in `enemies` + `boss_parts` (not `bosses`). Boss: `add_part`, `part_fire(part)` by `pattern`, `core_shielded()` (core takes 15% while a `shields_core` part lives), `hit_half` box read by HitCheck. IRON TORTOISE is multi-part (10/11). Designs + roadmap: `docs/BOSS_DESIGNS.md`. Tests: `BossPartsTest.tscn`, look check `BossShot.tscn` (windowed) |
| `EnemySpawner.gd` | Node | Spawns waves from Levels data; boss queue (`escort_boss` then `boss_type`), `boss_sequence_done()` / `ends_on_boss()` gate the stage end in Main |
| `StarbaseShop.gd` | Node | Between-level shop (upgrade purchases) |
| `Starbase.gd` | Node | Starbase scene controller |
| `Cutscene.gd` | Node | Cutscene player; `CutsceneData.gd` holds data. Plays `assets/audio/narration/<image_file>.mp3` per beat (made by `scripts/tools/narration_tts.mjs`, Inworld voice Eldrin) over `assets/audio/music/cutscene_mystery.mp3` (made by `scripts/tools/make_cutscene_music.py`) |
| `Sidekick.gd` | Node2D | Companion ship, persists across levels if alive; charged shield eats one whole hit |
| `Bullet.gd` | Area2D | Player bullet (pooled) |
| `EnemyBullet.gd` | Area2D | Enemy bullet. Style defaults OVERWRITE speed/radius/colour: set `speed_override` etc. for custom values. `burst_after`/`burst_count` = fused shell or mine, `homing_turn_rate`/`homing_secs` = homing missile. Redraws only while its trail grows, while steering, or every 3rd frame for animated styles |
| `EnemyBeam.gd` | Area2D | Enemy beam: warning line for `charge_secs`, then a damaging column for `fire_secs`; follows its emitter, cancelled if the emitter dies during the wind-up |
| `Torpedo.gd` | Area2D | Player torpedo (secondary). `tier` 0-3 = TORPEDO WARHEAD shop upgrade (`Player.torpedo_tier`, carried and saved): body x1.65, blast radius x1.65, damage 120 / 170 / 230 / 300 by level (21/11, was 24-60): kills every ordinary enemy in the blast; bosses and boss parts take 50% (`BOSS_DAMAGE_MUL`, `damage_against`), deeper and layered boom |
| `Missile.gd` | Area2D | Homing missile primary; 90% damage to bosses; small fireball on every impact |
| `Beam.gd` | Node2D | Continuous beam weapon |
| `Pickup.gd` | Area2D | Money, health, power-up drops. 20/11: 25% bigger, 21/11 another 10% (`SIZE_SCALE` 1.375), turn like 3D discs (`_spin_angle`, squeezed with `draw_set_transform`, solid edge bar when edge-on, coin has a `$` front and a star back), twinkles (`_draw_twinkles`); `scatter` throws a coin sideways at spawn. Look check: `PickupShot.tscn` (still, or a clip with `--write-movie` + `--anim=4`; rendering works even with the Mac screen locked) |
| `Explosion.gd` / `EnemyExplosion.gd` | Node2D | Particle FX |
| `WeaponMeters.gd` | Control | HUD weapon charge display |
| `MobileControls.gd` | Control | Touch input layer. Since 9/11: ONE fire wheel (`MobileFireWheel.gd`, three 120-degree wedges P / B / M, touch or slide to switch without lifting) plus a separate red torpedo button (21/11: the wheel is in the corner pocket, the torpedo is bigger, `TORPEDO_SIZE_MUL` 0.58, and sits up and inward of the wheel between P and B; see `wheel_layout`) (a firing thumb can curl onto it: one torpedo per visit, gun keeps firing). A finger that starts on the wheel is tracked in `_input` until it lifts |
| `ParallaxBg.gd` | Node2D | Scrolling background |
| `Starfield.gd` | Node2D | Star particle layer |
| `ScorePopup.gd` | Node2D | Floating score text |
| `StartScreen.gd` | Node | Main menu |

## GameState Quick Reference

```gdscript
GameState.money          # int — current run money
GameState.lives          # int — 3 to start, max 5
GameState.current_level  # int 1..24
GameState.mission_score  # int — this mission only

# Weapon IDs (StringName)
GameState.current_primary_weapon_id   # &"vulcan" | &"phaser" | &"beam" | &"missile"
GameState.current_secondary_weapon_id # &"bomb" | &"emp" | &"shield" | &"drone" | &"nuke"

# Save — always through GameState, not SaveSystem directly
GameState.save_run_state()

# EventBus — use signals for cross-system comms
EventBus.screen_shake_requested.emit(intensity, duration)
EventBus.money_changed.emit(GameState.money)
```

## Coding Conventions

- **Godot 4 syntax throughout:** `@export`, `@onready`, `signal foo(x: int)`, `StringName` with `&""` literals
- **class_name** on all major scripts
- **`##` doc comments** on exports and non-obvious vars
- **No coupling through scene tree** for cross-system events — use EventBus signals
- **Save at every checkpoint:** level complete, death, shop purchase, pause open, cutscene dismiss
- Weapon type stored as `int` in carry slots (0=vulcan, 1=phaser, etc.) but as `StringName` in current_*_weapon_id — be careful with conversions

## Assets

```
assets/sprites/
  playership.png + banking variants (left/right)
  sidekickship.png + banking variants
  enemy_grunt/dodger/bomber/brooder/lancer/reaper/strafer/swarmer/tank.png
  enemy_shade/artillery/minelayer/splitter/pulsar/hunter/beamer.png (9/11, generated; see docs/ART_PROMPTS_24.md)
  boss1..boss5.png + finalboss.png + boss6.png (Null Archon) + boss7.png (Herald)
  All in-play sprites are transparent cut-outs: scripts/tools/cutout_sprite.py
  starbase.png
  bg/          — background tiles
  shop/        — shop UI assets
  ui/          — HUD / menu assets

assets/audio/
  music/       — sector tracks
  sfx/         — sound effects
  sfx/arcade/  — 33 synthesized one-shots (20/11): pickups, shop, explosions, combo callouts. ALL PITCHED SOUNDS ARE IN G MAJOR, the key of basic-bg-music.mp3
                 (measured with a chroma analysis); keep new ones in G major pentatonic (G A B D E) or they clash with the music. Made by scripts/tools/make_arcade_sfx.py (numpy);
                 played through AudioManager.play_pickup(kind, value) and play_explosion(kind, radius), never play_sfx directly.
                 EnemyExplosion plays its own sound (`sound` = auto / rock / part / none). Coins: ONE bell for every coin, the first included
                 (`coin_bell()` in the generator: non-whole overtones, doubled partials, click, two echoes), as nine files `coin_step_0..8`
                 up the pentatonic; a streak plays the next file each coin, then loops the top three. Two earlier tries failed with Yaniv:
                 a square chime first + soft note after (two instruments), and a plain triangle voice (not rich enough). Reference he gave: Subway Surfers.
                 All other pickups use the same rich kit (`coin_bell`, `lead`, `warm`, `space`, `riser`). Explosions are layered (`explosion()`: crack, falling boom,
                 noise that darkens, mid body, debris, bell glitter on big ones, `room`). TUNE FOR PHONE SPEAKERS: keep under about 25% of the energy below 150 Hz
                 (the first rebuild had 65-85% there and would have been a soft puff on a phone); measure with an FFT, do not guess.
                 Test: scenes/tools/SfxTest.tscn (183 checks)

assets/fonts/
```

## Weapons (Player)

**Volley caps (22/11):** phaser max 7 bullets (was 5 for an hour on 22/11) / 12 volleys per second, missile salvo max 4; the old counts (`Player.legacy_phaser_volley`, `legacy_missile_salvo`) go into per-bullet damage so DPS per level is unchanged. **Pacing (22/11):** `Levels.get_level()` returns a COPY with fewer, bigger enemies from sector 6 (`PACE_TARGET`, `pace_for`, `tough_for`); bosses get `Boss.sector_hp_mul` + `Boss.mercy_cut` (-15% per death on the sector, max 45%), and at 66% / 33% a banner + escorts (beside the boss after a 1 s `EscortMarker`, `Enemy.escort` skips pace hull) (`Boss._on_phase_up`, test `BossPhaseTest`). See docs/TUNING_CHANGELOG.md 22/11.

**Primary** — auto-fire, power levels 1–30 per weapon (26-30 added 9/11: 9-bullet phaser and 6-missile salvo at L27+, violet VOID tier dmg 4 at L28+), charge drain/recharge system. Three types, cycled in flight (`Player.WeaponType`):
- Phaser (`PHASER`) — bullets, baseline rate (6.9 base shots/sec, +0.49/level)
- Plasma Beam (`BEAM`) — continuous laser, drains charge ~3x faster, boss killer
- Homing Missiles (`MISSILE`) — slower fire, homing
(`GameState.current_primary_weapon_id` still defaults to `&"vulcan"` and `current_secondary_weapon_id` to `&"bomb"`; both are legacy fields, there is no vulcan cannon, smart bomb, EMP, drone or nuke weapon in the game. Store copy must say THREE weapon systems plus torpedoes.)

**Torpedoes** — separate button, limited ammo, max 2 base (refill in shop)

**Upgrades (Starbase Shop):**
- Hull repair, Shield (regen buffer, max 6), Engine (speed tier 0–3), Energy Cells (extend charge pool, max 8), per-weapon power ups, torpedo bay (max 10) + refill, sidekick

## Balance Notes (current tuning)
- Every balance change gets an entry in `docs/TUNING_CHANGELOG.md` (what, why, expected effect, when to look again, what would undo it).
- Shop prices (20/11): `StarbaseShop.PRICE_SCALE` = 1.15 on top of the base ladders in `_base_price_for`; repair and torpedo refill exempt.
- Fast fire rate: 6.9 shots/sec base (raised from 5.4 → 6.4 → 6.9 for phaser feel)
- Fire rate bonus per level: 0.49/level (dropped from 0.62 to make L25 ≈ old L20)
- Max power level: 30 (20 → 25 → 30; levels 26-30 are real growth for the 24-sector ladder)
- Max charge: 100 base, +40% per energy cell, max 8 cells; shield max 6, torpedo bay max 10
- Death penalty: lose a life and restart the sector; weapons and gear are kept. Game over: run wiped, 50% money kept (card says so). Win (22/11): 2.8 s finale hold, ending, VICTORY card (`Main._show_victory`), next run starts with `GameState.VETERAN_BONUS` $2,000. Friend challenges start on $400. First boss gives Beam +2 once per run. Rams capped at 75% hull.
- Enemy fire damage (10/11): base values 3-10 per attack (grunt 3, aimed 4, tank/hunter/mine/mortar 6, beamer 8, lancer 9, boss beam 10), scaled by `GameState.enemy_damage_mul()` = x1.0 sector 1 -> x1.35 sector 24, applied once in `EnemyBullet._ready` / `EnemyBeam._ready` (burst pellets carry `damage_scaled`). HEAVY hits (base >= 8, `GameState.is_heavy_hit`) cost 2 shield pips; with 1 pip left half the hit reaches the hull. `GameState.difficulty_damage_mul` is the hook for future difficulty levels (not saved yet). Test `EnemyDamageTest.tscn`

## Languages (22/11)
- 20 languages: English + es, pt_BR, fr, de, it, ru, tr, pl, nl, ja, ko, zh_CN, zh_TW, ar, he, hi, id, th, vi. Autoload `Lang` (after GameState): `GameState.language` ("" = phone), `Lang.detect()`, picker in SETTINGS > LANGUAGE (reloads the start screen). English text is the key: always `tr("...")` (static code: `TranslationServer.translate`), one key per sentence, placeholders in order (GDScript cannot reorder).
- Pipeline: wrap text -> add the key to `i18n/keys_*.txt` -> `python3 scripts/tools/i18n_build.py --check` (lists keys found in code but not listed) -> translations in `i18n/tr/<code>.json` -> rebuild -> `~/.venvs/fonttools/bin/python scripts/tools/i18n_fonts.py` (trims Noto fallbacks to used letters, `assets/fonts/noto/`, ~1.2 MB; full fonts in `i18n/fonts_src/`, ignored by Godot) -> `godot --headless --import`. Test `LangTest` (66).
- Layout stays left-to-right in Arabic/Hebrew (`internationalization/rendering/root_node_layout_direction=1`): Godot would mirror our hand-placed menus off screen; text itself still shapes right-to-left.
- Narration per language: `node scripts/tools/narration_tts.mjs --lang <code>|all` (Inworld voice Eldrin, reads `i18n/tr/<code>.json`, 48 kbps mono) -> `assets/audio/narration/<code>/`; `Lang.narration_path` falls back to English.
- Look checks take `-- --lang=<code>` (not saved): SettingsShot, VictoryShot.

## Story clips
- A cutscene beat plays `assets/cutscenes/<image_file>.ogv` when it exists (one per cutscene: intro launch 10 s, acts 1-5 6 s each, ending 10 s). Godot plays only Ogg Theora: convert with `scripts/tools/clip_to_ogv.sh clip.mp4 out.ogv 5` (720 wide, quality 5, no audio, about 2 MB per 10 s).
- Clips are generated from the existing stills (image-to-video) with the translate skill's `art.mjs --engine grok --video --image still.png --duration 6|10`; see docs/ART_PROMPTS_24.md. Always check frames before installing.
- `scenes/tools/CutsceneVideoShot.tscn` (windowed) proves a clip plays, covers the screen and sets the beat length.

## Game feel (20/11, `Juice` autoload; test `JuiceTest.tscn` 112 checks)
- Route reactions through `Juice`: `kill_feedback(pos, size, parent, mine)` on every enemy death (shake with some luck in it, combo count, callout at 3 / 5 / 8 / 12 / 16 / 20 then every 10, a 45 ms freeze for enemies of size 108+), `boss_death(...)` (flash, 120 ms freeze, seven delayed blasts, DESTROYED!), `pickup_feedback(...)` (sparkle + words on the ship), `popup`, `sparkle`, `shake`, `flash`.
- Combos pay NOTHING (no score, no money): the leaderboard server caps score per sector, so anything that adds score would flag honest runs.
- Coins (22/11): ONE coin per drop. `Juice.split_coins` (2-6 scattered coins) is no longer used for enemy drops: it crowded the screen. Max `Pickup.MAX_COINS_ON_SCREEN` (16) coins; a drop over that joins the nearest coin (`Pickup.merge_into_existing`, solo only). Silver < 15, gold 15-59, sapphire gem 60+ (`Pickup.coin_metal`, `_mc`). Luck: value x0.7-1.3 + 4% x3 jackpot, same average (`Pickup.roll_coin_value`), small random sideways pop. Test `CoinMergeTest`.
- `hit_stop` only ever changes a time scale of exactly 1.0, and is off in co-op, in headless runs and on the dedicated server. Do not call `Engine.time_scale` for feel anywhere else.
- `EnemyExplosion` rolls extras per burst (10% white-blue critical, double ring, rays, follow-up pops); `ScorePopup` takes `text` / `font_size`, tilts, drifts and overshoots; Main's shake is two sines per axis and adds up over a chain of kills (capped at 22).
- `Juice.effects_scale` (1.0) is the hook for a "reduce effects" setting; it is not in the settings screen yet.
- Known before this work, not caused by it: `NetClientTest` 19 of 21 and `BossNetTest` 14 of 15 on a clean checkout of 0084e93.

## Smoke check + Godot MCP (25/11)
- `scripts/tools/smoke.sh` = run before every build. Stage 1: every `scenes/tools/*Test.tscn` headless in the editor (skips window-only `CutsceneTapTest`, `QRScanTest`). Stage 2: exports a .pck with the gitignored preset "macOS Smoke (local)" (feature `smoke`) and re-runs the crash-prone flows (`RELEASE_TESTS`) on the RELEASE export template, where null-tree bugs SIGSEGV instead of printing an error (the build-5 crash). `--release-only` / `--debug-only` / test names as args; logs in `builds/smoke/logs/`.
- Release templates refuse `--main-pack` and a scene path: `Boot.gd` opens `-- --smoke=<TestName>` when `OS.has_feature("smoke")`; the pck is copied next to the template binary (`builds/smoke/tpl/`, unzipped from the 4.6.3 `macos.zip`).
- Godot MCP `@coding-solo/godot-mcp@0.1.1` (pinned) is added for THIS project only (`claude mcp add -s local`): run the project, read debug output, stop it. Editor/debug runs only: always finish with `smoke.sh` for the release stage.

## Performance (measure, do not guess)
- `godot --headless --fixed-fps 60 --path . res://scenes/tools/PerfProbe.tscn` prints CPU ms per frame on a busy sector 24 (ship untouchable, firing). 9/11: 4.30 ms -> 2.26 ms on the M-series Mac after the shot pass.
- Rules that came out of it: never `queue_redraw()` every frame on anything that exists 100 times (shots draw once, pulse through `modulate`); flatten per-frame lookups (`HitCheck` caches enemies and the ship once per frame); share collision shapes; `run/max_fps=60`.
- Headless measures scripts + physics + draw-command building, not GPU fill. Phone heat still needs a device check.

## Co-op multiplayer (in progress, started 11/11; plan + protocol + phases in `docs/MULTIPLAYER_PLAN.md`)
- Server-authoritative: one headless Godot process per room runs `scenes/net/ServerWorld.tscn` (the real `EnemySpawner` + world objects, fixed 816x1800 field). Phones keep owning their own ship, shots, damage taken, money, shop and lives.
- `scripts/net/Net.gd` (autoload `Net`, raw ENet, inert while `mode == OFF`), `ServerWorld.gd`, `NetClient.gd` (puppets, interpolation 100 ms behind the server clock, local enemy shots, kills, pickup grants), `NetBot.gd` (headless bot).
- Puppet mode: `net_puppet` / `net_id` on `Enemy` and `Asteroid` (no AI, no self-despawn, `take_damage` -> `Net.report_hit`, death via `net_kill`); `Pickup.net_id` + claim in `Player._on_area_entered`; burst pellets carry meta `net_local` (each phone bursts its own shell).
- RULE: never read a node back from a net table into a TYPED variable (`var n: Node = d.get(id)`): a freed instance makes that assignment an error that aborts the caller. That froze a bot's whole update loop on 11/11.
- Tests: `scenes/tools/NetClientTest.tscn` (no network, 21 checks incl. the freed-object race) and `scripts/net/run_loop_test.sh [sector] [duration_mul] [lag_ms] [loss] [port]` (server + 2 bots as separate processes).
- Phase 2 (11/11): `Main.gd` co-op mode (`_coop`: no local spawner, no cutscenes, pause menu without pausing, server-driven warp, catch-up jump), persistent session `Net.client` (survives the scene reload at every sector and respawn: `attach` -> SYNC + READY), `Targeting.nearest_ship` for all enemy aiming, `PartnerShip` (cosmetic, never collides), `SaveSystem.begin_coop_hold/end_coop_hold` (solo progress frozen in memory, saves are no-ops during co-op).
- Try it on the Mac: server `godot --headless --path . res://scenes/net/ServerWorld.tscn -- --port=24620 --sector=2`, then two windows `godot --path . res://scenes/net/CoopDev.tscn --position 60,60 --resolution 408x726 -- --port=24620 --name=A [--autopilot] [--coopshots=4]`. NEVER name an arg `--shots`: it wakes `scripts/tools/ShotDirector.gd` (store screenshots), and two instances delete the local save.
- More tests: `TargetingTest` 16, `PartnerShipTest` 35, `CoopHoldTest` 11.
- Phase 3 (11/11): BOSSES = `Boss`/`BossPart` puppets (`net_puppet`, `net_max_hp`, parts get their own server ids inside the boss SPAWN, broken parts arrive as snapshot flag 2, death via `net_kill`). SHARED SHOP = `Starbase` puppet only sends DOCK; the server freezes the world (`world.process_mode`, clock, snapshots) and `scripts/net/CoopShop.gd` runs the shop on both phones (LEAVE = ready, BACK TO SHOP, partner strip, then Main's GET READY); `NetClient.reset_clock()` on SHOP_CLOSE. DOWN / RESCUE = a ship out of lives is `down` (not `out`): `Main._coop_go_down`, server `RevivePod` entity, partner claims it -> REVIVE -> `_coop_return` (the normal respawn reload with 1 life); a downed ship returns anyway at the next sector; everyone down = GAME_OVER.
- Bot test knobs: `scripts/net/run_loop_test.sh <sector> <duration_mul> <lag> <loss> <port> [expected_shops]` with env `EXTRA_S/EXTRA_A/EXTRA_B` (e.g. `EXTRA_A="--die_at=12"`, `--no_rescue`), `EXPECT_REVIVES`, `EXPECT_CLEARED=0`. It asserts that no enemy shot is lost (flown + still queued at game over == sent). `BossNetTest` 15.
- Phase 4 (11/11, all on the Mac, nothing on GCP): LOBBY SERVICE `server/lobby/lobby.js` (Node, no deps: friend rooms by 6-char code, Play-now matching per PROTO, one headless room process per room from a port pool, signed requests, limits; test `python3 server/lobby/test_lobby.py`, 27). ROOM waiting state in ServerWorld (LOBBY / GO / REFUSED, closes itself when empty or unfilled). SCREENS `scripts/net/CoopLobbyUI.gd` (extends OnlineUI; opened by the CO-OP button on the start screen, shown only when `LobbyApi.available()`), `LobbyApi.gd` (signed client; `PROD_URL` is still empty, debug builds use http://127.0.0.1:24600), `CoopSession.gd`, `QRCode.gd` (QRCodeTest 33, decoded back with zbarimg), result screen in `Main._coop_end`.
- Try the lobby on the Mac: `LOBBY_PORT=24600 node server/lobby/lobby.js`, then two windows `godot --path . --position 60,60 --resolution 408x726 -- --lobby=http://127.0.0.1:24600 --name=ACE --pid=00000000-0000-4000-8000-0000000000a1 --coop_auto=friend` and `... --name=VIPER --pid=...b2 --coop_auto=join` (or `quick` on both; add `--autopilot --coopshots=1.5`). `--pid` is needed because two windows are one installation and the lobby never matches a player with themselves. In zsh do not put several args in one variable (it is passed as ONE argument).
- `ScriptLoadTest` (every script must compile in the running project) is the check for parse errors: `godot --import` and `--check-only` do not catch them reliably.
- RECONNECT (11/11, PROTO 6): a phone whose link dies mid-run keeps its seat for 60 s (`ServerWorld.reconnect_secs`, seat `away`; LINK 0/1/2 tells the partner). `NetClient` retries every 3 s for 45 s with the token from HELLO (`[JOIN, proto, name, old_peer, token]`), the server rebinds the new connection to the old peer id (`Net.rebind`) and answers RESUME + a full SYNC; the phone rebuilds its puppets and catches up on sector / shop / rescue. App in the background > 3 s = `Net.drop_link()` on resume. Leaving on purpose sends disconnect code `Net.BYE` (no window). The shop and the next sector never wait for an away phone. Test `scripts/net/run_reconnect_test.sh` (return, expire, drop in shop); demo `CoopDev --drop_at=12 --drop_secs=6`.
- AI PARTNER (11/11): `scripts/net/AiPilot.gd` lives INSIDE the room server (`ServerWorld --bots=1`, seat peer id 900, takes its seat when the first human joins). Traits aggression / greed / caution / skill from its own RNG drive flying, dodging (the server's real enemy shots), column fire (`dps()`), pickups (GRANT), docking, shopping with its own money (SHOP_BOUGHT, half the visits it waits for the human then lingers 0.5-4 s), lives, down / rescued / rescues the human's pod. 50% labelled ("VIPER · AI"), 50% disguised (human-looking name); `GO` carries `partner_kind` (0 human, 1 labelled, 2 disguised) -> telemetry `coop_start` / `coop_end` field `pk`. No human left in the run = run over. Lobby: a lone Play-now player gets an AI room after 55-95% of `QUICK_WAIT_MS` (`BOT_FILL=0` turns it off). Test `scripts/net/run_ai_test.sh` (play + shop, AI rescues human, human rescues AI, no human = over); hooks `--bot_frail`, NetBot `--no_pickups`. A new `class_name` needs `godot --headless --import` once before headless runs see it. Bot games use a server room for now (the plan's "run it on the phone" is not built).
- CO-OP BALANCE (11/11, first guess, NOT playtested by humans): `GameState.coop_players` (set only by the room server to the ships flying now; 1 everywhere else) -> enemies x1.5 HP, bosses and parts x1.7 HP with two ships (`COOP_ENEMY_HP_PER_EXTRA`, `COOP_BOSS_HP_PER_EXTRA`), back to solo numbers for whatever spawns while a partner is down. MONEY pickups are shared: the grabber gets it, everyone else gets the same amount (`SHARE`). Test `CoopBalanceTest` 7.
- INVITE + QR (11/11): invite page `docs/join/index.html` (GitHub Pages with the privacy page, live only after a push: https://yanipan.github.io/skybreaker/join/?c=CODE; `CoopLobbyUI.INVITE_URL`). Friend screen shows the QR on a branded card. IN-GAME SCANNER: `scripts/net/QRScan.gd` (finder search, affine grid, no perspective fix, Reed-Solomon used as a checksum so a bad read is "" and never wrong text; `QRScanTest` 24 with synthetic camera frames) + `CoopLobbyUI._scan_screen` (JOIN WITH CODE > SCAN QR CODE, phones only; `--scan --coop_auto=scan` on desktop). The camera part (permission, feed format, `CameraTexture.get_image`, preview orientation) has NOT run on a phone. Presets: iOS camera usage text, Android `permissions/camera`. Store / policy changes for the co-op release are drafted in `docs/COOP_STORE_NOTES.md` (not applied).
- Not built yet: GCP deploy (phase 5, needs Yaniv's OK to spend), pre-made messages. Known open: `CutsceneTapTest` has 4 failures that predate co-op; the phone clock estimate lags after a server hitch (follows down only 0.04 s per second).

## Store / Release
- `docs/STORE_SUBMISSION.md` — submission runbook
- `docs/APP_STORE_COPY.md` — store listing copy
- `docs/PRIVACY_POLICY.md` — privacy policy
- `docs/SAVE_SCHEMA.md` — save file schema reference
- Target: iOS + Android via Godot export (not EAS — native Godot export)

## Source of Truth Docs
- `GAME_DESIGN_DOC.md` — full design doc
- `ROADMAP.md` — phase checklist (NOTE: shows Phase 0 but project is nearly complete)
- `TASKS.md` — active task list (stale — update when working)

## Co-op cloud server (12/11)

- GCP VM `skybreaker-coop` (e2-micro, Debian 12, europe-west3-b), static IP `skybreaker-coop-ip` = 35.246.144.83, firewall rule `skybreaker-coop-game` (tcp 80/443, udp 24800-24839, tag `skybreaker-coop`). Lobby URL `https://playskybreaker.shimonster.com` (Cloudflare DNS A record, DNS only / grey cloud: UDP cannot go through the proxy; since 14/11, also `PUBLIC_HOST` in lobby.env). The old `https://35-246-144-83.sslip.io` stays in the Caddyfile for builds <= 27 (Caddy + Let's Encrypt in front of `lobby.js` on 24600, which is not open to the internet).
- Project id and SSH access are in the private project memory, not in this public repo. Service `skybreaker-lobby` (systemd, env in `/etc/skybreaker/lobby.env`, root-only, holds SB_SIG_KEY), files in `/opt/skybreaker/{bin,lobby}`, `MAX_ROOMS=4` (four games at once measured 12/11: 105 MB and 4% CPU each, 394 MB left), 1 GB swap file.
- Rooms run from the export preset "Linux Server" (dedicated server, visuals stripped; the preset lives in the gitignored `export_presets.cfg`). Export templates refuse `--path`, `--main-pack` and a scene path, so `Boot.gd` switches to `ServerWorld.tscn` when `OS.has_feature("dedicated_server")`; the lobby uses `ROOM_EXPORTED=1`. Telemetry and Online are off on that feature. `run/flush_stdout_on_print.dedicated_server=true` is required: the lobby reads the room's stdout.
- Deploy a new server build: `server/deploy/push_build.sh <user>@<server>` (restarts the lobby, cuts running games). First-time setup: `server/deploy/setup_vm.sh <hostname>`.
- Check it: `python3 scripts/net/cloud_smoke.py https://playskybreaker.shimonster.com` (two bots play a friend room over the internet). Measured there: about 110 MB and 4-5% CPU per room.
- A protocol change (`Net.PROTO`) needs the server build pushed before phones with the new build can play.
