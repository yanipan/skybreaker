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
| 6d simulator fixes | committed 181e7d7 | sim_r2 confirmed on iPhone 17 Pro Max; launch about 2 s faster |
| art round 2 + art in game | committed 181e7d7, ed0a3be | style A locked in docs/art/ART_BIBLE.md; Kai 4 moods + full body, Zibbo 3 moods, keyart_start, 12 icons; full-screen start art, Kai on cards, Zibbo reacts in shop. Sheet docs/quality/sheets_after/art_in_game_tall.jpg |
| RUNNING 27/11 20:00 (uncommitted work in the tree) | | (1) Opus asteroids: Asteroid.gd, EnemyExplosion.gd, AudioManager.gd, Juice helper, assets/audio/sfx/rocks, QRockTest; brief ~/FleetDuel/docs/REEL_ASTEROIDS_FOR_SKYBREAKER.md; item 5 (ore glint) left out: changes seeded drop order, needs Yaniv's yes. (2) Opus splash: scripts/SplashTitle.gd, Boot.gd, splash_sting, QSplashTest, docs/SPLASH.md, previews docs/quality/after/splash; guide ~/FleetDuel/docs/SPLASH_GUIDE_FOR_SKYBREAKER.md; full splash once a day, short otherwise. (3) Opus shop feel: StarbaseShop.gd view, CoopShop.gd, scripts/ui, QShopTest; briefs REEL_PURCHASE_FEEL_FOR_SKYBREAKER.md + REEL_9_FOR_SKYBREAKER.md. (4) Codex lane sbq_rev_main3_kit: review Main.gd 940-1400 + SbKit press code -> docs/quality/review/codex_main3_kit.md (~/.claude/cache/codex-lanes-mac/sbq_rev_main3_kit.last). (5) Grok lane sbq_policy_1 -> docs/quality/POLICY_AND_STORE_TEXT_DRAFT.md (draft only) |
| NEXT, in order | | 1 verify (run tests myself, look at frames) and commit the three Opus jobs; act on Codex findings. 2 full capture: scripts/tools/quality/capture_screens.sh docs/quality/after_r2 (QA_HOME must be a qa_home_A folder) + walkthrough; before/after pair sheets. 3 after-panel: kid panels A+B, parent panel, art director with the SAME questions as the baseline (prompts: see docs/quality/audits/*.md headers); score table before/after here. 4 full suite loop over scenes/tools/*Test.tscn (skip OnlineTest, OfflineQueueTest, CutsceneTapTest, QRScanTest; OldSaveLoadTest needs HOME=qa_home_S with a fresh copy of the backup) + scripts/tools/smoke.sh incl. release stage + one more simulator pass (splash, shop). 5 Gate message to Yaniv, then iOS build with scripts/build/release_mac.sh ios upload = INTERNAL TestFlight only (bump build number in the gitignored export_presets.cfg; App Store submission untouched; Yaniv said "let's run on TestFlight"). Android: nothing built or checked today |
| after Yaniv plays | | improvement rounds (mission Phase 7); voices for Kai and Zibbo (Inworld); Kai dance/win/lose clips; backgrounds; non-display findings (auto-fire default, when the shop appears, online off switch, label AI partners, policy and store text, store screenshots) |

## Decisions taken 27/11
- Audience: design for 8 to 13, readable at 7; store settings unchanged.
- Start art: frog king on cash replaced by ship + pilot key art (slot assets/sprites/ui/keyart_start.png). Money = coin icon + number, never "$".
- Fire mode default stays HOLD (Yaniv did not answer, asked 3 times); one-time "hold to fire" guide added.
- Art style: A "Arcade Cel" in the game (kids voted C 6/10 by 0.6 points, art director A 40 vs 23); Yaniv asked A or C three times, no answer; he saw the art.
- Yaniv 27/11 evening: "use opus and grok and codex if available". Codex account is small: one precise lane at a time. Grok cannot open images and stalls on diffs over about 500 lines per turn.
- Briefs from the Space Bananas session (owner's requests): asteroids, splash, purchase feel, upgrade feel. All in work.
- Yaniv 27/11 night: saw styles A and C, said "the rest please decide" and on ore glint "decide all, move on". Decided: style A stays (warmer faces from C in the next art batch); ore glint NOT built (changes seeded drop order, low value; revisit only if he asks); fire mode stays HOLD; boss fight changes (calm before boss, untouchable entrance, volley pauses, per-boss entrances) not in this release; splash stays as built (cut full version to about 3.5 s if 10 s feels long on TestFlight). Still his: read of docs/quality/POLICY_AND_STORE_TEXT_DRAFT.md and a listen to docs/audio_preview.
- Committed 27/11 night: asteroids 8bbae1b, shop feel 62c09cd, kit hold fixes from Codex review 04380be (KitTest 185), policy draft 7da8dbb, splash 3fde52c. Running: boss entrance wiring (Opus; brief docs/quality/REEL_BOSSES_BRIEF.md; audio files made, uncommitted in assets/audio/music/boss_* and assets/audio/sfx/boss, preview docs/audio_preview/boss/boss_flow_demo.wav). Known small: shop gain chip covers the item description for about 2 s.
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

## Scores after the main pass (27/11 night, fresh panels on docs/quality/after_r2, reports in docs/quality/audits_after)
| Panel | Before | After |
|---|---|---|
| Kids A / B: know what to tap | 5.8 / 5.8 | 5.8 / 6.0 |
| Kids A / B: understand numbers and icons | 4.2 / 4.2 | 4.0 / 4.0 |
| Kids A / B: exciting | 6.5 / 6.7 | 6.8 / 6.7 |
| Kids A / B: would show a friend | 4.8 / 5.2 | 5.5 / 5.2 |
| Parents: trust / ads clear / purchases clear / online safety / keep it | 5.4 / 5.8 / 4.8 / 4.6 / 5.2 | 6.0 / 8.6 / 7.6 / 4.4 / 5.2 |
| Art director: consistency / readability / charm / craft | 4 / 4 / 3 / 5 | 5.5 / 6.5 / 6 / 6.5 |

Reading: parents (money look) and art improved by more than a point. Kids did NOT improve: both panels blame the in-fight HUD (unlabelled bars, weapon numbers, pickups, torpedo button, guide bubbles over the ship). Parents' "keep it" is held down by non-display items (no online off switch, unlabelled computer partners, store and privacy text).

## Running 27/11 late night
- Opus HUD clarity round (Phase 7 round 1, lens: readability): Main.gd HUD, Mobile*.gd, WeaponMeters.gd, Pickup.gd, Starbase.gd, StarbaseShop.gd view, OnlineUI.gd, Boss.gd hints; test QClarityTest; frames docs/quality/after/clarity. Judged by "understand numbers and icons".
- Opus story writer: Yaniv asked for a NEW story with new stills, animated clips and speech, in style A, panel tested (story AND style). Step 1 writing only: docs/story/STORY_V2.md (same 7 cutscenes, same beat counts). Then: kid + parent panel on the script; show Yaniv script + 3 voice samples; first 4 to 5 stills judged by kids + art director before the rest; 22 stills + 7 clips (art.mjs, grok --video for clips, clip_to_ogv.sh); captions into CutsceneData.gd, translate x19, narration_tts.mjs --lang all (Inworld key from env, never printed).
- Done since last update: boss feel 6b6c35e; capture docs/quality/after_r2 (129 states x 3 sizes); full suite 55 tests, 53 green, BossNet + NetClient old failures (OldSaveLoadTest 69 with a correct copy of the backup: copy the INNER Skybreaker folder).
- Still to do before the gate: verify + commit clarity round and story; translate new keys; re-capture; smoke incl. release stage; simulator pass; gate message; internal TestFlight on his go.

## Overnight log (28/11)
- 00:10 story LOCKED: docs/story/STORY_RACE2.md (won blind 3-way twice and a blind A/B). In game c12bbb3 (QStoryTest 103). 20 languages merged (Grok + Opus proofread); English voices done; foreign voices being recast with native voices (agent; report docs/story/NARRATION_REPORT.md).
- 02:00 capture docs/quality/after_r3; fresh panels (docs/quality/audits_r3): kids A/B tap 6.5/6.7, numbers and icons 5.2/4.8, exciting 6.7/7.2, show a friend 5.0/5.8; art director 5/6/7/6, new story art 8.
- Running: clarity round 2 (Opus; q_clarity2; pickups tags, score vs coin popups, wheel names, fire guide, one guide at a time, score off boss); art agent making ALL 23 stills + 7 clips into docs/art/story/stills and clips (then I copy to assets/cutscenes, import, QStoryView, look).
- QUEUED after clarity 2 lands (same files): art consistency round, code only: shop cards use assets/sprites/ui/icons_q instead of painted pictures; background props dimmed and kept off the controls; pickup icons filled, not thin outlines; enemies tinted away from the hero's blue. Needs new art (later, list for Yaniv): bosses 2 to final share one design, skull faces; asteroid and explosion look.
- Then: capture after_r4, panels again, final verify (suite, smoke release stage, simulator, old saves), gate message. No upload.

## UPDATE 28/11 16:05: iOS build 45 on TestFlight

Delivery f4dc0b6a-1c37-4086-8420-5ba4d9e119a6, tag ios-build-45 = 8d53afe = build 44 + boss mode HUD (top info no longer covers bosses; QBossHudTest 177; display only). Full verification in one fresh home clean, smoke 7/7. Presets at 45. Waiting on Yaniv's play feedback; each note from him becomes a small verified fix and a new build on his yes.

## UPDATE 28/11 14:25: iOS build 44 on TestFlight

Delivery 8d32fc13-6798-48cd-b3b4-64e3cf999db5, tag ios-build-44 = 6be0cd5 = build 43 + one launch card (emblem + Shimonster, 1.0 s) per Yaniv. Smoke 7/7. Presets at 44. Waiting on Yaniv's play feedback and the gate decisions.

## UPDATE 28/11 13:40: iOS build 43 on TestFlight, GATE reached

Build 43: delivery b34fc065-c21b-4780-bb12-fe506b3c5445, tag ios-build-43 = 3e931c7, 221 MB. Verified: full suite (59 clean, 2 old net failures), release smoke 7/7, OldSaveLoadTest 69, simulator launch on two iPhones. Not pushed, no Play upload, App Store submission untouched, room server not updated.
Waiting on Yaniv: play build 43 and the decisions in the gate message (see memory file project_skybreaker_quality_pass_2026_11_27.md, last section). Next round starts from what he and the kids say.

## UPDATE 28/11 13:00: iOS build 42 on TestFlight (Yaniv said go)

Delivery 7db3de93-7236-443a-9efd-bc0dae910577, 221 MB, from 774a9d8 (code ab5f513) in clean worktree scratchpad build_head, release smoke 7/7. Presets at build 42 (next upload = 43). Not in it: finale ending fix, 4-callout guide. App Store submission untouched, nothing pushed, no Play upload. The earlier simulator build from that worktree lacked config/online_keys.gd (Telemetry and Online failed to compile): do not use it; rebuild for the simulator pass.

## UPDATE 28/11 13:20

Committed: ab5f513 finale "free the giant" (verified in one fresh home, full order), round 5 capture docs/quality/after_r5 (130 states x 3 sizes) and panels docs/quality/audits_r5 (Opus kids: tap 6.9, numbers 5.4, exciting 6.4, friend 5.7, story 4.7, bosses 6.7; Grok kids: 6.7, 5.3, 5.0, 5.0, 4.7, 5.5; Grok art director: 6, 6, 6, 6, machine-made 5, bosses 5, story 7, fight readability 5). Panels flat within noise: stop rule reached, real players next.
UNCOMMITTED, two fix rounds from the panel: (a) finale agent a380d3a6aa4888697: fight ends when the last lock breaks (no open-core finish; locks 25 percent each), gold 4-notch LOCKS bar, Skybreaker line 7 at the end, talk window fades before BOSS DEFEATED (Boss.gd, BossComm.gd, FinaleLocksTest, FINALE_LOCKS.md, docs/quality/after/locks). (b) guide agent a9550e2617aa8a51b: controls guide cut to four control callouts, real torpedo button (ControlsGuide.gd, q_final_test.gd, q_final_view.gd, keys_q_final.txt).
When both report: scratchpad verify_boss.sh (fresh home; expect all clean except BossNetTest 14/15, NetClientTest 19/21) + QMenuTest; translate any new key with one Grok lane; commit each.
Build "in the meantime" (Yaniv asked): clean worktree scratchpad build_head at HEAD ab5f513+, sim build log scratchpad sim_build_head.log, app under build_head/builds/sim_r1/dd/Build/Products/Debug-iphonesimulator/skybreaker.app. Run it on a simulator and look (launch, guide, story, run, boss, shop). His iPhone is paired (xctrace lists it): install on the phone ONLY on his explicit yes.
Then: full suite (scratchpad suite.sh), smoke.sh --release-only (qa_home_smoke), sim pass on the final commit, app size, gate message, memory + PM event.
Gate list: TestFlight go; room server update needed for online co-op finale (old clients see a full bar); 27 MB boss voices; permission soft pre-prompt; unproofed driver-line languages (docs/art/bosses/lines/proof has the proofed ones); score and lives panel sit over bosses; two art styles (17 enemy sprites); Hive Mother ship face vs portrait; story intro (no picture of Vex cheating, story giant unlike boss giant); seven other boss moves held; docs/art source PNGs are gitignored (/docs/art/**/*.png): back them up.

