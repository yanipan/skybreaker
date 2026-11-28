# Opening title splash (27/11/2026)

**28/11/2026: the animated title splash below is OFF** (owner after TestFlight: "we only need a second with both Skybreaker and Shimonster"). Launch is now ONE card in `scripts/Boot.gd`: the Skybreaker emblem where the engine's boot image is, the Shimonster mascot + SHIMONSTER wordmark under it, from the first frame; 1.0 s or the load, a tap ends the hold once loaded, 0.25 s fade into the start screen, menu music starts at the hand-over. Turn the title splash back on with `Boot.TITLE_SPLASH_ON = true`. Test `QSplashTest` (63), strips `docs/quality/after/splash/one_card_*.jpg`. On a 750 px wide phone the engine's 1024 px boot image (stretch_mode 0) is wider than the screen; the card fits the emblem inside the margins there (same centre), so that one phone has a small size step at launch.

Method from `~/FleetDuel/docs/SPLASH_GUIDE_FOR_SKYBREAKER.md` (the Space Bananas splash the owner liked): the sting is composed first, the picture is locked to it, one clock, everything drawn in code from the game's own art, no seam at launch, tap to skip, tests. The scene, tune and joke are Skybreaker's own.

## Files
| File | What |
|---|---|
| `scripts/SplashTitle.gd` | the splash (CanvasLayer 90 on the root, all drawing in one `_draw`) |
| `scripts/Boot.gd` | hands over: loads SplashTitle on a worker thread from the first frame, puts it on the root when the publisher beat starts to fade, opens the start screen when the splash's end frame is up. Dedicated-server and smoke branches untouched |
| `scripts/tools/make_splash_sting.py` | composes, renders, masters and measures the sting (`~/.venvs/qshot/bin/python -I scripts/tools/make_splash_sting.py --preview-dir docs/quality/after/splash`) |
| `assets/audio/music/splash_sting.wav` | the sting, 6.0 s, 44.1 kHz 16 bit stereo (imported as QOA) |
| `scenes/tools/QSplashTest.tscn` + `scripts/tools/quality/q_splash_test.gd` | test (50 checks windowed, 49 headless: the audio-position check needs a real audio driver) |
| `scenes/tools/quality/QSplashView.tscn` + `q_splash_view.gd`, `q_splash_sheet.py` | beat frames, movie, launch timer, contact sheets |
| `docs/quality/after/splash/` | sheets, sting m4a/mp3, mp4 for the owner |

## The sting (G major, 120 BPM, one beat = 0.5 s)
| Time | Music | Picture |
|---|---|---|
| 0.00-1.50 | saw riser G3 to G4, noise whoosh, harp run up G major, timpani roll | dusk under the clouds; the ship climbs, dives into the cloud deck (hidden 0.95-1.2 s) and bursts out of its top into night |
| 1.50 | HIT 1: Bm, top D5, low tom | a red raider slides in from the left to its key-art spot |
| 2.00 | HIT 2: C, top E5, mid tom | a raider from the right |
| 2.50 | HIT 3: D, top F#5, high tom (cut short: a breath before the chord) | the scout drops in from the top |
| 3.00 | CHORD: G major, glockenspiel run, choir, crash, electric crackle | the SKYBREAKER logo drops in BIG (80% width) and bounces, a white burst from it, the sky cracks open across from the impact (heals in 0.9 s) and around the ship (the key art's cracks, they stay), ring, sparks, shake |
| 3.80-4.50 | chord rings | the logo flies up to the menu's logo place (worked out from the menu's own layout rules, exact at all three sizes) |
| 4.00 | radio squelch + "bip-bip" D6 G6 (the wink) | Kai slides into her key-art pose and lands with a squash, two radio rings from her headset, the ship waggles its wings back |
| 4.45-5.30 | chord rings | the key art fades in over the scene (every actor is already where the art has it) |
| 5.50 | (fading, silent by 6.0) | end frame = the start screen's key art + logo; the start screen opens under it, the layer glides to the real logo rect and fades in 0.4 s; menu music starts |

The top line climbs by step D, E, F# to the home note G. Beat times live in `SplashTitle.gd` (`HIT_SEC`, `CHORD_SEC`, `KAI_SEC`) and in the generator; change both together.

## Measurements (27/11)
Sting (`make_splash_sting.py` prints and asserts these): 6.000 s, 1033 KB wav (QOA in the build); key G major (score r 0.87, audio chroma from the first hit r 0.90); integrated -14.2 LUFS, true peak -1.6 dBTP, no clipping; played at the menu music level (`MUSIC_TARGET_DB` -8 dB x the saved music volume). Hits: Bm (heard B4) onset 1.508 s, C (heard C6) 2.008 s, D (heard D5) 2.506 s, chord G major (heard G5) 3.008 s, chirp G6 at 4.0 s. Energy below 150 Hz (lost on phone speakers) 12%, 300 Hz and up 83%. Last 200 ms at -64 dB: the menu music starts on silence.

