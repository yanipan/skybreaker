# Boss entrances, music and effects: notes from a reel (27/11/2026)

Standalone brief. Source: Instagram reel by motionbykrit (Krit Gupta), "Game dev secrets part 1: why boss fights feel epic", 76 s, posted 18/10/2026, https://www.instagram.com/reel/DeozoT-xXrP/. Caption: "Your boss fight starts... but the entrance feels BORING. 5 ways to make your boss entry feel EPIC." (the video itself shows 8 steps). Same author as the asteroid reel in `~/FleetDuel/docs/REEL_ASTEROIDS_FOR_SKYBREAKER.md`.

How it was watched: downloaded with yt-dlp (no login), frames every 0.5 s with ffmpeg, read as contact sheets. The words come from the burned-in karaoke captions, which follow the voiceover. No speech-to-text tool was on the Mac, so the voice and music were not heard. Skybreaker code was read only, branch `quality-pass` at `ce7aecb`. No code was changed. Line numbers may move.

The example is a 3D lava golem on a floating island, fought by a yellow cube with a sword. Skybreaker is a top-down portrait shooter, so "camera" steps are translated below.

## 1. What the reel shows and says

| Time (s) | Step | Caption (voiceover) | What you see |
|---|---|---|---|
| 0-3 | Hook | "GAME DEV SECRETS: PART 1. WHY BOSS FIGHTS FEEL EPIC!" | Split screen BEFORE / AFTER. Before: the golem pops up with a thin red bar. After: dust, the golem stands up, a "BOSS LAVA CORE GOLEM" tag. |
| 4-9 | Question | "Game dev secret: why does a boss feel epic... before it even attacks?" | The golem lies as a pile of black rock. |
| 10-13 | The plain version | "Here's a plain one. It just pops in... A bar shows up... and that's it." | Golem appears at once, a small red bar above it. |
| 14-21 | 1 NO WAY BACK | "First, lock the door. The path behind you crumbles... No way out." | Stepping stones behind the cube fall away. The fight cannot be left. |
| 22-27 | 2 THE BUILD-UP | "Then make them wait. An empty arena... A low rumble... dust shaking loose." | Still arena, rock pile twitches, dust puffs. Nothing attacks yet. |
| 28-32 | 3 THE REVEAL | "Reveal it slowly. Start at the feet... and climb up to the face." | Close shots move up the body; lava cracks light up; the eyes and the head flame come on last. |
| 33-36 | 4 THE NAME CARD | "Give it a name. And slam it on. BIG." | "BOSS LAVA CORE GOLEM" lands huge across the screen, then shrinks into the top HUD. |
| 37-42 | 5 THE BOSS BAR | "Then a huge health bar... filling up from empty. So you feel how much it has." | A wide bar under the name counts up 0/400, 248/400, 400/400, with a heart icon. |
| 43-47 | 6 THE MUSIC | "And the music kicks in. Low, heavy and slow." | Golem idles, glow pulsing. Measured, not heard: the low end of the audio rises about 5 to 6 dB from about 43 s. |
| 48-54 | 7 SCALE | "Now sell the size. Keep the camera low... And make every step shake the ground." | Low camera, golem walks toward the cube, a dust burst at every footfall. |
| 55-62 | 8 THE ROAR | "And the roar! Shake the screen. Blast the dust out... and let the whole arena react." | Golem rears up, screen shakes, a dust ring blows across the arena. |
| 63-65 | Recap | "Same boss... totally different entrance." | Before/after split again. |
| 66-71 | Outro | "Save this for your next game! Like the video. And comment what I should break down next!" | |
| 72-75 | Teaser | "Part two... the fight." Card: "PART 2 THE FIGHT. TO BE CONTINUED" | |

The main idea: all eight steps happen before the first attack. The entrance is a 30 to 40 second show in the reel. A shooter cannot spend that long, but it can keep the order: warn, wait, reveal, name, bar, music, weight, roar.