## QUEUE NOTE 28/11 (from the Space Bananas session, at Yaniv's request): permission prompts reel

Idea: never show a system permission prompt at app open; ask when it matters behind a soft "Not now / Turn on" screen. Checked in code: the only permission is the camera for the co-op QR scanner (scripts/net/CoopLobbyUI.gd _scan_screen; export_presets camera usage text). It is already asked only after the player taps SCAN QR CODE, on a screen that explains why and offers TYPE THE CODE INSTEAD. Missing: a soft pre-prompt before the system prompt, and a clear message plus the type-the-code path when the answer is no (iOS asks only once). No notifications or local network permission requested. Size: small (1 to 2 h) but needs a real phone to check; NOT in the current scope, list it at the gate. Notes: ~/FleetDuel/docs/REEL_NOTES_2026_11_27.md "Reel 13".

## UPDATE 28/11 11:35

Committed since 08:50: a184fd8 final round (first-run controls guide, HOW TO PLAY in settings, declutter; auto-fire removed), full suite clean, c981466 boss voice tool + English clips, a649266 / a542ce5 boss art (final set in docs/art/bosses/final, lineup sheet sent to Yaniv), 9d327fd boss install (sprites, tortoise part sprites, BossComm window + defeat bubble, 64 lines x 19 languages via tr, boss tests order-independent through scripts/tools/BossTestState.gd), 6ef8294 voices 19 languages (1,280 clips, 27 MB: flag app size at the gate; ru has substitute voices).
Yaniv: wait with TestFlight until everything running is finished; use Grok where possible and effective.
Running: finale locks agent a380d3a6aa4888697 (FINAL boss only, budget: total HP within 5 percent, TTK within 10 percent, no wire format change; docs/quality/FINALE_LOCKS.md; lock sprites in assets/sprites/boss/final_lock*.png). Grok proof runner (scratchpad boss_proof/run.sh): change lists land in docs/art/bosses/lines/proof/<code>.md and the lane edits docs/art/bosses/lines/<code>.json in place; after it, re-merge into i18n/tr (key = English line), rebuild, re-voice only changed lines with boss_lines_tts.mjs --lang <code> --only DRIVER:n --force.
Left: verify + commit finale; full suite (scratchpad suite.sh); smoke.sh --release-only (qa_home_smoke); simulator pass; final panel round on Grok; gate message; memory + PM event.
Scope note: the other seven boss signature moves are NOT in scope until Yaniv or the kids played the finale.