Launch to an interactive menu, Mac editor binary, median of 3 fresh installs (process start to the frame where the menu takes taps; the editor binary itself takes about 2.9 s to draw Boot's first frame):
| Case | Median | Runs |
|---|---|---|
| before this change | 4.75 s | 4.69, 4.75, 4.78 |
| full splash (first launch of the day) | 10.02 s | 10.01, 10.02, 10.46 |
| short splash (later launches that day) | 5.90 s | 6.00, 5.80, 5.90 |
| full splash, tapped 0.4 s in | 5.24 s | 5.24, 5.29, 5.24 |

Sound vs picture: CoreAudio, playback position minus picture clock at most 8 ms (QSplashTest windowed, with a real 300 ms stall; 10 ms on the last run). In the recorded movie the chord's flash frame is 21 ms before the measured audio onset (13 ms before the written beat).

## Versions and length policy
- FULL, 5.5 s: the first cold launch of a local day. `SbPrefs` key `splash_full_day` = `YYYY-MM-DD` written when it starts.
- SHORT, 1.5 s: every other launch that day. The key art fades in, the logo drops in on the one chord (the sting played from 2.45 s: hit 3 then the chord at 0.55 s), settle.
- CALM, 1.0 s: reduce motion (`SbKit.motion_scale() == 0`). The key art cross-fades in, the logo fades in on the chord (0.25 s), nothing moves, no flash.
- A tap or key after 0.25 s: the end frame cross-fades in over 0.3 s, the sting fades out in 0.25 s, then the hand-over. A tap on the publisher beat skips it as before (Boot's own code). A double tap counts once; the touch's emulated click is ignored.
- The app going to the background mid-splash ends it (no drift on return).
- Sound off (music volume 0): nothing is started, the clock still runs.

## One clock
`_t` = wall-clock time since the first frame the layer processes, minus `AudioServer.get_output_latency()` (0 on the Mac). The sting is started on that same frame. Every position, alpha and scale is a function of `_t` (and the screen size). A slow frame or a 300 ms stall just shows the right moment on the next frame (tested). Sound volume (`MUSIC_TARGET_DB + volume_to_db(get_music_volume())`, read from AudioManager, on the Music bus) is also a function of `_t`. Measured on CoreAudio: playback position minus picture clock at most 8 ms, also right after a real 300 ms stall.

## Music
Boot stops the menu music two frames after launch (it is still at -60 dB in its fade-in) so it never plays under the publisher beat and the sting. `SplashTitle` starts it again (`AudioManager.play_music(BG_MUSIC, 1.5)`, from the top of the track) at the hand-over. If the splash script cannot load, Boot falls back to its loader and restarts the music when it opens the menu. No AudioManager code was changed.

## Review (27/11)
One fresh reviewer (given only the guide and the tall frame strip): "almost". Acted on: payoff too small and grey (now big logo, white burst, sky-wide crack), hits not building (each raider bigger and brighter than the last, held clear of the hero ship), joke not reading (landing squash, head tilt, wing waggle reply), flat lilac band inside the cloud (soft cloud volumes, the ship's shadow pushing through), ship nose clipped in the first frame. Not acted on: "fade the key art in under the chord" (Kai's beat would then show her twice); the swap stays a 0.85 s dissolve after Kai lands.

## Load
Boot asks for `SplashTitle.gd` with `load_threaded_request` on its first frame; its `preload`s (sting, key art, logo, 3 ship sprites, 2 enemy sprites, Kai) load on the worker pool while the publisher beat plays. The key art is the same resource the start screen uses (cache hit there). If it is not loaded when the publisher fades, the loader shows until it is.

## Launch seam: values to set (owner of `project.godot` / export presets)
The splash starts on top of Boot's background, `SbTheme.BG` = `#0b1433` = `Color(0.0431, 0.0784, 0.2, 1)`. Today the OS launch screen and the engine boot colour are `#050a1a` = `Color(0.02, 0.04, 0.1, 1)`, a visible step darker. Set:
- `project.godot`: `application/boot_splash/bg_color=Color(0.0431, 0.0784, 0.2, 1)`. Recommended also `application/boot_splash/show_image=false`: the emblem shown by the engine is replaced at once by the publisher mascot, which reads as a jump; the emblem now arrives properly as the splash title.
- iOS preset (`export_presets.cfg`, "iOS Release"): `storyboard/custom_bg_color=Color(0.0431, 0.0784, 0.2, 1)` (keep `use_custom_bg_color=true`). With the image off, set `storyboard/custom_image@2x` and `@3x` to a 1x1 PNG of `#0b1433` and `storyboard/image_scale_mode=1`, or keep the empty values if the engine image stays.
- Android: there is no preset key for the launch colour; Godot's Android splash theme takes `application/boot_splash/bg_color` (set above). Android 12+ still draws the app icon in the middle of it (an OS rule).

## Start screen (not edited)
No edit is needed: the splash reads `StartScreen.art_rect` and the `Logo` node's rect (read only) and glides to them. Optional one-line polish for the owner of `StartScreen.gd`: in `_build_ui`, leave `_logo` out of the `arrive` list when `get_tree().root.has_node("SplashTitle")` (the splash already shows the logo in place, so its pop-in under the fading splash is redundant).

## Tests
`HOME=<private> godot --headless --path . res://scenes/tools/QSplashTest.tscn` (about 2 min). Windowed (`--resolution 408x726`) it also checks sound against picture on the real audio driver.
Mutation proofs (each run on a copy, restored after): skip turned off, the daily rule turned off, reduce motion ignored, the title landing 40 ms late: each one fails the test.

## Not verified
Nothing here has been heard by a person or seen on a phone: phone speaker balance, the felt timing of the hits, the iOS/Android launch screens with the values above, a real cold start on a slow phone (load of the splash art in time for the publisher fade), and the app-to-background path.
