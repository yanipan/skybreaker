# Sound pass (27/11/2026)

Work list: `docs/quality/audits/sound_review.md` (findings 1-4, 6 and part of 5, 7, 13, 14) and the sound rows of `docs/quality/audits/game_feel_review.md`. Everything below was measured, not heard. Files touched: `scripts/autoloads/AudioManager.gd`, `scripts/tools/SfxTest.gd` (checks added, none weakened), new `scripts/tools/make_ui_sfx.py`, `make_music_b.py`, `make_audio_previews.py`, `sfx_measure.py`, new files under `assets/audio/`, `docs/audio_preview/`. No old audio file was changed or deleted.

## API for the screens (stable)

```gdscript
AudioManager.ui(&"tap")            # interface sounds, returns true if it played
AudioManager.event(&"boss_arrive") # moments
AudioManager.set_music_volume(0.8) # 0..1, saved; get_music_volume()
AudioManager.set_sfx_volume(1.0)   # 0..1 effects AND narration, saved; get_sfx_volume()
```

- `ui(name)`: `tap`, `back`, `open`, `close`, `toggle_on`, `toggle_off`, `error`, `buy`, `cannot_afford`, `maxed`, `count_tick`, `reward`, `new_badge`.
- `event(name)`: `shield_hit`, `shield_break`, `hull_hit`, `low_hull_on`, `boss_arrive`, `boss_phase`, `sector_clear`, `warp`, `countdown_3`, `countdown_2`, `countdown_1`, `countdown_go`, `death`, `game_over`, `new_best`, `victory`, `extra_life`, `coach_show`.
- Unknown names do nothing (return false). Every name has a cooldown (40 ms for taps up to 5 s for victory); a repeat inside it is ignored, so a screen can never machine-gun a sound. Names that are the same moment share one cooldown (`back`/`open`/`close`, `toggle_*`, `error`/`cannot_afford`/`maxed`, `shield_hit`/`shield_break`, `buy` with `play_pickup(&"shop_buy")`, `extra_life` with `play_pickup(&"extra_life")`), so calling both the old and the new hook plays once.
- `count_tick` climbs G5 A5 B5 D6 E6 G6 A6 (whole semitones) while ticks come less than 300 ms apart, then turns over the top three: call it once per counter step.
- Big moments duck the music (`boss_arrive` -5 dB, `game_over` and `victory` -8 dB, ...) and bring it back by themselves. The player's own hits dip every weapon voice 6 dB for 0.28 s.
- Volume: slider value squared (0.5 = -12 dB), 1.0 = designed level, 0 = silent (nothing is even started). Saved as floats in `SbPrefs` (`user://ui_prefs.cfg`, keys `music_volume`, `sfx_volume`) and applied at boot. SbPrefs stores floats fine; no own cfg file was needed.
- Every existing function, constant and call site works as before (`play_sfx`, `play_pickup`, `play_explosion`, `play_combo`, `SFX_*`, music and narration calls, haptics).

### Kit click
SbKit plays `SbTheme.CLICK_SOUND_PATH` (`res://assets/audio/sfx/ui/ui_click.wav`) on every `SbKit.button` / `icon_button` press when that file exists. It now exists, and `play_sfx` hands it to `ui(&"tap")` (UI voice, tap level, cooldown). **A screen built with SbKit buttons needs no call at all.** A plain Godot `Button` that is not from the kit calls `AudioManager.ui(&"tap")` in its `pressed` handler. Never call both.

## Call sites for the screen agents

