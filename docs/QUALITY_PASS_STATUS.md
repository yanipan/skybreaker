# Skybreaker quality pass: running status

Mission text: `~/FleetDuel/docs/SKYBREAKER_QUALITY_PROMPT.md`. Branch: `quality-pass` (local, never pushed to master).
Last update: 27/11/2026.

## Who plays it and the core loop (Phase 0, item 1)
1. Players today: almost nobody outside the family. Telemetry 6 to 20/11 showed 0 real players on Google Play; the real play data is Yaniv and his son on TestFlight (one full 24-sector win in about 50 minutes).
2. Intended player: kids from about 8 and casual arcade adults. Store ratings: Apple 9+, Google Play target audience 13+ (set 6/11 so free-typed pilot names are allowed). The mission's kid panel (7 to 13) is younger than the Play setting.
3. Core loop: drag the ship, hold the fire wheel (phaser, beam, missiles) and the torpedo button, kill waves, collect coins and power-ups, reach the starbase shop between sectors, buy upgrades, beat a boss every few sectors, 24 sectors in 6 acts with narrated story clips.
4. Stakes: 3 lives; a death restarts the sector with gear kept; game over ends the run (score to the leaderboard, PLAY AGAIN). No permanent progression between runs yet (planned in docs/PLAN_1_1.md).
5. Around the loop: weekly and all-time leaderboard, friend challenge codes, co-op with a friend or an AI partner, 20 languages. Free, no ads, no purchases.

## State of the repo at the start
- master has 12 unpushed commits plus a large uncommitted working tree (1.0.1 balance pass, 20 languages, audit fixes, smoke.sh), parked "until Apple approves 1.0". The quality pass builds on that tree.
- Live: Google Play 1.0.2 (vc 31). Apple: 1.0 with build 35 waiting for review. Latest TestFlight build 41 (internal).
- Save folder backed up before any run: `~/skybreaker_backups/userdata_before_quality_pass_2026-11-27` (md5 of all files 32ed9d89c264321df9bf607c57a5305e). All quality-pass runs use a private HOME so the real save folder is never touched.

## Phase log
| Phase | State | Notes |
|---|---|---|
| 0 baseline | done except measurements | 330 frames at 3 sizes + de/he/ja, 47 sheets (docs/quality/baseline/sheets), walkthrough of 3 runs (walkthrough/TIMELINE.md), INVENTORY.md. MEASURE.md (launch time, menu frame times, app size) still being produced by the walkthrough agent. Re-run capture: scripts/tools/quality/capture_screens.sh <out_dir> |
| 1 panels and audits | done | 12 reports in docs/quality/audits, merged into docs/QUALITY_AUDIT.md (128 rows + walkthrough rows Q-000, Q-129, Q-130). Grok did fairness, goal density, peak-end and the feedback table; Opus did the rest. Grok cannot open image frames (lane stalled), so frame judging stays on Opus. First-session (hero journey) audit by Grok not run yet: do it from TIMELINE.md |
| Gate 1 | answered 27/11 | Yaniv: ONE combined release tested once on TestFlight (no A/B/C split); fix the save bug; "decide and do" on start art / money sign and on audience; free-text names stay |
| quick wins 1 | committed 10b61f4 | pause / game over / victory buttons, overlap, debug line debug-only |
| save bug Q-022 | committed f03b97f | Grok lane; ChallengeOfflineTest 30 checks, mutation proven by me |
| 2 UI kit | committed eed9d18 | scripts/ui/Sb*.gd, docs/UI_KIT.md, KitTest 69. quit_on_go_back=false |
| 3 art direction | round 2 running | Round 1: kids voted C (6/10, 7.5 vs 6.9), art director A (40 vs 23). Working choice A "Arcade Cel" with the kids' requests; Yaniv asked A or C, no answer yet. Round 2 (Opus) makes Kai, Zibbo, key art, icons into game slots; then show Yaniv (Gate 2) |
| 4 screens | all four committed | menu 8069dac, shop c2c3967, online 24e8f71, hud 86148de. Real-input tests QMenuTest 67, QShopTest 60, QOnlineTest 85, QHudTest 67. Full suite 27/11 evening: 48 green, BossNet + NetClient old failures, LangTest waits for translations |
| 5 sound | committed 5d3d088 | SfxTest 412. Previews docs/audio_preview (not yet heard by a person) |
| translations | committed d9023c5 | 92 new texts x 19 languages (5 Grok lanes, verified by script), LangTest 0 fails |
| integration | committed d9023c5 | kit fixes, sound wiring, MUSIC / SOUND rows, master limiter. KitTest now 160 |
| capture repair | committed a2c9aa9 | capture_screens.sh + qwalk work on the rebuilt game; docs/quality/after_r1 (captured BEFORE translations and review fixes: re-capture as after_r2 once art is in). Walkthrough: naive player first shot never -> 3.6 s |
| 6a second-model review | done, fixes committed 1042f7e + 264e3c7 | Grok lanes per file (docs/quality/review). Biggest: second finger could buy twice (fixed, tested). Whole-file Main.gd lanes stall: split by 460-line ranges |
| 6b old saves | committed 370d57b | OldSaveLoadTest 69 checks on a copy of the real save folder; run it with HOME=<scratch>/qa_home_S only |
| 6c iOS simulator r1 | committed 1578cce | docs/quality/sim_r1/REPORT.md: 6 findings (pause button over score in sector 1, keyboard over challenge buttons, countdown stall, ja ON/OFF, BEST vs SCORE, thin font he/ko/th), launch slow |
| 6d simulator fixes | running, Opus | fixes the 6 + splash hold shorter + MobileControls per-frame work + thin font in Player/EnemySpawner; re-runs sim into docs/quality/sim_r2 |
| art round 2 | running, slow | style A. Done so far: kai_portrait_neutral, keeper_idle, 6 icons. Blocked for hours by the Shimmy and Space Bananas sessions holding the image engines |
| remaining before TestFlight | | commit sim fixes; art into slots + import; capture after_r2 + before/after pair sheets; after-panel (kids A+B, parents, art director) and score table; smoke.sh incl. release stage; Gate 2/3 message to Yaniv; build with scripts/build/release_mac.sh ios upload ONLY after his go (he said "let's run on TestFlight"; internal TestFlight only, App Store submission untouched) |

