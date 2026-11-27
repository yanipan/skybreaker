# iOS Simulator pass r1 (27/11/2026, commit a2c9aa9, debug template, offline)

Devices: iPhone 17e (notch), iPhone 17 Pro Max (Dynamic Island), iPad mini, portrait. Build: scripts/tools/quality/sim_build.sh (about 25 s). Screenshots and CONTACT_*.jpg sheets in this folder, logs in logs/.

| Row | Result |
|---|---|
| A cold launch | pass on all three; slow: about 8.6 s to menu on 17e, about 10 s on iPad; no engine logo; tap-to-skip works |
| B settings and languages | pass; no missing glyphs in de, he, ja, ar, th, hi, zh |
| C first run | fail on all three (finding 1); shop, sector tally, warp not reached |
| D Home and return, CONTINUE, rotation | pass on Pro Max; Home and return pass on iPad |
| E leaderboard, co-op | pass; challenge code screen fails (finding 2) |

Findings
1. Sector that opens with a cutscene (first sector after NEW GAME): pause button covers the score; `MobileControls._on_cutscene_finished` shows the button but `Main._layout_hud` is not re-run. Seen by the supervisor in CONTACT_iPhone17ProMax_1of2.jpg.
2. Challenge code screen: iOS keyboard covers both buttons.
3. After CONTINUE the countdown stays on "3" for over 3 s.
4. Japanese settings show English ON / OFF.
5. Game over card shows BEST 396 above SCORE 394 on the best run so far.
6. Hebrew, Korean, Thai fall back to a thin font in places.

Log: 0 SCRIPT ERROR, 0 warnings; 18 engine ERROR lines of two kinds (`can_process !is_inside_tree` 11x on screen changes, `mouse_get_position` 7x once per launch).

Not verified: shop, sector tally, warp, Korean, rows D and E on the 17e, a release build; and what a simulator cannot show: touch feel, haptics, speaker, performance, heat, camera.