| Where (owner) | Add |
|---|---|
| `Main._feel_countdown_tick(n)` | `AudioManager.event([&"countdown_go", &"countdown_1", &"countdown_2", &"countdown_3"][n])` |
| `Main._feel_boss_arrive()` | `AudioManager.event(&"boss_arrive")` |
| `Main._feel_boss_phase()` | `AudioManager.event(&"boss_phase")` |
| `Main._feel_sector_clear()` | `AudioManager.event(&"sector_clear")` |
| warp start (`Main`, where `_warp_active` turns on) | `AudioManager.event(&"warp")` |
| `Main._feel_game_over()` | `AudioManager.event(&"game_over")` |
| game over card, when `new_best` (Main.gd around the `new_best` flag) | `AudioManager.event(&"new_best")` about 1.5 s after the card appears |
| `Main._feel_victory()` | `AudioManager.event(&"victory")` |
| death screen / respawn wait (Player.gd already plays the explosion) | `AudioManager.event(&"death")` |
| `StarbaseShop._feel_shop_open()` / `_feel_shop_leave()` | `AudioManager.ui(&"open")` / `AudioManager.ui(&"close")` |
| `StarbaseShop._feel_cannot_afford()` | `AudioManager.ui(&"cannot_afford")` |
| `StarbaseShop._feel_maxed()` | `AudioManager.ui(&"maxed")` |
| `StarbaseShop._on_buy` | nothing: it already plays `play_pickup(&"shop_buy")` (same as `ui(&"buy")`) |
| shop money counter rolling | `AudioManager.ui(&"count_tick")` per visible step |
| settings toggles / sliders (StartScreen settings) | `ui(&"toggle_on")` / `ui(&"toggle_off")`; sliders call `set_music_volume(v)` / `set_sfx_volume(v)` on change and read `get_*()` to place the knob; a test sound on release: `ui(&"tap")` |
| menu panels / popups open, close, back | `ui(&"open")`, `ui(&"close")`, `ui(&"back")` |
| wrong input (bad code, name refused) | `ui(&"error")` |
| reward screens, rank up (OnlineUI) / new badge | `ui(&"reward")` / `ui(&"new_badge")` |
| `SbCoach` guide appears | `AudioManager.event(&"coach_show")` |
| HUD shield / hull / low hull (`Main._feel_shield_hit`, `_feel_shield_break`, `_feel_low_hull`) | **nothing.** Player.gd's existing calls already play shield hit, shield break (when the hit took the last pip) and the hull crunch; the low-hull warning is automatic (AudioManager polls the ship 4 times a second, at or under 30% hull, same as `Main.LOW_HULL_FRAC`). A duplicate call is absorbed by the cooldowns, but do not add one. |
| `Boss.gd` / `EnemySpawner.gd` (no owner in this pass) | if `Main._on_hud_boss_spawned` is not reached for some boss, call `event(&"boss_arrive")` at the boss's entry |

## What changed inside AudioManager

