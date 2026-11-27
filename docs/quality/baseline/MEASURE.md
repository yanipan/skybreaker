# Baseline measurements (27/11/2026)

**These are Mac numbers, not phone numbers.** Mac with Apple M5 Max, macOS 26 (Darwin 25.5), 3024x1964 Retina screen, Godot 4.6.3 (gl_compatibility on OpenGL 4.1 over Metal). Working tree of branch quality-pass as it stood on 27/11. Every launch used a private, freshly deleted user data dir (HOME under the session scratchpad); the real save was not touched.

Noise during all runs: other Godot processes from another project (FleetDuel headless tests) and another agent's Godot window were running on the same Mac at times. The game window lost focus several times (the game pauses itself on focus loss; the driver tapped RESUME). No measurement window overlapped a focus pause that I saw in the logs, but background CPU load was not controlled.

Tools (all new, dev only): `scenes/tools/quality/QWalk.tscn` + `scripts/tools/quality/qwalk_entry.gd` / `qwalk_driver.gd` (modes `--qwalk=launch|menus|shop|walk`), `scripts/tools/quality/qmeasure_launch.py`, `qmeasure_launch.gd` / `qmeasure_launch_watch.gd` + `scenes/tools/quality/QMeasureLaunch.tscn` (release probe), `qmeasure_size.py`.

## 1. Launch time

### Editor binary, debug, real Boot flow (5 cold runs)

`python3 scripts/tools/quality/qmeasure_launch.py editor 5`. Process start = Python timestamp just before spawning Godot. "Interactive" = the first drawn frame (after `frame_post_draw`) of StartScreen with the NEW GAME button in the tree and visible. Nobody tapped the splash. Default window (816x1452), real audio driver. The entry scene QWalk.tscn adds one scene hop before Boot.tscn.

| Run | Process start to Boot's first frame (s) | Process start to start screen interactive (s) |
|---|---|---|
| 1 | 1.637 | 5.546 |
| 2 | 1.506 | 5.419 |
| 3 | 1.554 | 5.458 |
| 4 | 1.499 | 5.386 |
| 5 | 1.515 | 5.423 |
| **median** | **1.515** | **5.423** |

About 3.9 s of the 5.4 s is Boot's fixed timing: the publisher splash (`SPLASH_SECONDS` 2.4) then the SKYBREAKER title card (`TITLE_HOLD_SECONDS` 1.5). StartScreen's threaded load finishes inside that time. A tap on the splash skips it (not measured). Run 1 printed one engine error line (not captured; runs 2 to 5 were clean, and a repeat run was clean).

### Release export template (local, preset "macOS Smoke (local)", not edited)

A fresh pck was exported to the scratchpad (`--export-pack "macOS Smoke (local)" <scratch>/q.pck`, nothing written under builds/) and run on a scratch copy of `builds/smoke/tpl/macos_template.app` (release template 4.6.3). Release templates only open a test scene through Boot's `--smoke=` hook, which skips the splash, so this probe measures the parts separately: engine start to first drawn frame, then StartScreen.tscn loaded on a worker thread (as Boot does) and its first drawn frame.

| Run | Process start to first frame (s) | Process start to StartScreen drawn (s) | StartScreen threaded load (ms) |
|---|---|---|---|
| 1 | 4.338 | 5.354 | 900.8 |
| 2 | 0.864 | 1.808 | 884.4 |
| 3 | 0.854 | 1.799 | 884.5 |
| 4 | 0.841 | 1.803 | 901.2 |
| 5 | 0.854 | 1.817 | 902.1 |
| **median** | **0.854** | **1.808** | **900.8** |