## UPDATE 28/11 08:50 (decisions)

Yaniv 28/11: NO auto-fire default ("reduces a lot of the skill"); build a first-run controls guide instead (final round agent a9550e2617aa8a51b re-scoped: remove auto-fire default entirely, guide shown once for new players, reopen from Settings, seen flag in SbPrefs). Boss mechanics: "you decide". Bosses and panels on Grok where effective. Then "Decide do".
My bets: v2 gunship look for all eight (881171d sheet); Hornet = Grok v2 #3 with hornet restored + big ring; Archon = ChatGPT v2 with lamp at chest; Tortoise = ChatGPT v2 hull + separate part sprites; bigger front cannons, bigger cockpit. Grok drafts hulls, ChatGPT draws drivers. Boss agent a2c1301fea625e195 delivers docs/art/bosses/final/ + lineup_sheet.jpg + panel/PANEL_GROK_LINEUP.md; nothing installed in the game until I look.
Driver lines: docs/art/bosses/lines/en.json (64 lines); Grok lanes sbq_bossline_<code>_1 write <code>.json (runner scratchpad boss_tr/run.sh). Then a second Grok lane per language proofreads, then voices via narration_tts (Google Chirp3 cast to pick, 8 drivers).
Mechanics order (mine): finale "free the giant" (4 locks as BossParts shielding the core) first, then one signature move per boss, balance tests after each. Not before art lands.
The scratchpad grok_final/auto_fire.json labels are now unused (auto-fire dropped).