1. **Voices by role.** Before: 16 shared voices, round robin; the phaser stole boss deaths and the extra life after about a second. Now 26 voices in five pools: weapons 6 (player and enemy fire, equal priority so enemy shots are not starved), impacts 6 (explosions, rocks, parts, the player's hits on top priority), rewards 6 (coins, pickups, combos, shop), UI 3, big moments 5 (boss death, player death, extra life, sidekick, full repair, combo max, red alert, every sting). A new sound takes a free voice of its own pool, else the least important then oldest one, never a more important one; otherwise it is dropped. Gunfire can only cut gunfire. `voices_dropped` counts drops.
2. **Hits.** `SFX_SHIELD_HIT` is now a real stream (was `null`), so Player.gd's existing `if SFX_SHIELD_HIT != null` branch plays it with no change to Player.gd. `play_sfx` turns it into `event(&"shield_hit")`, which plays `shield_break` when the ship's `shield` is under 1 after the hit. `SFX_TAKING_IMPACT` now returns the hull crunch (Player.gd only uses it for hull hits once the shield branch is live). `takingimpact.mp3` stays on disk.
3. **Missile launch.** `SFX_MISSILE_LAUNCH` returns `weapons/missile_launch.wav` (0.30 s whoosh), at most one per 150 ms, trim -1.5 dB. `missilelaunch.mp3` stays on disk. Beam start trimmed -1.5 dB (only to bring its +0.2 dBFS decoded peak under full scale; its level already matches the phaser wash).
4. **Music loop.** Plays the file once from the top, then repeats only bars 8-46 (14.78 s to 86.78 s, 39 bars), handed over on a bar line between the two music decks (next deck starts 0.15 s early, equal-power, old deck out over 0.3 s). Bars 47 and 8 are both the Am7 bar of the track's Am7 G G G cycle, so the jump follows the song. The body alternates with section B (`bg_music_b.mp3`, 16 bars), then back to bar 8. Safety net: the MP3s get `loop = true` with `loop_offset` at the body / B start, so a missed hand-over (app suspended) wraps into the body, never into the intro. Cutscene music and narration ducking work as before (FinaleTest passes).
5. **Ducks.** Sting ducks and the narration duck combine (deepest wins) in `_music_target_db()`, which also carries the music volume.
6. `warm_assets` no longer decodes the unused `coinpickup.mp3` / `electric_powerup_zap.mp3` (review finding 14).

## Measurements

New files, as played (phone band = loudest 100 ms after a 300 Hz high-pass + the table volume). Every file is normalised to -10 dB phone level with the peak capped at -0.9 dBFS, then the class volume is set in AudioManager.

| Name | File | Dur s | Peak dBFS | RMS dB | Played dB | <150 Hz | 2-5 kHz | >6 kHz | Strongest note |
|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| tap | ui/ui_click.wav | 0.090 | -0.9 | -10.4 | -17.9 | 0% | 2% | 0% | D6 +1c |
| back | ui/ui_back.wav | 0.115 | -2.2 | -10.5 | -17.0 | 0% | 1% | 0% | A5 -4c |
| open | ui/ui_open.wav | 0.115 | -2.1 | -10.5 | -17.0 | 0% | 1% | 0% | D6 -2c |
| close | ui/ui_close.wav | 0.115 | -2.0 | -10.4 | -17.0 | 0% | 1% | 0% | E5 -5c |
| toggle_on | ui/ui_toggle_on.wav | 0.115 | -1.9 | -10.5 | -17.0 | 0% | 1% | 0% | E6 -2c |
| toggle_off | ui/ui_toggle_off.wav | 0.115 | -1.4 | -10.5 | -17.0 | 0% | 1% | 0% | B5 -3c |
| count_tick | ui/ui_count_tick.wav | 0.060 | -2.6 | -7.7 | -17.0 | 0% | 1% | 0% | G5 -0c |
| error | ui/ui_error.wav | 0.270 | -1.7 | -10.6 | -14.0 | 0% | 0% | 0% | A4 -0c |
| cannot_afford | ui/ui_cannot_afford.wav | 0.300 | -0.9 | -12.3 | -14.3 | 0% | 0% | 0% | B4 +2c |
| maxed | ui/ui_maxed.wav | 0.630 | -4.1 | -14.6 | -14.0 | 0% | 4% | 0% | G6 +4c |
| reward | ui/ui_reward.wav | 0.900 | -5.2 | -15.5 | -11.0 | 0% | 4% | 0% | B5 -2c |
| new_badge | ui/ui_new_badge.wav | 1.040 | -3.8 | -15.9 | -11.0 | 0% | 27% | 1% | G6 +0c |
| coach_show | ui/ui_coach_show.wav | 0.570 | -5.2 | -16.7 | -14.0 | 0% | 1% | 0% | B5 -1c |
| shield_hit | events/shield_hit.wav | 0.460 | -3.5 | -15.8 | -8.0 | 0% | 3% | 0% | B5 -5c |
| shield_break | events/shield_break.wav | 0.800 | -5.3 | -15.1 | -8.0 | 0% | 3% | 1% | B5 -1c |
| hull_hit | events/hull_hit.wav | 0.220 | -2.7 | -12.4 | -8.0 | 0% | 16% | 5% | unpitched (crunch) |
| low_hull_on | events/low_hull_on.wav | 0.650 | -1.6 | -15.1 | -12.0 | 0% | 0% | 0% | D5 -8c |
| boss_arrive | events/boss_arrive.wav | 2.700 | -1.5 | -12.7 | -10.0 | 8% | 1% | 1% | G3 +9c |
| boss_phase | events/boss_phase.wav | 1.080 | -2.3 | -12.8 | -10.0 | 9% | 3% | 1% | D4 +8c |
| sector_clear | events/sector_clear.wav | 2.227 | -4.1 | -15.7 | -10.0 | 0% | 4% | 1% | G4 -2c |
| warp | events/warp.wav | 1.680 | -0.9 | -17.8 | -11.4 | 0% | 8% | 11% | G6 +6c (after a G4-G6 glide) |
| countdown_3 | events/countdown_3.wav | 0.390 | -5.1 | -14.3 | -12.0 | 0% | 0% | 0% | G4 -3c |
| countdown_2 | events/countdown_2.wav | 0.390 | -5.4 | -15.2 | -12.0 | 0% | 1% | 0% | B4 +6c |
| countdown_1 | events/countdown_1.wav | 0.390 | -6.0 | -15.2 | -12.0 | 0% | 0% | 0% | D5 -5c |
| countdown_go | events/countdown_go.wav | 0.760 | -5.5 | -18.3 | -12.0 | 0% | 3% | 0% | G5 +7c |
| death | events/death.wav | 1.470 | -5.6 | -12.9 | -10.0 | 0% | 0% | 0% | G4 -1c |
| game_over | events/game_over.wav | 3.638 | -6.4 | -14.0 | -10.0 | 0% | 0% | 0% | D5 -1c |
| new_best | events/new_best.wav | 2.622 | -4.5 | -16.0 | -10.0 | 0% | 6% | 1% | G5 +12c |
| victory | events/victory.wav | 5.066 | -4.0 | -15.1 | -10.0 | 0% | 3% | 0% | G4 -5c |
| missile_launch | weapons/missile_launch.wav | 0.300 | -0.9 | -16.1 | -17.6 | 0% | 29% | 15% | unpitched (whoosh) |

Summary: 30 files; all 28 pitched ones on G A B D E within 12 cents; countdown G4 B4 D5 G5 = +4, +3, +5 semitones; every file under 10% energy below 150 Hz (rule: 25%); 2-5 kHz share at most 29% (missile, a noise whoosh), 27% for the badge sparkle, everything else 16% or less, no fundamental above G6; UI taps 60-115 ms. Class levels (played): taps -17.9 to -17.0, answers -14.3 to -14.0, rewards -11.0, hits -8.0, warnings -12.0, stings -11.4 to -10.0.

Mix (simulated with the real files, the new pools, cooldowns, ducks; `make_audio_previews.py`):

| | Before | After |
|---|---|---|
| One missile launch, phone band, as played | -5.8 dB | -17.6 dB (11.8 dB lower) |
| Missile salvo wash 2.8 / 4 / 5.2 per s, phone-band RMS | -4.0 / -2.5 / -1.4 dB | -23.0 / -21.3 / -20.3 dB (phaser wash -16.8 to -14.8) |
| 20 s missile fight + kills + enemy fire: peak, samples over full scale | +11.8 dBFS, 254,491 | +3.6 dBFS, 460 (stacked hits + kills; no limiter on Master yet) |
| Shield hit over the phaser wash (phone band) | -18.3 dB | +4.1 dB (break +4.7) |
| Hull hit over the phaser wash | -13.3 dB | +6.7 dB (over missiles +8.5) |
| Boss death under 30 more shots | cut | plays to the end (old pool: cut) |
| Sounds dropped in a 20 s firefight at phaser cap | n/a | 0 |
| Music seam (50 ms levels across the bar line) | 3 s at -50 to -92 dB, 15 s intro | -29.7 to -11.2 dB, same range as an ordinary bar line inside the body (-28.3 to -12.8) |
| Section B (16 bars, 30.24 s): RMS bars 0-7 / 8-15 vs body | | -16.0 / -15.2 vs -13.6 dB (a breather), peak -0.7 dBFS |

## Tests

`HOME=<scratch> godot --headless --path . res://scenes/tools/SfxTest.tscn` (run `--import` once after new assets).

- SfxTest: 412 checks, 0 failed (183 before; the 229 new ones: API names to loaded streams, cooldowns, pools, routing, missile, shield / break / hull through Player's call sites, low hull, kit click, duck, volume + SbPrefs, music loop plan, pitch of 28 files measured from the WAVs by a Goertzel scan, countdown and count-tick ladders, class levels within 3 dB).
- Mutation proof: the test itself runs the 20-shot burst twice; with `shared_pool_for_test` (the old 16-voice round robin) the reward and boss death are stolen, and the check `MUTATION: with one shared pool the burst steals them` asserts that. Forcing the shared pool in AudioManager (`used_pool = POOL_SHARED`) makes SfxTest fail 5 checks, the burst check first.
- JuiceTest 112/0, HapticsTest 13/0, ScriptLoadTest 166/0, FinaleTest 0 failures, KitTest 69/0.
- Runtime probe (headless, real AudioStreamPlayers): body end -> B at 0.60 s into B, B end -> body at 15.27 s (bar 8 is 14.78 s): both hand-overs fire.

## Previews (`docs/audio_preview/`, MP3, Godot-ignored)

`sounds/<name>.mp3` each new sound alone at its game level; `all_new_sounds.mp3` (order: tap, back, open, close, toggle_on, toggle_off, count_tick, error, cannot_afford, maxed, buy, reward, new_badge, coach_show, shield_hit, shield_break, hull_hit, low_hull_on, boss_arrive, boss_phase, sector_clear, warp, countdown_3, countdown_2, countdown_1, countdown_go, death, game_over, new_best, victory, extra_life, missile_launch); 20 s mixes over the real music: `mix_firefight_hits`, `mix_shop_three_buys`, `mix_countdown`, `mix_game_over`, `mix_victory`, `mix_missile_before`, `mix_missile_after`; music: `seam_body_to_b`, `seam_b_to_body`, `seam_body_to_body`, `music_body_b_body` (20 s of body, all of B, 12 s of body). Rebuild: `python3 scripts/tools/make_ui_sfx.py`, `make_music_b.py`, `make_audio_previews.py` (numpy + scipy, ffmpeg with libmp3lame).

## Only ears can judge

- Whether the new sounds are pleasant and fit the coin bell; whether `error` / `cannot_afford` read as "no" without sounding like a scolding; whether the hull crunch is clear but not scary for an 8-year-old.
- Section B: whether the filtered breakdown with the bell arpeggio sounds like the same song, and whether it should exist at all (the track still loops without it: delete `bg_music_b.mp3` and the body repeats on its own).
- The seams: whether the downbeat lands cleanly. Godot's MP3 decoder may or may not skip the encoder delay that ffmpeg removes (about 25 ms); if B is late or early against the body, adjust `BG_B_FIRST_DOWNBEAT_SEC`.
- Whether the 6 dB weapon dip on hits is noticeable as a "pump"; whether -8 dB under victory / game over is too much.
- Real phone speakers (the 300 Hz high-pass is a stand-in) and slider feel.

## Left for others / next

- No limiter on Master: stacked hits and kills still reach +3.6 dBFS in the missile mix. `default_bus_layout.tres` (owned by another agent) should add Music, SFX, Voice buses and a Limiter at -1 dB on Master (review finding 5).
- Player.gd: the beam start sound is not stopped on release (rings 3 s, finding 13); enemy beam wind-up has no sound; the phaser shot (`playershot1.mp3`, 2 s, 44% below 150 Hz) and the enemy shots / torpedo MP3s still break the phone rule (finding 7, 8); DC offset in five arcade pickups (finding 9, `lead()`); narration loudness (finding 10).
- CLAUDE.md audio section should point to this file (not edited here).

## Rock sounds (27/11, rock feel pass)

Made by `scripts/tools/make_rock_sfx.py` (numpy, the arcade kit, seeded) into `assets/audio/sfx/rocks/`; played by `AudioManager.play_rock_tick / play_rock_crunch / play_rock_last_hit` from `Asteroid.gd`, impact pool. None of them use the explosion window or the global RNG (variants rotate, the streak climbs by rule), so a seeded run is unchanged (QRockTest). Every file normalised to -10 dB phone level (a 45 ms tick reads lower in a 100 ms window), then:

| Name | Files | Dur s | Peak dBFS | RMS dB | Phone dB | Volume dB | Played dB | <150 Hz | 2-5 kHz | >6 kHz | Note |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| hit tick | rock_tick_1..3 | 0.045 | -0.9 | -12.0 to -12.2 | -15.5 to -15.7 | -11.5 | -27.1 | 0% | 5-6% | 1% | stone body B5 -0c, D6 +0c, E6 +0c |
| crack crunch | rock_crunch_1..3 | 0.18-0.21 | -0.9 | -12.6 to -13.1 | -10.5 to -10.8 | -6.0 | -16.6 | 0% | 25-30% | 6-7% | unpitched (grit + grains) |
| last hit (streak) | rock_step_0..8 | 0.51 | -2.6 to -4.4 | -15.4 to -16.8 | -10.0 | -6.0 - 0.25 x step | -16.0 to -18.0 | 0% | 0-2% | 0% | G4 A4 B4 D5 E5 G5 A5 B5 D6, all within 2 cents |
| (existing) rock break | arcade/rock_break_1..3 | 0.29-0.38 | -0.9 | -10.6 | -6.0 to -6.8 | -8.0 | -14.3 | 3% | 25% | 17-23% | unpitched |

Limits: a tick at most once per 70 ms per rock and once per 35 ms for all rocks, priority LOW (never takes a voice from an explosion or a hit; dropped instead). Crunch once per crack stage (MEDIUM / LARGE only; a SMALL rock's stage plays a tick), 60 ms cooldown. Last-hit note on MEDIUM / LARGE breaks, a pentatonic step up for each rock broken within 900 ms of the one before, then the top three turn over (same rule as the coins), 50 ms cooldown. SfxTest checks files, notes, the ladder steps (2 2 3 2 3 2 2 3 semitones), levels against the break and the limits.

Only ears can judge: whether the tick is audible at all over gunfire on a phone (it is 13 dB under a break on purpose), whether the crunch reads as stone, and whether a long streak (top notes repeating) gets tiresome in a meteor shower.
