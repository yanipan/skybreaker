# Skybreaker sound review (27/11/2026)

Independent, measured review of the current working tree (branch `quality-pass`, uncommitted state). Nothing in the game was changed. Nobody listened to anything: every claim below comes from decoding the files (ffmpeg 9.0.2, 44.1 kHz float) and measuring them with numpy/scipy, plus reading `scripts/autoloads/AudioManager.gd`, `Juice.gd`, `scripts/tools/make_arcade_sfx.py` and every `AudioManager.` call site. Scripts and raw JSON: `/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/sound/` (`analyze.py`, `extra.py`, `mixsim.py`, `tables.py`; temporary folder).

How "played level" is measured: the loudest 100 ms of the file after a 300 Hz high-pass (a rough phone speaker), plus the `volume_db` the code passes. "Mix simulation" sums the real files at their code volumes and real cadences (no pool limit) for 4 s.

## Ranked findings

| # | Finding | Evidence | Harm to a kid player | Fix | Size | Risk to saves / revenue |
|---|---|---|---|---|---|---|
| 1 | **The missile weapon's launch sound swamps and clips the whole mix** | `missilelaunch.mp3` is 3.0 s, stays within 3 dB of full scale for 1 s, decoded peak +2.3 dBFS with 4,720 samples over full scale. Played at -4 dB every salvo (`Player.gd:1045`); salvo rate is 2.8/s at L1, about 3/s at L10, 5.2/s at L30. Mix simulation of missiles alone at 2.8/s: RMS -1.7 dB, peaks +8.8 dBFS, 40,000 samples over full scale in 4 s. The music sits at RMS -18.9 dB, so the missile wash is about 17 dB above the music. A coin under missiles + small kills: -12.8 dB below the wash in its own band (600-4000 Hz). | With missiles selected the game is a constant distorted roar. Coins, combos, power-ups and warnings vanish under it. A parent hears this and mutes the phone. | Replace with a 0.25-0.4 s whoosh (synthesize in `make_arcade_sfx.py`, under 25% below 150 Hz), play at about -12 dB, at most one launch sound per 150 ms. Until then: trim the file to 0.4 s with a 60 ms fade and drop the call to -12 dB. | quick | none |
| 2 | **Sounds are cut off by the gun: 16 shared voices, round robin, no priority** | `SFX_POOL_SIZE = 16` (`AudioManager.gd:19`), `play_sfx` takes the next player whatever it is still playing (`AudioManager.gd:350-358`). The phaser alone calls it 6.9-12 times per second (`Player.gd:1048`), plus enemy shots and up to 3 explosions per 70 ms. At 15-20 calls/s every sound lives about 0.8-1.1 s before a shot steals its voice. Longer than that: boss death 2.9 s (its falling rumble starts at 1.05 s, the glitter at 1.2-2.3 s), extra life 1.04 s, full repair 1.08 s, combo max 0.98 s, every legacy MP3 (2-3 s). | The biggest reward moments (boss death, extra life) are chopped mid-sound while the kid keeps firing. Feels cheap, and the reward never lands. | Split the pool by role: weapons (6, may steal each other), enemy (4), rewards and warnings (6, never stolen by weapons; steal only the oldest of their own role). Or keep one pool and steal the oldest weapon voice first. Add a check in `SfxTest` that a boss explosion survives 30 shots. | medium | none |
| 3 | **Getting hit is almost silent; no shield-break or low-hull sound** | Shield absorbing a hit plays `takingimpact.mp3` at -8 dB (`Player.gd:270`): -25.7 dB played, the quietest event in the game. Hull hit: same file at -3 dB, -20.7 dB. The file has 61% of its energy below 150 Hz and loses 3.0 dB on a phone. Mix simulation: shield hit is 18 dB under the phaser wash and 27 dB under the missile wash; hull hit 13 / 22 dB under. `SFX_SHIELD_HIT` is `null` (`AudioManager.gd:79`). The last shield pip breaking has only a flicker. No sound below low hull. | The kid does not notice being hurt, so deaths feel like they came from nowhere ("unfair"). This is the most important information the ears could give and it is missing. | Two new synthesized one-shots: shield "tink" (bright bell + noise, in G pentatonic, e.g. E6/B5, -4 dB) and hull "crunch" (1-3 kHz body, -2 dB); a distinct shield-break sound; a soft repeating beep or heartbeat while hull is under 30% (stops when repaired). | quick (hits) / medium (low hull) | none |
| 4 | **The only game track has a 3 s hole and a 15 s soft intro every 90 s** | `basic-bg-music.mp3` (90.0 s, G major, 129 bpm). Last 3 s fade -35 -> -50 -> -72 -> -92 dB; the file starts at -55 dB, -37 dB in second 2, and the first 15 s run 6-8 dB under the body (-16 to -19 dB vs -10 to -11 dB per second). `loop=false, loop_offset=0` in the `.import`; code sets `loop = true` (`AudioManager.gd:198`), so the whole file including fade and intro repeats. It is the one track for boot, menu, all 24 sectors, every boss, the shop, game over and victory. | Every minute and a half the music drops out and restarts like the game hiccupped. Over a 30 min session the same 90 s repeats about 20 times. | Quick: set `loop_offset` to the bar where the full groove starts (about 15 s, find the bar line by ear) and cut the last 3 s of fade, so repeats go body to body. Medium: add a boss track and a calm menu/shop track (same tempo and key, or switch on scene change with the existing crossfade). | quick / medium | none |
| 5 | **No sound settings and no audio buses** | Code sends players to buses `Music` and `SFX`, but the project has no `default_bus_layout.tres`, so Godot plays everything on Master. No limiter anywhere, so the overs in #1 reach the speaker. SETTINGS has LANGUAGE, joystick side, JOYSTICK, VIBRATION, PLAY STATS; nothing for music or sound (`StartScreen.gd:497-559`). Narration also goes to `SFX` (`AudioManager.gd:171`). | A parent cannot turn the music off and keep the effects (or the reverse); the only option is the phone's volume. Kids' games without a music toggle draw store reviews. | Add `default_bus_layout.tres` with Music, SFX and Voice buses and a Limiter (or Compressor + Limiter, -1 dB ceiling) on Master. Add MUSIC: ON/OFF and SOUND: ON/OFF (or sliders) to SETTINGS, saved through GameState like `haptics_enabled`. Move narration to Voice. | medium | low (new save field; old saves must default to ON) |
| 6 | **Many player-visible events have no sound** | See the coverage table below: no sound on any menu or shop button, pause, resume countdown, shop open/leave, cannot afford, boss arrival, boss phase change (ENRAGED / ESCORTS banner), sector complete, warp, game over, new best score, victory, leaderboard, co-op join or partner events, enemy beam wind-up. Buttons only buzz (`haptic_tick`). `RED ALERT` sounds only for meteors and the mega asteroid (`EnemySpawner.gd:189, 407, 504`), not for bosses. | Big moments (boss arrives, sector done, victory, a new best) fall flat; menus feel dead; a silent "cannot afford" reads as a broken button. | One `ui_click` (wired the same way as `haptic_tick`, through `node_added`), `ui_back`, `deny`, countdown tick + GO, boss arrival sting, phase-up sting, sector-clear jingle, game-over and victory jingles, new-best fanfare. All synthesized in G with `make_arcade_sfx.py`. | medium | none |
| 7 | **The legacy MP3s break the project's own phone rule (under 25% below 150 Hz)** | Share of energy below 150 Hz: `torpedoexplosion.mp3` 79% (loses 8.7 dB on a phone), `takingimpact.mp3` 61%, `playershot1.mp3` 44%, `beamsound.mp3` 38%, `missilelaunch.mp3` 29%. The arcade set meets the rule (explosions 2-22%). Played level: torpedo blast -14.2 dB vs explosion median -9.3 dB. | The torpedo, a weapon the kid saves up for and buys upgrades of, sounds weaker on a phone than an ordinary kill. | Rebuild these five in `make_arcade_sfx.py` (the `explosion()` recipe already starts the boom high for phones); torpedo blast as a bigger `large` with tier layering. | medium | none |
| 8 | **Legacy MP3s are clipped, padded and too long for their role** | Samples over full scale after decoding: beamsound 927 (+1.5 dBFS), missilelaunch 4,720 (+2.3), fire2 647 (+2.0), fire4 168, torpedofire 97, spaceship_exploding 52, torpedoexplosion 39. `fire1.mp3` starts with 154 ms of silence (an enemy shot heard 154 ms late), `fire4.mp3` ends with 701 ms of silence. The phaser shot is 2.0 s with a 1 s body for a gun that fires 12 times a second; enemy shots are 2.0 s each. | Distortion on loud moments; the strafer shot sound lags its bullet; long tails feed #1 and #2. | Trim each to its audible length (shot 0.15 s, enemy shots 0.3 s), remove leading silence, normalize to -1 dBTP, save as WAV like the arcade set (no MP3 start delay). | quick | none |
| 9 | **DC offset in five synthesized pickups** | Mean sample value: `power_phaser.wav` -0.206 (27% of its power is DC), `sidekick_join.wav` -0.195 (20%), `combo_max.wav` -0.121 (10%), `combo_up.wav` -0.056 (4%), `power_missile.wav` -0.060 (3%). Cause: `lead()` uses a pulse wave with duty 0.25, whose mean is -0.5 (`make_arcade_sfx.py`, `lead`). These lose 2.4-2.7 dB of loudness on a phone for the same peak. | Mild: these sound a bit quieter than they should and can thump at start/end on some speakers. | Subtract the mean in `lead()` (or a 20 Hz high-pass in `finish()`), regenerate, re-run `SfxTest` (183 checks). | quick | none |
| 10 | **Narration lines vary up to 9.5 LU for the same beat across languages** | 440 clips, 22 beats x 20 languages, Inworld voice Eldrin, mono 22.05 kHz. Medians per language are close (-17.6 to -18.9 LUFS). Per beat across languages the spread is 3.5-9.5 LU (intro_03: en -17.0, ar -20.9, hi -26.5); within English -16.8 to -23.9. English is 128 kbps, the other 19 languages 48-52 kbps (fine for speech at 22 kHz). Narration plays at +2 dB over cutscene music ducked by 9 dB: about 13 LU above the music, which is good. | Some lines are much quieter than the one before; in some languages a line can be missed over the music. | Run each clip through `loudnorm=I=-16:TP=-1.5` in `narration_tts.mjs` (or as a batch pass now). | quick | none |
| 11 | **Possible B against B-flat rub with the music (cannot judge without ears)** | `basic-bg-music.mp3` is clearly G major (r 0.957, both halves G major, tuning -7 cents). But from 15 s on, B-flat is about as strong as B in every 5 s window (Bb 0.078-0.112, B 0.079-0.120 chroma share): the track borrows the minor third. The SFX use B a lot: coin steps 2 and 7 (B5, B6), combo G-B-D, health B4, extra life B4. | If it rubs, the most frequent sound (coins) sounds slightly sour in most of the track. | Listen first. If it rubs, take B out of the coin ladder (G A D E G A D E G) and the combo arpeggio (G D G). | quick | none |
| 12 | **Combo callouts leave the pentatonic; explosion pitch jitter is not in semitones** | `play_combo` raises `combo_up` by `COMBO_TIER_SEMITONES = [0, 5, 7]` (`AudioManager.gd:134, 304`) with exact `pow(2, n/12)` (`AudioManager.gd:253`): tier 1 is C-E-G, tier 2 D-F#-A. Both are in G major (I, IV, V), not in the pentatonic the CLAUDE.md rule asks for. Explosions get `randf_range(0.92, 1.08)` (`AudioManager.gd:345`), up to 1.4 semitones either way, and the medium/large ones carry quiet G-pentatonic bell glitter (gain 0.05-0.09), which this jitter detunes. | Minor. The I-IV-V is probably fine; glitter is very quiet. | Keep the combos (diatonic is fine) but write the exception into CLAUDE.md. For explosions, jitter only the noise, or narrow it to 0.97-1.03. | quick | none |
| 13 | Enemy beam has no wind-up sound and reuses the player's beam sound | `EnemyBeam.gd:67` plays `SFX_BEAM` (the player's `beamsound.mp3`) at -10 dB when it fires; the `charge_secs` warning line is silent. The player's beam start sound is not stopped on release (`Player.gd:1135`), so it rings its full 3 s. | The kid cannot hear "danger, beam coming" or tell it from their own weapon. | A rising charge sound during `charge_secs` (cancelled with the beam), a different fire sound; stop the player's beam sound on release. | quick | none |
| 14 | Unused files | `coinpickup.mp3` (still decoded at boot in `warm_assets`, `AudioManager.gd:216`) and `electric_powerup_zap.mp3` are never played. | none | Remove from `warm_assets` and from the export. | quick | none |