## UPDATE 28/11 08:05

- Story clarity pass: verified by me (QStoryTest 103, FinaleTest, LangTest), committed 7560ae7.
- Boss bible v0.1 + 3 concepts: committed dc57a11, sheet sent to Yaniv. Three judges (docs/art/bosses/panel: PANEL_KIDS.md, PANEL_GROK_KIDS.md, ART_DIRECTOR.md) say keep drivers and idea, redo ship sprites: seen from above, visible guns, harder and darker, player ship as first reference, Hornet away from coin gold, Archon no halo or cyan. Boss agent a2c1301fea625e195 is drawing Hornet v2 and Archon v2 and a concept_sheet_v2.jpg with in-game composites. Other five bosses wait for Yaniv.
- Final round (agent a9550e2617aa8a51b), NOT committed: Codex review (lane sbq_final_review) found test cleanup deleting player files, missing guards, weak asserts; sent to agent. OPEN BLOCKER: QClarity2Test t_seeded_sector_unchanged differs in sector 3 with the diff (11 drops vs 10, coins 66 vs 61, same score). Do not commit until explained; if caused by the diff, remove the cause, never adjust the test.
- Grok translations for the 2 auto-fire labels wait in scratchpad grok_final/auto_fire.json (merge into i18n/tr after the final round is accepted).
- Decision for Yaniv: in AUTO mode firing stops while the weapon wheel is held (existing Player.gd behaviour); changing it is gameplay.