## Decisions taken 27/11
- Audience: design for 8 to 13, readable at 7; store settings unchanged.
- Start art: frog king on cash replaced by ship + pilot key art (slot assets/sprites/ui/keyart_start.png). Money = coin icon + number, never "$".
- Fire mode default stays HOLD (Yaniv did not answer); one-time "hold to fire" guide added. Re-ask at Gate 2.
- Free-text names stay; privacy policy wording to be corrected at release.
- Parked 1.0.1 work committed as base 8796069 on quality-pass; master untouched, nothing pushed.

## Baseline scores (simulated panels, still frames)
| Panel | Score |
|---|---|
| Kids A / B: know what to tap | 5.8 / 5.8 |
| Kids A / B: understand numbers and icons | 4.2 / 4.2 |
| Kids A / B: exciting | 6.5 / 6.7 |
| Kids A / B: would show a friend | 4.8 / 5.2 |
| Parents: trust / ads clear / purchases clear / online safety / keep it | 5.4 / 5.8 / 4.8 / 4.6 / 5.2 |
| Art director: consistency / readability / charm / craft | 4 / 4 / 3 / 5 (Space Bananas 8 / 7 / 8 / 7) |

## Waiting on Yaniv (Gate 1)
1. Scope: the three releases proposed in the Gate 1 message.
2. Commit the parked 1.0.1 work as a base commit on quality-pass (master untouched)? Until then nothing is committed.
3. Q-022 offline challenge code damages the solo run (save bug, live): fix now?
4. Q-000 default fire mode: keep HOLD with a guide, or AUTO for new installs?
5. Q-020 / Q-021: replace the frog-king-on-cash start art and show credits instead of "$" (touches store screenshots)?
6. Q-023 Android back button, online on/off switch, always label AI partners, privacy policy and store copy wording.
7. Audience: kid panel is 7 to 13; Play target audience is 13+, Apple 9+.
8. Characters: the game has no named character; Phase 3 means inventing a pilot and cast.

## Rules learned
- Every Godot run uses HOME=<scratch>/qa_home_X (XDG_DATA_HOME does not isolate on macOS). Real save folder backup: ~/skybreaker_backups/userdata_before_quality_pass_2026-11-27.
- Borderless set at runtime gives exact capture sizes; no override.cfg needed.
- Windowed runs pause when the window loses focus (other apps); the walkthrough driver taps RESUME.