What is fine, measured: all 39 arcade WAVs peak at -0.9 dBFS with no clipping, no clicks at the ends (last sample 0) and no leading silence; the nine coin steps are exact (G5 A5 B5 D6 E6 G6 A6 B6 D7, every one within 2 cents) and get quieter by 0.25 dB per step; every pitched arcade sound is in G pentatonic; arcade explosions keep 2-22% of energy below 150 Hz (the rule is 25%); the cutscene music loops seamlessly (-0.3 dB level jump, 0.005 sample jump at the seam); explosion stacking is limited to 3 per 70 ms (`AudioManager.gd:137-138`); narration medians match across languages within 1.3 LU; music ducks 9 dB under narration.

## What could not be judged without ears

- Whether any sound is pleasant, "rich" or annoying after 20 minutes (the coin bell, the explosion layers, the phaser wash).
- Whether the B / B-flat rub in finding 11 is actually audible, and whether the I-IV-V combo tiers sound right over the track.
- The bar line for a clean `loop_offset` in finding 4 (needs a listen to place it on a downbeat).
- Narration quality: pronunciation, tone and natural pacing in 19 non-English languages; whether 48 kbps sounds fine on a phone (the numbers say it should).
- Real phone speaker response: the 300 Hz high-pass is only a stand-in. Also whether the iOS ringer switch mutes the game (Godot's iOS audio session default, not set in `project.godot`), and whether Godot's MP3 decoder adds the encoder delay that ffmpeg removes (would add about 25 ms to every MP3 shot).
- How the mix sounds once the pool steals voices (finding 2): the mix simulation ignores the pool, so real overlap is a bit lower than simulated, but cut-off tails are certain.

## Pitch ladders in code

| Where | What | Exact semitones? |
|---|---|---|
| `AudioManager.gd:252-253` | `semitone_ratio(n) = pow(2.0, n / 12.0)` | yes |
| `AudioManager.gd:134, 299-304` | combo tiers 0/1/2 = +0 / +5 / +7 semitones on `combo_up` (tier 3 = `combo_max` file) | yes |
| `AudioManager.gd:127-131, 256-262, 285-291` | coin streak: nine separate files `coin_step_0..8` (no `pitch_scale`), streak gap 650 ms, top three loop; volume -0.25 dB per step | yes (measured within 2 cents of G5 A5 B5 D6 E6 G6 A6 B6 D7) |
| `AudioManager.gd:345` | explosions `randf_range(0.92, 1.08)`, boss fixed 1.0 | no (continuous, up to +-1.44 semitones) |
| `Player.gd:991` | torpedo launch `1.0 - 0.06 * tier` = -1.07 / -2.21 / -3.44 semitones | no (sound is a glide/noise, so harmless) |
| `Torpedo.gd:175, 177` | torpedo blast `1.0 - 0.07 * tier` = -1.26 / -2.60 / -4.10 semitones; extra layer 0.72 = -5.69 | no (glide/noise, harmless) |

No other `pitch_scale` writes exist outside `AudioManager.play_sfx`. Countdowns have no sound, so no ladder there.

## Coverage of player-visible events

| Event | Sound today | Where |
|---|---|---|
| Menu buttons (all) | **missing** (vibration tick only) | `AudioManager.gd:547-549` |
| Menu / settings open-close | **missing** | `StartScreen.gd:500` |
| Settings toggles | **missing** (VIBRATION ON answers with a buzz) | `StartScreen.gd:620-625` |
| Language change | **missing** | |
| Purchase | yes `shop_buy` | `StarbaseShop.gd:783` |
| Cannot afford | **missing** (speech bubble "broke jab" only) | `StarbaseShop.gd:771` |
| Shop open / leave | **missing** | |
| Pause / resume | **missing** | `Main.gd` has no audio call at all |
| Resume countdown 3-2-1-GO | **missing** | `Main.gd:1285` |
| Weapon switch | yes `weapon_change`, -9 dB, skipped within 220 ms | `Player.gd:1310-1311` |
| Phaser / missile / beam fire | yes (legacy MP3s, see findings 1, 7, 8) | `Player.gd:1045-1048, 1135` |
| Torpedo launch / blast | yes | `Player.gd:991`, `Torpedo.gd:175-177` |
| Low health | **missing** | |
| Shield hit | weak (takingimpact at -8 dB) | `Player.gd:267-270` |
| Shield break | **missing** (flicker only) | `Player.gd:266` |
| Hull hit | weak | `Player.gd:280` |
| Pickups (coin, power, repair, ammo, sidekick) | yes | `Player.gd:354-426` |
| Extra life | yes | `Player.gd:411, 421` |
| Combo callouts | yes | `Juice.gd:126` |
| Enemy shots | yes (4 legacy MP3s) | `Enemy.gd:1090` |
| Enemy beam wind-up / fire | wind-up **missing**, fire reuses player beam | `EnemyBeam.gd:67` |
| Meteor field / mega asteroid warning | yes `red_alert` | `EnemySpawner.gd:504` |
| Boss arrival | **missing** | |
| Boss phase (ENRAGED / ESCORTS) | **missing** (shake + banner) | `Boss.gd:616-627` |
| Boss part break | yes `part_break` | `Boss.gd:432`, `BossPart.gd:128` |
| First-boss beam gift | yes `power_beam` | `Boss.gd:656` |
| Boss death | yes `explosion_boss` (gets cut, finding 2) | `Boss.gd:894, 925` |
| Mini-boss arrival | **missing** | |
| Sector complete / warp | **missing** | |
| Player death | yes `spaceship_exploding` | `Player.gd:299` |
| Sidekick death | yes `spaceship_exploding` -4 dB | `Sidekick.gd:326` |
| Game over | **missing** (music just continues) | `Main.gd:1616` |
| New high score | **missing** | |
| Victory | **missing** | `Main.gd:1562` |
| Leaderboard / rank | **missing** | `OnlineUI.gd` |
| Co-op join, partner down, revive, partner left | **missing** (one haptic in `CoopLobbyUI.gd:303`) | `scripts/net/*` |
| Cutscene | yes: own music + narration | `Cutscene.gd:89, 265-268, 413` |

## Mix and polyphony

- Voices: 16 pooled SFX players, round robin, no priority (finding 2); 2 music decks for crossfades; 1 narration player. Nothing limits a sound per type except explosions (3 per 70 ms, each later one 2 dB lower; boss and part always play) and the weapon-switch gap (220 ms).
- Buses: none defined. `Music` and `SFX` names fall back to Master. No limiter, compressor or ducking for SFX callouts; the only ducking is music -9 dB under narration (0.4 s tween), which drops back between lines.
- Music level: -8 dB on a -12.3 LUFS file, about -20 LUFS. Played levels of the effects, phone band: rewards -5.9 to -17.6 dB (median -10.5), explosions -5.0 to -14.2 (median -9.3), player weapons -5.6 to -20.4, enemy shots -11.2 to -20.7, hits -20.7 and -25.7.
- Mix simulation (4 s, real files, real volumes, no pool limit):

| Scenario | Peak dBFS | Samples over 0 dBFS | RMS dB | Phone-band RMS dB |
|---|---:|---:|---:|---:|
| Music alone (at -8 dB) | -6.2 | 0 | -18.9 | |
| Phaser L1, 6.9 shots/s | -1.8 | 0 | -14.2 | -16.8 |
| Phaser capped, 12 shots/s | -0.7 | 0 | -12.2 | -14.7 |
| Phaser 12/s + 4 small kills/s + enemy fire | +4.8 | 1,216 | -8.8 | -10.4 |
| Missiles 2.8/s (L1) | +8.8 | 39,998 | -1.7 | -4.0 |
| Missiles 3/s (about L10) | +9.1 | 42,448 | -1.6 | -3.9 |
| Missiles 4/s + 4 small kills/s + enemy fire | +11.5 | 58,191 | +0.2 | -2.1 |

| Signal against the wash (first 150-300 ms) | vs phaser wash | vs missile wash |
|---|---:|---:|
| Coin step 0, 600-4000 Hz band | -2.9 dB | -12.8 dB |
| Shield hit, phone band | -18.3 dB | -27.3 dB |
| Hull hit, phone band | -13.3 dB | -22.3 dB |

## Voices

Narration only: 22 cutscene lines x 20 languages = 440 MP3s (`assets/audio/narration/<code>/`, English at the root), one TTS voice (Inworld "Eldrin", `scripts/tools/narration_tts.mjs`). No voiced in-game callouts (combos, boss, game over are text + sound). All mono 22.05 kHz; English 127-128 kbps, others 48-52 kbps. Total spoken length per language 78 s (en) to 137 s (th).

| Language | Clips | kbps | Median LUFS | Quietest | Loudest | Max true peak dBTP | Total s | Median lead / tail silence ms |
|---|---:|---|---:|---:|---:|---:|---:|---|
| en | 22 | 127-128 | -18.8 | -23.9 | -16.8 | -0.4 | 78.2 | 136 / 178 |
| ar | 22 | 48-51 | -17.6 | -20.9 | -16.8 | -0.7 | 104.3 | 136 / 156 |
| de | 22 | 48-51 | -18.3 | -21.9 | -17.4 | -0.5 | 94.7 | 137 / 184 |
| es | 22 | 48-51 | -17.8 | -20.3 | -15.5 | -1.1 | 102.2 | 142 / 164 |
| fr | 22 | 48-50 | -18.2 | -21.7 | -16.2 | -0.8 | 97.2 | 168 / 153 |
| he | 22 | 48-51 | -18.4 | -22.6 | -15.8 | -0.3 | 102.5 | 135 / 141 |
| hi | 22 | 48-51 | -17.7 | -26.5 | -16.0 | -1.2 | 108.4 | 157 / 133 |
| id | 22 | 48-51 | -17.8 | -22.9 | -15.5 | -1.0 | 112.7 | 213 / 160 |
| it | 22 | 48-50 | -17.9 | -22.7 | -15.9 | -0.9 | 104.0 | 195 / 166 |
| ja | 22 | 48-52 | -18.2 | -21.0 | -16.1 | -1.3 | 113.1 | 141 / 140 |
| ko | 22 | 48-51 | -18.2 | -20.0 | -15.7 | -0.9 | 109.2 | 171 / 143 |
| nl | 22 | 48-50 | -18.9 | -24.3 | -16.6 | -0.8 | 98.1 | 193 / 164 |
| pl | 22 | 48-50 | -18.0 | -22.0 | -16.0 | -0.6 | 98.1 | 201 / 165 |
| pt_BR | 22 | 48-50 | -17.8 | -22.8 | -16.9 | -1.4 | 105.3 | 176 / 142 |
| ru | 22 | 48-50 | -18.4 | -21.7 | -16.1 | -1.1 | 94.5 | 201 / 139 |
| th | 22 | 48-50 | -18.0 | -20.4 | -16.2 | -0.6 | 137.1 | 251 / 130 |
| tr | 22 | 48-51 | -18.4 | -23.0 | -14.9 | -0.5 | 95.0 | 156 / 122 |
| vi | 22 | 48-50 | -17.8 | -20.8 | -15.7 | -0.7 | 108.8 | 159 / 132 |
| zh_CN | 22 | 48-51 | -18.0 | -25.2 | -15.8 | -0.9 | 99.5 | 164 / 161 |
| zh_TW | 22 | 48-51 | -18.6 | -22.0 | -16.2 | -0.6 | 107.9 | 260 / 172 |

Three-language sample per beat (LUFS; spread = all 20 languages):

| Beat | en | he | ar | ja | Spread LU |
|---|---:|---:|---:|---:|---:|
| intro_01_relay_station | -18.8 | -16.7 | -17.0 | -18.8 | 3.7 |
| intro_03_decoded_sigil | -17.0 | -17.3 | -20.9 | -21.0 | 9.5 |
| act1_03_drifting_wreckage | -20.2 | -21.3 | -19.8 | -16.1 | 8.2 |
| act2_01_dead_colony | -17.2 | -22.6 | -18.8 | -17.9 | 7.2 |
| act3_03_skybreaker_awake | -21.7 | -17.9 | -17.2 | -18.9 | 6.4 |
| ending_01_skybreaker_falling | -23.9 | -19.3 | -18.3 | -19.0 | 7.7 |

Narration against music: voice at +2 dB on a -18.2 LUFS median = about -16 LUFS; cutscene music -11.9 LUFS at -8 dB ducked -9 dB = about -29 LUFS, so speech sits about 13 LU above the music in every language.

## Music

| Track | Plays | Length | Format | Key (r) | Next keys | Halves | Tuning | Tempo (strength) | Integrated LUFS | LRA | True peak | Loop seam |
|---|---|---:|---|---|---|---|---:|---|---:|---:|---:|---|
| `music/basic-bg-music.mp3` | everywhere: boot, menu, all sectors, bosses, shop, game over, victory (`AudioManager.gd:189-199`) | 90.0 s | MP3 193 kbps stereo | **G major (0.957)** | G minor 0.613, C major 0.584 | G major / G major | -7 cents | 129 bpm (0.85) | -12.3 | 5.6 | +0.5 dBTP | **3 s fade to -92 dB, then 15 s intro 6-8 dB quieter** (last vs first 200 ms: -2.3 dB, 5.7 dB spectral distance, but both near silence) |
| `music/cutscene_mystery.mp3` | story cutscenes only, tree paused, no gameplay SFX over it (`AudioManager.gd:412-434`) | 68.0 s | MP3 128 kbps stereo | A major / D major (0.717 / 0.715), low confidence | D minor 0.649 | D major / A major | +1 cent | ambient; 129 bpm figure not meaningful | -11.9 | 2.5 | -1.4 dBTP | seamless: -0.3 dB, sample jump 0.005 (spectral distance 10.4 dB is the bell notes) |

Cutscene track: the generator says D minor (D drone, Dm, Bb, Gm6, Dm/A pads, `make_cutscene_music.py`), but the measured chroma is D 0.34, A 0.38, C# 0.19 with almost no F (0.02) or Bb (0.02): the pads barely register and the inharmonic bells add C#. It never plays under gameplay effects, so no clash with the G tuning of the SFX. There are no menu, boss, shop or victory tracks: nothing else to be in another key.

bg music chroma (whole track): G 0.187, D 0.142, B 0.110, C 0.108, A 0.087, E 0.079, Bb 0.077, F# 0.058, C# 0.048, F 0.045, G# 0.040, Eb 0.018. Per 5 s window it is G major everywhere (r 0.70-0.96), with Bb close to B from 15 s on (finding 11).

## Raw measurement tables

### Played level (file loudest 100 ms above 300 Hz + code volume)

| Event | File | Code dB | Played dB (phone band) | Class median | Off median |
|---|---|---:|---:|---:|---:|
| coin, first of streak (AudioManager.gd:291) | arcade/coin_step_0.wav | -6 | -14.4 | pickup -10.5 | -3.9 |
| coin, 9th+ of streak | arcade/coin_step_8.wav | -8 | -17.6 | pickup -10.5 | -7.1 **>6** |
| coin worth 30+ | arcade/coin_big.wav | -4 | -11.4 | pickup -10.5 | -0.9 |
| phaser power-up | arcade/power_phaser.wav | -4 | -10.5 | pickup -10.5 | +0.0 |
| beam power-up, first-boss beam gift | arcade/power_beam.wav | -4 | -12.3 | pickup -10.5 | -1.8 |
| missile power-up | arcade/power_missile.wav | -4 | -9.5 | pickup -10.5 | +1.0 |
| generic power-up | arcade/power_generic.wav | -4 | -7.9 | pickup -10.5 | +2.6 |
| weapon switch (Player.gd:1311) | arcade/weapon_change.wav | -9 | -15.9 | pickup -10.5 | -5.4 |
| repair small | arcade/health_small.wav | -5 | -9.8 | pickup -10.5 | +0.7 |
| repair medium | arcade/health_medium.wav | -5 | -9.7 | pickup -10.5 | +0.8 |
| repair full | arcade/health_full.wav | -3 | -7.1 | pickup -10.5 | +3.4 |
| torpedo ammo | arcade/torpedo_ammo.wav | -4 | -14.2 | pickup -10.5 | -3.7 |
| extra life | arcade/extra_life.wav | -2 | -5.9 | pickup -10.5 | +4.6 |
| sidekick joins | arcade/sidekick_join.wav | -2 | -8.5 | pickup -10.5 | +2.0 |
| shop purchase (StarbaseShop.gd:783) | arcade/shop_buy.wav | -4 | -12.5 | pickup -10.5 | -2.0 |
| combo callout tiers 0-2 (Juice.gd:126) | arcade/combo_up.wav | -5 | -10.5 | pickup -10.5 | +0.0 |
| combo callout tier 3 | arcade/combo_max.wav | -3 | -7.3 | pickup -10.5 | +3.2 |
| small enemy death (first in 70 ms window) | arcade/explosion_small_1.wav | -8 | -13.1 | explosion -9.3 | -3.8 |
| medium enemy death | arcade/explosion_medium_1.wav | -6 | -10.2 | explosion -9.3 | -0.8 |
| large enemy death | arcade/explosion_large_1.wav | -4 | -7.9 | explosion -9.3 | +1.4 |
| asteroid break | arcade/rock_break_1.wav | -8 | -14.2 | explosion -9.3 | -4.8 |
| boss part breaks | arcade/part_break.wav | -4 | -8.5 | explosion -9.3 | +0.8 |
| boss death (Boss.gd:894/925) | arcade/explosion_boss.wav | +0 | -5.0 | explosion -9.3 | +4.3 |
| torpedo blast tier 0 (Torpedo.gd:175) | torpedoexplosion.mp3 | -2 | -14.2 | explosion -9.3 | -4.8 |
| player death (Player.gd:299) | spaceship_exploding.mp3 | +0 | -5.6 | explosion -9.3 | +3.8 |
| phaser shot, 6.9-12 per s (Player.gd:1048) | playershot1.mp3 | -6 | -20.4 | player weapon -7.4 | -13.0 **>6** |
| missile salvo, 2.8-5.2 per s (Player.gd:1045) | missilelaunch.mp3 | -4 | -5.6 | player weapon -7.4 | +1.8 |
| beam start (Player.gd:1135) | beamsound.mp3 | -4 | -7.5 | player weapon -7.4 | -0.1 |
| torpedo launch tier 0 (Player.gd:991) | torpedofire.mp3 | -4 | -7.3 | player weapon -7.4 | +0.1 |
| enemy shot (strafer types) (Enemy.gd:1090) | fire1.mp3 | -8 | -20.7 | enemy -13.5 | -7.2 **>6** |
| enemy shot (dodger types) | fire2.mp3 | -8 | -11.3 | enemy -13.5 | +2.2 |
| enemy shot (bomber types) | fire3.mp3 | -8 | -14.4 | enemy -13.5 | -0.9 |
| enemy shot (tank types) | fire4.mp3 | -8 | -11.2 | enemy -13.5 | +2.3 |
| enemy beam fires (EnemyBeam.gd:67) | beamsound.mp3 | -10 | -13.5 | enemy -13.5 | +0.0 |
| shield absorbs a hit (Player.gd:270) | takingimpact.mp3 | -8 | -25.7 | danger -20.7 | -5.0 |
| hull hit (Player.gd:280) | takingimpact.mp3 | -3 | -20.7 | danger -20.7 | +0.0 |
| meteor / mega asteroid warning (EnemySpawner.gd:504) | red_alert.mp3 | -3 | -10.8 | danger -20.7 | +9.9 **>6** |

### Every sound effect file

| File | Codec, kbps, ch | Dur s | Peak dBFS | Overs | DC (share of power) | RMS dB | Lead / tail silence ms | Audible ms (to -40 dB) | <150 Hz | 2-5 kHz | >6 kHz | Phone loss dB | Flatness | Strongest notes (cents, share) | Key fit |
|---|---|---:|---:|---:|---|---:|---|---:|---:|---:|---:|---:|---:|---|---|
| arcade/coin_big.wav | pcm_s16le 706 1 | 0.86 | -0.9 | 0 | +0.001 (0%) | -12.7 | 0 / 70 | 680.0 | 0% | 16% | 1% | -0.0 | 0.02 | G6 +0c (0.27), B5 -1c (0.21), D6 +1c (0.20) | in G pentatonic |
| arcade/coin_step_0.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.001 (0%) | -15.4 | 0 / 10 | 480.0 | 0% | 5% | 0% | -0.0 | 0.00 | G5 -1c (0.89), G6 +1c (0.11), D7 +9c (0.00) | in G pentatonic |
| arcade/coin_step_1.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -15.7 | 0 / 11 | 440.0 | 0% | 5% | 0% | -0.0 | 0.00 | A5 -2c (0.89), A6 +1c (0.10), E7 +8c (0.01) | in G pentatonic |
| arcade/coin_step_2.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -15.2 | 0 / 5 | 420.0 | 0% | 4% | 0% | -0.0 | 0.00 | B5 -1c (0.93), B6 -1c (0.07) | in G pentatonic |
| arcade/coin_step_3.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -15.7 | 0 / 4 | 460.0 | 0% | 13% | 1% | -0.0 | 0.00 | D6 +1c (0.92), D7 +0c (0.07), A7 +6c (0.01) | in G pentatonic |
| arcade/coin_step_4.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -15.6 | 0 / 9 | 480.0 | 0% | 11% | 1% | -0.0 | 0.00 | E6 +1c (0.94), E7 +0c (0.05), B7 +5c (0.01) | in G pentatonic |
| arcade/coin_step_5.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -16.0 | 0 / 4 | 480.0 | 0% | 12% | 2% | -0.0 | 0.00 | G6 +1c (0.94), G7 +0c (0.06), D8 +4c (0.00) | in G pentatonic |
| arcade/coin_step_6.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -15.5 | 0 / 5 | 480.0 | 0% | 10% | 1% | -0.0 | 0.00 | A6 +1c (0.92), A7 +1c (0.08) | in G pentatonic |
| arcade/coin_step_7.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -15.8 | 0 / 25 | 460.0 | 0% | 11% | 1% | -0.0 | 0.00 | B6 -1c (0.95), B7 +1c (0.05) | in G pentatonic |
| arcade/coin_step_8.wav | pcm_s16le 706 1 | 0.57 | -0.9 | 0 | +0.000 (0%) | -16.1 | 0 / 6 | 480.0 | 0% | 96% | 4% | -0.0 | 0.00 | D7 +0c (0.97), D8 +2c (0.03) | in G pentatonic |
| arcade/combo_max.wav | pcm_s16le 705 1 | 0.98 | -0.9 | 0 | -0.121 (10%) | -8.2 | 0 / 78 | 800.0 | 0% | 27% | 3% | -0.5 | 0.07 | G5 -2c (0.23), D7 -3c (0.19), B5 -2c (0.14) | in G pentatonic |
| arcade/combo_up.wav | pcm_s16le 706 1 | 0.65 | -0.9 | 0 | -0.056 (4%) | -10.8 | 0 / 30 | 520.0 | 0% | 9% | 0% | -0.3 | 0.02 | B5 -3c (0.33), G5 -3c (0.31), D6 -4c (0.28) | in G pentatonic |
| arcade/explosion_boss.wav | pcm_s16le 705 1 | 2.90 | -0.9 | 0 | -0.000 (0%) | -8.3 | 0 / 361 | 2500.0 | 22% | 16% | 11% | -1.0 | 0.40 | A#3 +36c (0.06), F3 -2c (0.06), F#3 +2c (0.05) | glide / noise: no fixed pitch |
| arcade/explosion_large_1.wav | pcm_s16le 705 1 | 1.25 | -0.9 | 0 | -0.001 (0%) | -10.2 | 0 / 359 | 840.0 | 21% | 22% | 16% | -0.8 | 0.54 | D3 +19c (0.07), B3 -27c (0.04), C6 +3c (0.04) | glide / noise: no fixed pitch |
| arcade/explosion_large_2.wav | pcm_s16le 705 1 | 1.35 | -0.9 | 0 | +0.004 (0%) | -10.2 | 0 / 364 | 960.0 | 20% | 20% | 12% | -1.1 | 0.48 | D#3 -43c (0.06), A6 +0c (0.04), F#5 +6c (0.04) | glide / noise: no fixed pitch |
| arcade/explosion_large_3.wav | pcm_s16le 705 1 | 1.31 | -0.9 | 0 | -0.001 (0%) | -10.6 | 0 / 426 | 800.0 | 14% | 21% | 20% | -0.6 | 0.58 | E3 +15c (0.05), C#4 +9c (0.03), G3 -2c (0.03) | glide / noise: no fixed pitch |
| arcade/explosion_medium_1.wav | pcm_s16le 705 1 | 0.94 | -0.9 | 0 | -0.003 (0%) | -11.4 | 0 / 300 | 500.0 | 11% | 24% | 19% | -0.7 | 0.52 | B6 +6c (0.05), G3 -28c (0.05), C#7 +0c (0.05) | glide / noise: no fixed pitch |
| arcade/explosion_medium_2.wav | pcm_s16le 705 1 | 1.00 | -0.9 | 0 | +0.004 (0%) | -10.7 | 0 / 299 | 680.0 | 21% | 20% | 14% | -0.7 | 0.44 | G#3 +12c (0.05), A6 -8c (0.04), D7 +9c (0.04) | glide / noise: no fixed pitch |
| arcade/explosion_medium_3.wav | pcm_s16le 706 1 | 0.80 | -0.9 | 0 | +0.002 (0%) | -10.8 | 0 / 277 | 460.0 | 8% | 23% | 22% | -0.7 | 0.56 | G6 +3c (0.05), B3 +32c (0.04), D#7 +2c (0.04) | glide / noise: no fixed pitch |
| arcade/explosion_small_1.wav | pcm_s16le 706 1 | 0.42 | -0.9 | 0 | +0.005 (0%) | -9.9 | 0 / 31 | 260.0 | 4% | 18% | 17% | -0.6 | 0.42 | B3 +27c (0.05), A#3 -33c (0.05), G3 +33c (0.05) | glide / noise: no fixed pitch |
| arcade/explosion_small_2.wav | pcm_s16le 706 1 | 0.48 | -0.9 | 0 | +0.003 (0%) | -10.3 | 0 / 74 | 300.0 | 9% | 18% | 14% | -0.8 | 0.39 | G3 -14c (0.06), E3 +32c (0.05), B3 +11c (0.05) | glide / noise: no fixed pitch |
| arcade/explosion_small_3.wav | pcm_s16le 706 1 | 0.38 | -0.9 | 0 | +0.005 (0%) | -9.8 | 0 / 23 | 240.0 | 2% | 21% | 20% | -0.4 | 0.45 | F4 -23c (0.06), E4 +24c (0.04), A#3 -19c (0.04) | glide / noise: no fixed pitch |
| arcade/explosion_small_4.wav | pcm_s16le 706 1 | 0.51 | -0.9 | 0 | -0.004 (0%) | -10.1 | 0 / 106 | 320.0 | 10% | 19% | 18% | -1.0 | 0.43 | D4 +13c (0.13), F4 -6c (0.08), A#3 +36c (0.07) | glide / noise: no fixed pitch |
| arcade/extra_life.wav | pcm_s16le 705 1 | 1.03 | -0.9 | 0 | +0.001 (0%) | -8.1 | 0 / 78 | 860.0 | 0% | 6% | 0% | -0.1 | 0.03 | B4 +1c (0.21), D5 -3c (0.19), D6 -2c (0.15) | in G pentatonic |
| arcade/health_full.wav | pcm_s16le 705 1 | 1.08 | -0.9 | 0 | -0.002 (0%) | -9.1 | 0 / 150 | 920.0 | 0% | 1% | 0% | -0.1 | 0.00 | G4 +0c (0.32), G5 -1c (0.30), B4 +0c (0.21) | in G pentatonic |
| arcade/health_medium.wav | pcm_s16le 706 1 | 0.87 | -0.9 | 0 | -0.001 (0%) | -10.1 | 0 / 80 | 720.0 | 0% | 0% | 0% | -0.0 | 0.00 | G5 -1c (0.39), B4 -1c (0.35), D5 +0c (0.26) | in G pentatonic |
| arcade/health_small.wav | pcm_s16le 706 1 | 0.79 | -0.9 | 0 | -0.001 (0%) | -10.9 | 0 / 78 | 640.0 | 0% | 1% | 0% | -0.0 | 0.00 | G5 -1c (0.58), D5 +0c (0.42) | in G pentatonic |
| arcade/part_break.wav | pcm_s16le 705 1 | 0.91 | -0.9 | 0 | +0.005 (0%) | -10.7 | 0 / 258 | 620.0 | 17% | 19% | 18% | -0.5 | 0.48 | G#4 +19c (0.15), B5 -3c (0.05), G3 -29c (0.03) | glide / noise: no fixed pitch |
| arcade/power_beam.wav | pcm_s16le 705 1 | 1.13 | -0.9 | 0 | +0.001 (0%) | -14.6 | 0 / 78 | 920.0 | 0% | 13% | 1% | -0.2 | 0.03 | G6 +0c (0.29), G#4 +4c (0.23), D7 +0c (0.12) | G4-G6 slide + G6/D7 bells: in key (G#/A# are the slide passing) |
| arcade/power_generic.wav | pcm_s16le 705 1 | 0.99 | -0.9 | 0 | -0.000 (0%) | -7.7 | 0 / 80 | 760.0 | 0% | 6% | 2% | -0.3 | 0.06 | G6 -4c (0.21), A4 -1c (0.12), D6 +1c (0.11) | in G pentatonic |
| arcade/power_missile.wav | pcm_s16le 705 1 | 0.91 | -0.9 | 0 | -0.059 (3%) | -9.5 | 0 / 78 | 700.0 | 5% | 6% | 1% | -0.7 | 0.03 | G5 -5c (0.41), G4 -1c (0.26), D5 -1c (0.15) | in G pentatonic |
| arcade/power_phaser.wav | pcm_s16le 706 1 | 0.86 | -0.9 | 0 | -0.206 (27%) | -8.0 | 0 / 78 | 660.0 | 1% | 18% | 2% | -2.4 | 0.07 | B6 -1c (0.30), D5 +0c (0.20), G5 +1c (0.14) | in G pentatonic |
| arcade/rock_break_1.wav | pcm_s16le 706 1 | 0.32 | -0.9 | 0 | +0.004 (0%) | -10.6 | 0 / 16 | 200.0 | 3% | 25% | 20% | -0.4 | 0.51 | A#6 -14c (0.05), A5 -14c (0.04), B4 -25c (0.04) | glide / noise: no fixed pitch |
| arcade/rock_break_2.wav | pcm_s16le 706 1 | 0.38 | -0.9 | 0 | -0.003 (0%) | -10.7 | 0 / 51 | 240.0 | 3% | 26% | 17% | -0.4 | 0.48 | E6 +6c (0.04), A#6 -14c (0.04), D7 -4c (0.04) | glide / noise: no fixed pitch |
| arcade/rock_break_3.wav | pcm_s16le 706 1 | 0.29 | -0.9 | 0 | -0.005 (0%) | -10.7 | 0 / 22 | 180.0 | 3% | 26% | 23% | -0.4 | 0.53 | C6 -5c (0.04), F#6 -11c (0.04), G#4 +19c (0.04) | glide / noise: no fixed pitch |
| arcade/shop_buy.wav | pcm_s16le 706 1 | 0.86 | -0.9 | 0 | +0.000 (0%) | -14.8 | 0 / 79 | 640.0 | 0% | 48% | 5% | -0.0 | 0.03 | G6 +1c (0.38), D7 +0c (0.32), B6 -2c (0.10) | in G pentatonic |
| arcade/sidekick_join.wav | pcm_s16le 705 1 | 1.03 | -0.9 | 0 | -0.195 (20%) | -7.2 | 0 / 118 | 800.0 | 0% | 7% | 1% | -2.7 | 0.04 | G3 -1c (0.40), G5 -2c (0.22), G4 -3c (0.09) | in G pentatonic |
| arcade/torpedo_ammo.wav | pcm_s16le 706 1 | 0.74 | -0.9 | 0 | -0.001 (0%) | -13.8 | 0 / 78 | 540.0 | 4% | 6% | 0% | -1.8 | 0.01 | D6 +2c (0.54), C4 -14c (0.11), G3 +7c (0.10) | noise riser (passes C/G#) then D6: in key |
| arcade/weapon_change.wav | pcm_s16le 706 1 | 0.48 | -0.9 | 0 | +0.001 (0%) | -12.9 | 0 / 7 | 420.0 | 0% | 3% | 0% | -0.0 | 0.01 | A5 +0c (0.52), E5 +0c (0.40), A6 +2c (0.04) | in G pentatonic |
| beamsound.mp3 | mp3 195 2 | 3.00 | +1.5 | 927 | +0.001 (0%) | -10.6 | 0 / 0 | 1840.0 | 38% | 8% | 2% | -1.6 | 0.21 | B3 -19c (0.06), A3 -6c (0.06), D#4 -28c (0.06) | glide / noise: no fixed pitch |
| coinpickup.mp3 | mp3 203 2 | 1.00 | -8.2 | 0 | -0.000 (0%) | -36.2 | 0 / 0 | 500.0 | 0% | 47% | 35% | -0.0 | 0.08 | E7 -22c (0.58), F#8 -42c (0.11), C#7 +19c (0.10) | glide / noise: no fixed pitch |
| electric_powerup_zap.mp3 | mp3 203 2 | 1.00 | +1.5 | 30 | +0.000 (0%) | -16.2 | 0 / 0 | 760.0 | 17% | 28% | 28% | -0.9 | 0.73 | G7 +11c (0.07), G#7 -34c (0.06), E8 -4c (0.05) | glide / noise: no fixed pitch |
| fire1.mp3 | mp3 198 2 | 2.00 | -3.6 | 0 | +0.000 (0%) | -22.2 | 154 / 0 | 2060.0 | 0% | 42% | 27% | -0.1 | 0.74 | B7 -2c (0.06), F#7 -18c (0.05), E8 -5c (0.05) | glide / noise: no fixed pitch |
| fire2.mp3 | mp3 198 2 | 2.00 | +2.0 | 647 | -0.000 (0%) | -13.2 | 0 / 0 | 940.0 | 7% | 17% | 5% | -1.1 | 0.25 | B5 +20c (0.07), F6 +3c (0.06), C6 +27c (0.06) | glide / noise: no fixed pitch |
| fire3.mp3 | mp3 198 2 | 2.00 | +0.5 | 4 | +0.000 (0%) | -18.2 | 0 / 0 | 860.0 | 0% | 43% | 5% | -0.0 | 0.36 | A#7 -12c (0.05), G7 -6c (0.05), F#7 +14c (0.04) | glide / noise: no fixed pitch |
| fire4.mp3 | mp3 198 2 | 2.00 | +1.2 | 168 | -0.000 (0%) | -16.9 | 0 / 701 | 1000.0 | 2% | 12% | 0% | -0.0 | 0.08 | D6 +12c (0.08), C#6 -7c (0.08), F6 +4c (0.07) | glide / noise: no fixed pitch |
| missilelaunch.mp3 | mp3 195 2 | 3.00 | +2.3 | 4720 | -0.001 (0%) | -9.6 | 0 / 0 | 2700.0 | 29% | 8% | 2% | -1.3 | 0.15 | G#3 +7c (0.07), A3 -27c (0.04), B3 -35c (0.04) | glide / noise: no fixed pitch |
| playershot1.mp3 | mp3 198 2 | 2.00 | -7.5 | 0 | -0.000 (0%) | -22.2 | 0 / 96 | 1900.0 | 44% | 9% | 3% | -0.9 | 0.17 | E6 +4c (0.07), B4 +0c (0.07), G5 +2c (0.06) | glide / noise: no fixed pitch |
| red_alert.mp3 | mp3 131 1 | 2.03 | -1.9 | 0 | -0.000 (0%) | -9.1 | 0 / 1 | 2020.0 | 0% | 2% | 0% | -0.0 | 0.00 | F#5 -5c (0.15), F5 -2c (0.15), E5 -6c (0.14) | glide / noise: no fixed pitch |
| spaceship_exploding.mp3 | mp3 203 2 | 1.00 | +0.8 | 52 | -0.000 (0%) | -12.9 | 0 / 0 | 960.0 | 2% | 42% | 0% | -0.3 | 0.09 | A#6 +4c (0.09), C7 +4c (0.06), A6 -20c (0.05) | glide / noise: no fixed pitch |
| takingimpact.mp3 | mp3 198 2 | 2.00 | -3.1 | 0 | -0.000 (0%) | -27.4 | 0 / 362 | 1560.0 | 61% | 3% | 0% | -3.0 | 0.06 | A5 +10c (0.21), F4 -26c (0.09), G3 -23c (0.06) | glide / noise: no fixed pitch |
| torpedoexplosion.mp3 | mp3 203 2 | 1.00 | +0.3 | 39 | -0.000 (0%) | -12.8 | 0 / 0 | 860.0 | 79% | 1% | 0% | -8.7 | 0.01 | F3 -17c (0.30), A3 +18c (0.14), F#3 -5c (0.11) | glide / noise: no fixed pitch |
| torpedofire.mp3 | mp3 198 2 | 2.00 | +0.8 | 97 | +0.000 (0%) | -11.2 | 0 / 0 | 1740.0 | 6% | 3% | 0% | -0.6 | 0.02 | A#4 -6c (0.07), F#4 +4c (0.07), B3 +4c (0.06) | glide / noise: no fixed pitch |

Columns: Overs = decoded samples at or above full scale. DC share = share of the file's power that is DC. Audible ms = until the 20 ms level stays 40 dB under its loudest. Band shares exclude DC and anything under 20 Hz. Phone loss = loudest 100 ms after a 300 Hz high-pass minus before. Flatness: 0 = pure tone, 1 = white noise. Notes = energy-weighted spectral peaks, nearest equal-tempered note (A440) and cents off. LUFS was not computed for files under 0.4 s.