## RESUME HERE (28/11 about 07:10, before a context compaction)
Yaniv is awake. His newest ask: "start with the bosses designs, build a strategy: bosses must feel unique and special; give them voices of their own with the Google API; maybe a character driving each boss ship." Strategy given to him: each boss = a driver character (face in a cockpit, voice, verbal habit) + its own silhouette, colour and bullet look + entrance / phase / defeat gags (nobody hurt) + a comm window with 3 portrait moods. Phase A display and sound only (build now); Phase B one signature mechanic per boss (gameplay, needs his yes).
THREE AGENTS RUNNING (work uncommitted when they land; verify myself: tests, frames, diff; then commit):
1. Boss bible + concept test (Opus): writes docs/art/BOSS_BIBLE.md and docs/art/bosses/concept_sheet.jpg (Hornet Queen, Iron Tortoise, Null Archon: sprite concept + driver portraits). Next: look at the sheet, fresh kid panel + art director on it, SHOW Yaniv (SendUserFile), then the other 5 bosses, sprites at the same size and hitbox, portraits, 8 lines x 8 drivers x 20 languages with Google Chirp3 voices (env GOOGLE_TTS_SA=~/lomed-english/google-tts-service-account.json, billed to Origami GCP project, he said "it's cheap, use it"), comm window + gags wiring (display only), tests, panels.
2. Final round (Opus): AUTO-FIRE default for NEW installs only (one constant, existing players unchanged; my reversal, Yaniv must confirm), declutter (no COIN tags, one text layer), weapon names permanent on the wheel, card vs best number, boss HUD z-order, guides off shop text, German HEALTH label; QFinalTest; frames docs/quality/after/final. Verify with OldSaveLoadTest (HOME=<scratch>/qa_home_S + INNER backup folder), Balance, Seed, CoopBalance.
3. Story clarity pass (Opus): rewrites the 5 to 9 riddle-like lines, blind A/B, CutsceneData captions, 19 translations, voices for changed lines, Japanese caption wrap. Verify QStoryTest, FinaleTest, LangTest, look at en/he/ja frames.
THEN: full suite loop (QClarity2Test needs `--fixed-fps 60` as two separate args; time-based tests must NOT get that flag), scripts/tools/smoke.sh --release-only with HOME=<scratch>/qa_home_smoke (export templates copied in), simulator pass scripts/tools/quality/sim_build.sh, gate message, memory + PM event. Nothing pushed or uploaded; TestFlight upload still needs his explicit go.
Art queue: art.mjs, one job per engine, shared with his Shimmy session (check pgrep), screen must be unlocked (caffeinate runs until about 11:00). ChatGPT about 10 min per image with --ref; Grok about 1 min, good for plates and clips, draws characters off model.