Comments worth keeping (35 total, most say "SFX", probably a keyword for an automatic DM):
- "The tighter, lower framing makes the entrance feel more threatening... Keeping the player position anchored could make the reveal feel big without being disorienting."
- "Not much replay value. Multiple approaches make it more interesting... Starts with rage. Etc." (vary the entrance per boss).
- "As a game designer I say, this is AI generated tips, not actual how to make good boss." (the reel covers only the entrance, nothing about attacks, phases or death).

Could not see or hear: the voice, the music and any sound effects (no transcription tool; the captions were complete, so the words are known). Part 2 ("the fight") was announced but I did not check whether it exists. The reel says nothing about attack telegraphs, phase changes, hit feedback, death or reward; those rows below come from general shmup practice and Skybreaker's own `docs/BOSS_DESIGNS.md`, not from the reel.

## 2. What Skybreaker's bosses do today

8 boss types (`Boss.gd:11`): HORNET QUEEN, IRON TORTOISE, HIVE MOTHER, CRYSTAL PRISM, VOID REAPER, THE SKYBREAKER, NULL ARCHON, THE HERALD. Sprites from `assets/sprites/boss*.png`. Mini-bosses and escort bosses reuse the same script.

| Moment | Today | Where |
|---|---|---|
| Warning before it comes | Only the sector title card says "BOSS AHEAD!" for 3 s at the start of the stage. The boss then arrives at 35% of the stage with no warning of its own. The red WARNING band and `red_alert` siren exist but are used only for the mega asteroid. | `Main.gd:1232`, `EnemySpawner.gd:137`, `EnemySpawner.gd:458`, `EnemySpawner.gd:504` |
| Entrance | Spawns at y -120 above the screen, slides down at 130 px/s to y 200 (about 2.5 s), then drifts side to side with a slow bob. Waves are pushed back so fodder does not land on the entrance. It can be shot while it slides in. It does not fire until the slide ends. | `EnemySpawner.gd:295-309`, `Boss.gd:571-581`, `Boss.gd:676-678` |
| Arrival sting | `event(&"boss_arrive")` (2.7 s: D4 held, slides to G4, power chord G3 D4 G4, bells G5 D6, music ducks -5 dB) and a red edge flash, fired at spawn, not at arrival. | `Main.gd:989-992`, `Main.gd:1025`, `AudioManager.gd:753`, `make_ui_sfx.py:173-181` |
| Name and health bar | A plain red ColorRect bar under the boss, full at once, name in an 18 px label under it. Colour steps red, orange, yellow at 66% and 33%. Iron Tortoise shows the shell in steel blue with "SHELL n". No fill-up, no name card. | `Boss.gd:518-544`, `Boss.gd:1012-1048` |
| First attack | `_fire_timer` starts at 1.5 s and only counts after the slide ends, so the first volley comes 1.5 s after arrival. | `Boss.gd:79`, `Boss.gd:676-690` |
| Attack telegraphs | Bullet patterns (aimed burst, spread, fan, radial ring, spiral, shell volley, homing) fire with no wind-up. Only NULL ARCHON's beam has a 1.1 s charge. Escorts get a 1 s warning ring. `BOSS_DESIGNS.md` asks for at least 0.8 s on every big attack. | `Boss.gd:700-746`, `Boss.gd:752-765`, `EnemyBeam.gd:16`, `EscortMarker.gd:3-7` |
| Phase changes | At 66% and 33% HP: fire speeds up (0.85, 0.55, 0.35 s base), an instant volley, a shake (10 px), a floating banner ("ESCORTS INCOMING!", "KAMIKAZES INCOMING!", "ENRAGED!"), escorts after a 1 s ring. Main polls `_phase` and plays `event(&"boss_phase")` (D4 A4 D5 then E4 B4 E5, E6 bell) with an amber edge flash. Iron Tortoise also has "SHELL CRACKED!". | `Boss.gd:595-646`, `Boss.gd:423-438`, `Main.gd:914-932`, `Main.gd:995-998`, `AudioManager.gd:754` |
| Hit feedback | Core: the sprite flashes white (modulate up to 2.5x), fades at 6 per second. Shielded core: a shimmer ping. Parts flash too. No hit sound on the boss or its parts. More smoke as HP drops. | `Boss.gd:845-882`, `Boss.gd:1080-1084`, `Boss.gd:1051-1077`, `BossPart.gd:87-111` |
| Death | Strong already: white flash, shake 16, hit-stop 0.12 s (solo only), 5 bursts at once plus 7 delayed blasts, "DESTROYED!" callout, `explosion_boss` (chain of blasts, falling rumble, glitter bells G6 A6 B6 D7 E7), shake 18. | `Boss.gd:918-976`, `Juice.gd:233-261`, `make_arcade_sfx.py:396-403` |
| Reward | Score popup, full health, one power-up for the weakest weapon, a torpedo, 3 x 200 money (mini: health, torpedo, 150). Drops must be flown over. No "boss defeated" card or jingle. | `Boss.gd:936-976` |
| Music | One game track, `basic-bg-music.mp3` (G major, 130 BPM, body bars 8-46 Am7 G G G looped, alternating with section B). It does not change for bosses. Only a duck under the arrival and phase stings. No boss theme exists. | `AudioManager.gd:33`, `AudioManager.gd:52`, `make_music_b.py:5-18` |
| Co-op | Phones draw puppet bosses spawned by `NetClient.gd:343-352`, which does not emit `EventBus.boss_spawned`, so a co-op phone gets no arrival sting or red flash (read from code, not tested). Puppets also skip `_update_phase` (`Boss.gd:550-554`), so `_phase` stays 0 and a co-op phone gets no phase sound or flash either. Hit-stop is off in co-op by design. | `NetClient.gd:343`, `Boss.gd:547-561`, `Juice.gd:148-150` |