Run 1 is the first launch of a newly copied, unsigned binary (macOS checks it once); runs 2 to 5 are the steady state. Estimate for a real release launch on this Mac with the splash: about 0.85 s + 3.9 s of Boot timers = **about 4.8 s**, since the 0.9 s load fits inside the splash. This total is derived, not measured end to end. Each release probe exit printed `ERROR: 1 resources still in use at exit`, caused by the probe quitting right after the load (not seen in the game's own flow).

Not measured: phone launch (cold start of a 140 MB pck from flash storage, iOS/Android process start), and launch with a skipped splash.

## 2. Menu frame times (1178x2556 window, editor binary, debug)

`scripts/tools/quality/qwalk_run.sh menus <log> 900`. Borderless window asked for 1179x2556; macOS gave 1178x2556 (2x scale cannot make an odd pixel width). Each screen settled 1 s, then 10 s of frame intervals were recorded in `_process` (usec clock). `run/max_fps=60` with vsync, so intervals cluster around 16.7 ms; "> 16.7 ms" mostly counts timer jitter of one or two ms around the vsync interval (no frame reached 33 ms). CPU = `Performance.TIME_PROCESS` (script + process time per frame, not GPU).

| Screen | Frames | Avg (ms) | p95 (ms) | p99 (ms) | Max (ms) | > 16.7 ms | > 33 ms | CPU process avg (ms) |
|---|---|---|---|---|---|---|---|---|
| Start screen | 601 | 16.67 | 18.40 | 18.63 | 18.85 | 223 | 0 | 5.89 |
| Settings | 601 | 16.67 | 18.00 | 18.60 | 18.68 | 172 | 0 | 4.24 |
| Leaderboard (offline in debug) | 600 | 16.67 | 18.42 | 18.65 | 18.68 | 231 | 0 | 5.13 |
| Co-op lobby (no local lobby server running) | 601 | 16.67 | 18.40 | 18.64 | 21.80 | 226 | 0 | 4.64 |
| Pause (sector 1, after 4 s of play) | 600 | 16.67 | 18.64 | 18.66 | 18.68 | 174 | 0 | 3.33 |
| Starbase shop | not measured | | | | | | | |

Shop: not measured. The probe has to play to a shop first (sector 2 offers one 45% of the time, sector 3 always). Across 12 attempts the competent autopilot reached sector 2 but never met a starbase there and lost all lives in sector 2 each time. The walkthrough reached three shops but was saving frames at the time, so its frame times would not be clean.

## 3. App size (newest builds, ls only, nothing rebuilt)

| File | Bytes | MB |
|---|---|---|
| `builds/skybreaker-1.0.2-vc35.aab` (21/11 11:53; `builds/skybreaker.aab` is the same size) | 174,661,858 | 174.7 |
| `builds/ios-release/export/skybreaker.ipa` (22/11 15:08) | 167,423,204 | 167.4 |

### .ipa contents (uncompressed / compressed in the zip)

| Entry | Uncompressed MB | Compressed MB |
|---|---|---|
| `Payload/skybreaker.app/skybreaker.pck` | 141.9 | 138.4 |
| `Payload/skybreaker.app/skybreaker` (engine binary) | 62.4 | 21.1 |
| `Symbols/...symbols` | 26.6 | 4.2 |
| `Payload/skybreaker.app/Assets.car` | 3.7 | 3.6 |

### .aab by folder (`python3 scripts/tools/quality/qmeasure_size.py builds/skybreaker-1.0.2-vc35.aab`)

Imported files (`.godot/imported/*.ctex`, `*.mp3str`) are mapped back to their source path through the `.import` files.

| Folder | Uncompressed MB | Compressed MB | Files |
|---|---|---|---|
| native lib armeabi-v7a (`libgodot_android.so`) | 75.24 | 25.57 | 2 |
| native lib arm64-v8a | 71.70 | 23.87 | 2 |
| assets/cutscenes | 54.36 | 54.22 | 51 |
| assets/sprites (top level: ships, enemies, bosses, starbase) | 24.83 | 24.76 | 64 |
| assets/sprites/shop | 24.76 | 24.75 | 30 |
| assets/sprites/ui | 7.40 | 7.38 | 16 |
| base dex | 5.21 | 1.82 | 1 |
| assets/sprites/bg | 4.69 | 4.67 | 24 |
| assets/audio/music | 3.27 | 3.24 | 4 |
| assets/audio/narration | 1.26 | 1.22 | 44 |
| assets/audio/sfx | 1.22 | 1.13 | 106 |
| scripts | 0.54 | 0.54 | 132 |
| assets/fonts | 0.34 | 0.34 | 6 |
| everything else | about 1.3 | about 1.0 | |

### .aab by source type

| Type | Uncompressed MB | Compressed MB | Files |
|---|---|---|---|
| .so (engine, two ABIs) | 146.93 | 49.45 | 4 |
| .png (stored as lossless .ctex) | 100.13 | 99.95 | 106 |
| .ogv (story clips) | 16.05 | 15.98 | 7 |
| .dex | 5.21 | 1.82 | 1 |
| .mp3 | 5.16 | 5.08 | 38 |
| .webp | 0.71 | 0.69 | 24 |
| .wav | 0.58 | 0.51 | 39 |
| .gdc (compiled scripts) | 0.54 | 0.53 | 67 |
| .ttf | 0.34 | 0.34 | 3 |

Cutscenes split: 22 still images = 38.3 MB, 7 .ogv clips = 16.0 MB, 2.4 MB other. Both the still and the clip ship for the beats that have a clip.

### 20 largest files in the .aab

| Uncompressed MB | Compressed MB | Source |
|---|---|---|
| 74.27 | 25.17 | base/lib/armeabi-v7a/libgodot_android.so |
| 70.32 | 23.42 | base/lib/arm64-v8a/libgodot_android.so |
| 5.21 | 1.82 | base/dex/classes.dex |
| 3.88 | 3.87 | assets/cutscenes/cutscene_05_ending_01_skybreaker_falling.ogv |
| 2.31 | 2.31 | assets/cutscenes/cutscene_04_act4_03_chamber_waking.png |
| 2.28 | 2.27 | assets/cutscenes/cutscene_05_act5_02_skybreaker_rising.ogv |
| 2.20 | 2.19 | assets/cutscenes/cutscene_04_act4_03_chamber_waking.ogv |
| 2.19 | 2.18 | assets/cutscenes/cutscene_02_act2_01_dead_colony.ogv |
| 2.18 | 2.16 | assets/audio/music/basic-bg-music.mp3 |
| 2.17 | 2.17 | assets/cutscenes/cutscene_05_ending_01_skybreaker_falling.png |
| 2.16 | 2.16 | assets/sprites/ui/menubgtablet.png |
| 2.13 | 2.12 | assets/cutscenes/cutscene_00_intro_04_launch.ogv |
| 2.08 | 2.08 | assets/cutscenes/cutscene_03_act3_02_bugs_falling.png |
| 2.07 | 2.07 | assets/cutscenes/cutscene_00_intro_01_relay_station.png |
| 2.02 | 2.03 | assets/cutscenes/cutscene_04_act4_02_grandmother_hologram.png |
| 2.01 | 2.01 | assets/cutscenes/cutscene_03_act3_03_skybreaker_awake.png |
| 1.94 | 1.94 | assets/cutscenes/cutscene_05_ending_02_homeward.png |
| 1.86 | 1.86 | assets/sprites/shop/buytorpedo.png |
| 1.85 | 1.85 | assets/cutscenes/cutscene_05_ending_03_new_signal.png |
| 1.84 | 1.84 | assets/cutscenes/cutscene_04_act4_01_heart_chamber.png |

### Texture pixel size versus drawn size (where obvious)

| Texture | Pixels | Drawn at (canvas px, 816 wide) | Note |
|---|---|---|---|
| playership.png (+ 2 banking variants) | 1024x1024 | about 102 (ship_size 64 x 1.6, `Player._build_ship_sprite`) | about 10x linear |
| enemy_*.png (e.g. enemy_grunt) | 1024x1024 | enemy_size 51 to 154 (`Enemy.gd`) | about 7x to 20x linear |
| boss1.png etc. | 1024x1024 | not checked | |
| shop icons (buy*.png, 12 files) | 1024x1024 | inside a 210 px tall slot (`StarbaseShop._add_item`) | about 5x linear |
| shop alien1-4.png | 1024x1024 | not checked (TextureRect, fit width) | |
| cutscene stills | 1024x1536 | full screen (816 x about 1770 canvas) | close to drawn size |
| menubgtablet.png | 1536x1024 | no reference to it found by name in scripts/, scenes/ or project.godot | ships 2.16 MB |

Import setting checked on `buytorpedo.png.import` and a cutscene still: `compress/mode=0` (lossless). The .ctex files are about the size of the PNGs, so zip compression does almost nothing on them (99.95 of 100.13 MB).

## What is not verified

- Any phone number (launch, frame time, heat, memory). All of the above ran on the Mac.
- Shop frame times (not reached, see above).
- End-to-end release launch with the splash (derived only).
- Whether the drawn sizes above hold on every screen (taken from code constants, not measured in frames).