## Morning state (28/11 about 07:00)
Committed overnight (all local, nothing pushed or uploaded): story locked + in game c12bbb3; 20 languages; voices (Inworld English; Google Chirp3 + Inworld for 19 languages, all 23 lines each) d891848; clarity round 2 d31355c; art consistency round fe55992; 23 story stills b4f55d2; 7 clips + 3 redone stills 26f4885; Codex test fix 9ea6838. Release smoke 7/7. Full suite 59 tests: 57 green + BossNet and NetClient old failures.

| Panel (simulated, fresh each round) | Baseline | Round 2 | Round 3 | Round 4 (final capture after_r4) |
|---|---|---|---|---|
| Kids A / B: know what to tap | 5.8 / 5.8 | 5.8 / 6.0 | 6.5 / 6.7 | 6.8 / 6.8 |
| Kids A / B: numbers and icons | 4.2 / 4.2 | 4.0 / 4.0 | 5.2 / 4.8 | 4.8 / 5.3 |
| Kids A / B: exciting | 6.5 / 6.7 | 6.8 / 6.7 | 6.7 / 7.2 | 6.5 / 6.8 |
| Kids A / B: show a friend | 4.8 / 5.2 | 5.5 / 5.2 | 5.0 / 5.8 | 5.5 / 5.3 |
| Kids A / B: story cutscenes | not asked | | | 3.8 / 5.2 |
| Parents: trust / ads / purchases / online safety / keep it | 5.4 / 5.8 / 4.8 / 4.6 / 5.2 | 6.0 / 8.6 / 7.6 / 4.4 / 5.2 | | 6.6 / 8.8 / 8.6 / 5.0 / 6.8 (story 7.6) |
| Art director: consistency / readability / charm / craft | 4 / 4 / 3 / 5 | 5.5 / 6.5 / 6 / 6.5 | 5 / 6 / 7 / 6 | 5 / 6 / 6 / 6 (story in game 7) |

Round 5 (28/11, capture after_r5, reports docs/quality/audits_r5): Opus kid panel (12 kids): tap 6.9, numbers and icons 5.4, exciting 6.4, show a friend 5.7, story 4.7, bosses cool 6.7 (new question). Grok kid panel (6 kids): 6.7, 5.3, 5.0, 5.0, 4.7, 5.5. Grok art director: characters 6, palette 6, type and spacing 6, icons 6, not machine-made 5, bosses as a set 5, story pictures 7, fight readability 5. No parent panel in round 5. Round 5 judged the build BEFORE the finale ending fix and the 4-control guide. No score moved a full point against round 4: stop rule reached.

Running at 07:00 (uncommitted when they land): (1) Opus final round: AUTO-FIRE default for NEW installs only (my reversal of the HOLD bet after three panel rounds; one constant; existing players unchanged; Yaniv to confirm), declutter (no COIN tags, one text layer at a time), weapon names permanent on the wheel, card vs best number, boss HUD z-order, guides off shop text, German HEALTH label; test QFinalTest; frames docs/quality/after/final. (2) Opus story clarity pass: rewrite the 5 to 9 riddle-like lines, blind A/B, captions, 19 translations, voices for changed lines, Japanese caption wrap.
Then: verify + commit both; full suite; release smoke; simulator pass (scripts/tools/quality/sim_build.sh); gate message; memory + PM event. NOT uploaded.
For Yaniv: store listing text still tells the OLD story (grandmother, "save what's left of humanity", "Fly alone", "offline"): must be rewritten before the next store release (draft only, his go). Parents' top blocker: PLAY NOW matches a stranger or an unlabelled computer partner and there is no off switch (feature, his decision). Needs an artist: bosses and the 17 enemy sprites to match the cartoon story (story shows cute bosses; the fight shows dark mechs, two skull faces). Voices to listen to. Thai / Hindi / Vietnamese need a native read.

## OVERNIGHT ORDER (Yaniv 28/11 about 00:00, going to sleep)
"Continue to improve and finish the build with all that's in the funnel. Test and use panels until high quality across the board. Use codex and grok where possible and if runs out of quota check every hour if it returns. The goal is a complete tested high scoring across the board build."
- Funnel = story (race v2 merge -> blind A/B vs STORY_FINAL -> lock), story art (sheets, all stills, 7 clips), voices x20 languages (cast A), story built into the game + brighter cutscene cue, improvement rounds with fresh panels until scores are high on every question (kids, parents, art director) or the stop rule, final verify (suite, smoke release stage, simulator, old saves, capture after_r3).
- Grok / Codex quota: on a 402 or limit, switch that work to Opus or do it myself, and re-check the lane once an hour.
- Upload: he did NOT answer the TestFlight question. Build the iOS archive locally if the script allows build without upload; do NOT upload. Android untouched.
- Story improvement state: DOCTOR_RACE.md (structure), PUNCH_GROK_1/2.md (lines), merge running -> STORY_RACE2.md.