## 3. Ranked proposals

Rules for every DISPLAY/FEEL ONLY item: it reads game state but never writes HP, timers, positions, hitboxes, spawns or drops, and it never calls `GameRng` (cosmetic randomness uses plain `randf`, as `Boss._die` and `Juice` already do). That keeps seeded runs and co-op identical. Respect `Juice.effects_scale` and reduce-motion (`SbKit.animating()`), and the shake caps in `Main.gd:575-582`.

| # | Change | Mark | Where in code | Size |
|---|---|---|---|---|
| 1 | **Arrival beat ("the roar").** When the slide ends (`_entry_done` turns true), in the 1.5 s before the first volley: a roar sound, a shockwave ring from the boss, shake 12, a dust/spark burst at the screen sides ("the arena reacts"). All of it must finish inside 1.5 s so the first volley time does not move. | DISPLAY/FEEL ONLY | `Boss.gd:576-581` (call a new `_arrival_fx()`), `Juice.gd` (ring helper), `AudioManager` new event `boss_roar` | Medium |
| 2 | **Name card slam + bar fills from empty.** On arrival, the boss name lands big in the centre of the HUD layer (scale 1.6 to 1.0 with a thud), holds 0.8 s, then shrinks into the bar label. The bar draws from 0 up to the real HP over 1.0 s with rising ticks. The fill is a drawn value only: `hp` is untouched, and if the boss is hit during the fill the bar shows the smaller of the two. Make the bar thicker (14 to 18 px) with a frame. | DISPLAY/FEEL ONLY | `Boss.gd:518-544` (`_build_hp_bar`), `Boss.gd:1012-1048` (`_update_hp_bar`, add `_bar_shown`), HUD banner helper `Main.gd:1240` (`_make_banner`) | Medium |
| 3 | **Boss music.** Crossfade to a boss track at the arrival bar line and back to the main track after the death jingle. Plan in section 4. | DISPLAY/FEEL ONLY (audio) | `AudioManager.gd:1146` (`crossfade_music`), music loop hand-over code, `Main._feel_boss_arrive`, `Boss._die` / `net_kill` | Large (making the track); code Medium |
| 4 | **Warning before it comes.** About 3 s before `_boss_spawn_time`, show the existing red WARNING band with "WARNING: BOSS APPROACHING" and the siren, plus 3 to 4 light shakes on the beat (0.46 s) as "footsteps", and a dark shadow sliding over the top of the screen. It reads `_mission_time` only; the spawn time does not change. Co-op: the server runs the spawner, so phones need either a server message or a local timer from the same level data (check before building). | DISPLAY/FEEL ONLY | `EnemySpawner.gd:202` (one check), `EnemySpawner.gd:458` (`_show_warning`), `AudioManager` new event `boss_warning` | Quick to Medium |
| 5 | **Co-op parity.** Emit `EventBus.boss_spawned` for puppet bosses, and give puppets a display-only phase (from `hp / max_hp`, without touching `_fire_timer`) so Main's phase poll fires. Today co-op players miss the arrival and phase stings. | DISPLAY/FEEL ONLY | `NetClient.gd:352`, `Boss.gd:550-554` | Quick |
| 6 | **Boss hit sound + damage trail on the bar.** A quiet metallic tick on core hits, at most one per 70 ms (same limits as the rock tick), a dull "tunk" on blocked shell hits, a brighter ping on part hits. On the bar, a white "recent damage" strip that catches up after 0.4 s, so big hits (torpedo, beam) read as big. | DISPLAY/FEEL ONLY | `Boss.gd:845-882`, `BossPart.gd:87-111`, `Boss._update_hp_bar`, `AudioManager` impact pool | Quick |
| 7 | **Wind-up glow before volleys.** When `_fire_timer` falls under 0.5 s, the boss core or muzzle glows and a short rising wind-up plays, then the volley. Driven by the existing timer, so the volley time is unchanged. For puppets there is no timer on the phone; skip or send it later. | DISPLAY/FEEL ONLY | `Boss.gd:676-690` (read only), `Boss._draw` `Boss.gd:1080` | Medium |
| 8 | **Reveal during the slide.** The boss enters as a dark silhouette (modulate near black) and lights up from the bottom of the sprite to the top as it slides in; the core/eyes glow last. Optionally the sprite starts 1.15x bigger and settles to 1.0 at arrival (sprite only, hitbox unchanged; the boss does not fire during the slide). This is the top-down version of "start at the feet, climb to the face" and "keep the camera low". | DISPLAY/FEEL ONLY | `Boss._build_sprite` `Boss.gd:146`, `Boss._draw` `Boss.gd:1080-1084` | Quick to Medium |
| 9 | **Phase feel.** Phase 2 ("ENRAGED!"): a slow red pulse on the sprite, a short roar, and the music moves to its enraged section. Phase 1: one beat of the boss track's drums drops out, then comes back. | DISPLAY/FEEL ONLY | `Boss._on_phase_up` `Boss.gd:616`, `Boss._draw`, `Main._feel_boss_phase` | Quick |
| 10 | **Death and reward finish.** Cut the boss music at the kill, let `explosion_boss` ring alone, then a "BOSS DEFEATED" jingle and card with the reward amount, then the main track returns at a bar line. The bar shatters into pieces instead of vanishing. | DISPLAY/FEEL ONLY | `Boss._die` `Boss.gd:918`, `Boss.net_kill` `Boss.gd:886`, `Juice.boss_death` `Juice.gd:233` | Quick to Medium |
| 11 | **Empty arena beat.** Stop new waves about 4 s before the boss so the screen is calm ("make them wait"). | CHANGES GAMEPLAY/BALANCE/RANDOM ORDER | `EnemySpawner.gd:183`, `EnemySpawner.gd:202` (wave timer). Changes when `GameRng` is called, so seeded waves differ; needs BalanceTest and co-op server check | Medium |
| 12 | **Lock the door / safe entrance.** Make the boss untouchable during the slide (now it can be shot), or make the slide longer for a slower reveal. | CHANGES GAMEPLAY/BALANCE/RANDOM ORDER | `Boss.gd:571-581`, `Boss.take_damage` `Boss.gd:845`, server side in `ServerWorld.gd` | Quick |
| 13 | **Real telegraphs on every big volley.** Add a 0.6 to 0.8 s pause with a warning before radial, spiral and fan volleys, as `BOSS_DESIGNS.md` asks. Changes fight timing and difficulty. | CHANGES GAMEPLAY/BALANCE/RANDOM ORDER | `Boss._update_firing` `Boss.gd:676-746` | Medium |
| 14 | **Per-boss entrances** (the commenter's point): e.g. HIVE MOTHER rises from the bottom, NULL ARCHON teleports in, THE HERALD sends its escorts first. | CHANGES GAMEPLAY/BALANCE/RANDOM ORDER (movement and timing) | `Boss._update_movement`, `BOSS_DESIGNS.md` movement modes | Large |
| Skip | Loot that flies to the ship by itself. Flying over drops is part of play. | CHANGES GAMEPLAY | `Pickup.gd` | n/a |

Suggested order: 5 (cheap bug-level fix), then 1 + 2 + 8 as one "arrival" job, then 4, 6, 10, 9, 7. Item 3 (music) can run in parallel since it is mostly asset work.

## 4. Boss music and effects plan

### Music today

- One game track: `assets/audio/music/basic-bg-music.mp3`, G major, 129.995 BPM, one bar = 1.846 s, body bars 8-46 on a 4-bar cycle Am7 | G | G | G, alternating with section B (`bg_music_b.mp3`, 16 bars). The track borrows B-flat from 15 s on (`make_music_b.py:12`, sound_review finding 11).
- `cutscene_mystery.mp3` for slides, `splash_sting.wav` for the splash.
- No boss theme. Bosses only get a duck under the arrival (-5 dB) and phase (-3 dB) stings.
- AudioManager already has two music decks, bar-line hand-overs and equal-power crossfades (`AudioManager.gd:1146-1215`), so a boss track can use the same machinery.

### Proposal: boss track in the same key and tempo

The reel's brief is "low, heavy and slow". Same tempo (130 BPM) keeps hand-overs on bar lines; the heavy, slow feel comes from half-time drums (snare on beat 3, so it feels like 65 BPM).

- **Key:** stay in G major pentatonic (G A B D E), centred on E (the relative minor) for a darker sound. Use power chords (root + fifth, no third), which all stay inside the scale: E5 (E B), G5 (G D), A5 (A E), D5 (D A). Avoid B-flat and F-sharp.
- **Files:** `boss_a.mp3` (16 bars, phases 0 and 1) and `boss_b.mp3` (16 bars, enraged, phase 2), same length so they can swap at any bar line; `boss_intro.wav` (2 bars: drum fill and riser that lands on the roar); `boss_defeated.wav` (jingle, see below).
- **boss_a, 16 bars:** bars 1-8 riff E5 | E5 | G5 | A5, twice as 4+4, bass on E with an octave jump on beat 4; bars 9-16 D5 | E5 | G5 | E5 with a slow lead on E5 G5 A5 B5 (half notes). Toms on beats 1 and 3 as "footsteps".
- **boss_b (enraged):** same chords, eighth-note hi-hats, bass in straight eighths, lead an octave up (E6 G6 A6), a short coin-bell motif G5 D6 E6 once every 4 bars so it is the same band as the main track.
- **Flow:** warning (item 4) ducks the main track; at the boss's arrival bar line crossfade to `boss_intro` then `boss_a`; at phase 2 swap to `boss_b` at the next bar line; at the kill fade the boss track out in 0.3 s, play `explosion_boss`, then `boss_defeated`, then return to the main body at bar 8 on the next bar line. Mini-bosses: keep the main track, play only the stings (a full theme every mini-boss would wear out).
- **Phone rule:** under 25% energy below 150 Hz. E2 (82 Hz) bass will vanish on a phone speaker, so give the bass strong upper harmonics (drive) or write it at E3. Level the track to the main track's loudness (about -13.6 dB RMS body, per AUDIO_PASS) and measure with `scripts/tools/sfx_measure.py`.
- **How to make it:** same numpy toolchain as `make_music_b.py` and the arcade kit, or a composer / AI tool with the notes above. Only ears can judge whether it fits.

### Boss sound effects needed

All pitched sounds in G major pentatonic (G A B D E). Levels per the AUDIO_PASS classes (stings about -10 dB played, hits about -8 dB, ticks far lower).

| Sound | Status | Notes and pitches | When |
|---|---|---|---|
| Warning siren (`boss_warning`) | New (or reuse `red_alert.mp3` after measuring its pitch; not measured here) | Two-tone siren A4 (440 Hz) and D5 (587 Hz), 0.35 s each, 3 cycles, about 2.1 s, over a band-passed rumble (150-400 Hz, unpitched). Start on a beat. | 3 s before spawn (item 4) |
| Approach steps (`boss_step`) | New | Short thump, body G2 with audible harmonics G3 and D4, 0.25 s, plus dust grit. One per beat (0.46 s), 3 to 4 times. | Warning and slide |
| Arrival sting | Exists (`boss_arrive`) | D4 held, slides to G4, power chord G3 D4 G4, bells G5 D6. Move the call from spawn to about 1 s before arrival, or keep it at spawn and let the roar mark the arrival. | Spawn / slide |
| Roar (`boss_roar`) | New | 1.2 s growl: detuned driven saws on E3 + B3, sliding down a whole step to D3 + A3, with a noise formant; ends with a crash on the downbeat. A shorter 0.6 s cut for phase 2. | Arrival (item 1), phase 2 |
| Name slam (`boss_name`) | New | 0.6 s stab: power chord G3 D4 G4 with a thump, bell G5 on top. | Name card lands (item 2) |
| Bar fill (`boss_bar_fill`) | New (or call `ui(&"count_tick")` per step) | Rising ticks G4 A4 B4 D5 E5 G5 A5 B5 D6 over 1.0 s, then a G6 ding when full. | Bar fill (item 2) |
| Attack wind-up (`boss_windup`) | New | 0.5 s rising glide ending on D5 (rings, fans) or G5 (spirals); soft, so ten of them a minute do not tire the ear. | Wind-up glow (item 7) |
| Phase change | Exists (`boss_phase`) | D4 A4 D5 then E4 B4 E5, bell E6. Add an enraged version for phase 2: E4 B4 E5 then G4 D5 G5, bell G6, with the short roar. | 66% and 33% |
| Core hit tick (`boss_hit`) | New | 45 ms metallic tick rotating B5, D6, E6, at most one per 70 ms, low priority (dropped, never steals). | Every core hit |
| Shield blocked (`boss_block`) | New | 80 ms dull "tunk" on A4, low-passed, at most one per 90 ms. | Hits on the shell / shielded core |
| Weak point / part hit (`boss_part_hit`) | New | Brighter ping rotating D6, E6, G6, at most one per 70 ms. | Part hits |
| Part break | Exists (`part_break`) | Its metal clang partials are 420 Hz (between G#4 and A4), 987 Hz (B5), 1543 Hz and 2310 Hz (both about 28 cents flat of G6 and D7) (`make_arcade_sfx.py:391`). Retune to 440, 988, 1568, 2349 Hz, then check by ear. | Part destroyed |
| Big death | Exists (`explosion_boss`) | Chain of blasts, falling rumble, glitter G6 A6 B6 D7 E7. Keep it. Play it alone (music cut first). | Kill |
| Boss defeated jingle (`boss_defeated`) | New | About 2.8 s, starts 1.6 s after the kill: G4 B4 D5 G5 (quarter notes at 130 BPM), then E5 G5 A5 B5 D6, resolving on a G6 bell. | After the death blasts |
| Reward burst (`boss_loot`) | New | Short sparkle D6 E6 G6 as the drops pop out; coin pickups then use the existing coin ladder. | Drops appear |

Testing for every new sound, as the sound pass did: add the names to `SfxTest.gd` (file loads, note measured by the Goertzel scan within 12 cents, level class, cooldowns), check none of them calls `GameRng`, run SfxTest, JuiceTest, BossPhaseTest, BossNetTest and FinaleTest headless, and listen on a real phone.