## 12 HOUR AUTONOMOUS PLAN (Yaniv 27/11 about 23:00: "prepare for 12 hours autonomous mode"). Work this list top to bottom, do not wait for him.
Rules while he is away: decide and log every bet here; never push, upload, submit, touch store settings, prices, products, policy pages or send anything outside; no gameplay, balance or seeded-order changes; all work on quality-pass; commit after every verified step; verify every agent claim myself (tests, frames); Mac kept awake by `caffeinate -dimsu -t 43200` (art.mjs needs an unlocked screen: check before each art job; if locked, do all non-art work and say so).
1. STORY PICK. Three scripts: docs/story/STORY_V3.md (race with Vex, Opus), STORY_GROK_A.md (mystery "The Copied Voice"), STORY_GROK_B.md (comedy "Do Not Shake the Box"); blind copies docs/story/blind; blind panel -> docs/story/PANEL_THREE_STORIES.md. Pick the winner by the panel, merge the best steals (one writer agent, then one fresh panel), final script = docs/story/STORY_FINAL.md. Note: Grok A leans on English words shown in pictures (PLEASE OPEN THE SKY cards): that does not translate into 20 languages, weigh it.
2. ART STYLE TEST (running, Opus agent): 4 character sheets + 5 test stills in docs/art/story, sheet test_batch_sheet.jpg. Then fresh kid panel + art director judge it; fix prompts; then all stills for STORY_FINAL (about 23) and one clip per cutscene (art.mjs --engine grok --video, then scripts/tools/clip_to_ogv.sh). Reject anything off style A or off model.
3. VOICES. Default cast A (Yaniv got samples docs/story/voice_samples, no answer yet = go with A): narrator Carter, Kai Mia, Orbi Pixie, Pepper Riley, Vex Brick, Zibbo Hamish, Skybreaker Russell. Key: loaded as in scratch voices/key.mjs (env INWORLD_API_KEY or ~/lomed-english/scripts/generate-audio-inworld.js), never printed. Extend scripts/tools/narration_tts.mjs with a speaker per beat; all 20 languages.
4. BUILD STORY INTO THE GAME (one Opus agent, after 1): CutsceneData.gd lines + speakers + image names, i18n keys + 19 translations (Grok lanes, verify by script), 3 in-game texts, FinaleTest.gd + StoreScreenshotsGen.gd names, brighter cutscene music cue in G (extend, do not replace what works), a cutscene real-input test, old stills removed only after the new ones are in.
5. HUD CLARITY ROUND (running, Opus agent): verify (tests, frames), translate keys in i18n/keys_q_clarity.txt x19, commit. Judged by kids' "understand numbers and icons" (4.0).
6. IMPROVEMENT ROUNDS (mission Phase 7): capture -> fresh kid panel (rotate half the personas) + one lens (order: first 60 seconds; readability; feel on tap and hit; reward moments; loss and frustration; sound; art consistency; performance and size; accessibility) + second-model review of the diff (Codex or Grok) -> rank into docs/QUALITY_AUDIT.md -> fix 5 to 8 display-only items -> verify -> score table here. Every third round is polish only. Stop rule: two rounds with no full-point gain and no harmful finding, or 8 rounds. Known targets: art director list (shop card art vs cel keeper, orange ship on cards, pickups by colour only, bosses 2 to final share one template, background props as saturated as enemies), gain chip, SCORE over boss, co-op boss warning.
7. FINAL VERIFY before he is back: full suite loop (OldSaveLoadTest with qa_home_S + INNER Skybreaker folder of the backup), scripts/tools/smoke.sh incl. release stage, simulator pass (scripts/tools/quality/sim_build.sh; splash, shop, boss, story), capture docs/quality/after_r3, before/after sheets, score table, what is unverified.
8. GATE 3 MESSAGE ready for him: sheets, scores, unverified list, release plan. Do NOT upload to TestFlight until he says go (asked 27/11 23:00; if he answers yes: bump build number in export_presets.cfg, scripts/build/release_mac.sh ios upload = internal TestFlight only).
9. End: update this file, memory file project_skybreaker_quality_pass_2026_11_27.md, PM event.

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
