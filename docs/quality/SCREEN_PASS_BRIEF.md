# Screen pass: common rules for every screen agent (27/11/2026)

You are moving ONE group of Skybreaker screens onto the shared UI kit. Skybreaker is a LIVE Godot 4.6.3 mobile game (portrait, canvas 816 wide, 20 languages). Branch `quality-pass`. Other agents are doing other screens at the same time.

## Read first
`CLAUDE.md`, `docs/UI_KIT.md` (the kit: use it for every control, never hardcode a colour or size), `docs/QUALITY_AUDIT.md` (find every row that names your screens and fix it unless it is marked as an owner decision), `docs/quality/audits/ui_code_review.md` (migration notes and what must NOT be touched in your files), the kid panel reports `docs/quality/audits/kid_panel_A.md` and `kid_panel_B.md`, and the reference patterns named in your task under `~/FleetDuel` (patterns to adapt, not code to copy; that game is landscape). Load the skills `godot-ui-control`, `game-ui-design`, `game-feel`, `godot-gdscript-headless-testing`.

## Hard rules
1. Display and feel only. Never change game logic, balance, random outcomes, what a button does, what is saved, when it is saved, prices, products, network calls or telemetry. Old saves must load unchanged. If a finding cannot be fixed without that, do not fix it: list it in your report.
2. File ownership is exclusive: edit ONLY the files named in your task. Never edit `scripts/ui/*` (the kit), `project.godot`, `i18n/strings.csv`, `i18n/tr/*`, `scripts/tools/quality/qshot_*`, or another agent's files. If the kit lacks something, build it locally in your file and list it under "kit requests" in your report.
3. Text: every player-facing string through `tr()`. Reuse existing keys where the wording fits. Put every NEW English key, one per line, exactly as written in code, into your own new file `i18n/keys_q_<yourname>.txt`. Do not run `i18n_build.py` and do not translate: a later step does that. Keep new texts short, simple enough for an 8 year old, with no idioms. Never build a sentence by gluing translated pieces.
4. Money is shown with the kit's coin icon and a number (`SbKit` coin helpers), never "$". Do not change the amounts.
5. Smallest text a child reads: `SbTheme.SMALL` (30). Touch targets at least 96x88 with 16 between them. Respect the safe area through the kit helper at 750x1334, 1290x2796 and 2048x2732.
6. Motion goes through the kit so the reduce-motion preference turns it off. New display preferences live in `SbPrefs` only.
7. Android back (`quit_on_go_back` is now false): use `SbKit.back_catcher()`; back closes the top popup, else does the screen's natural "back" (never quits a run without saving exactly as the existing button would).
8. Keep node names, button texts and public functions that existing tests or other scripts use (grep `scenes/tools` and `scripts/tools` for your file's function names and for button texts before renaming anything). If a test must change because the look changed, change only how it finds the control, never what it asserts, and say so.
9. No commits, no stash, no reset. Every Godot run uses a private home: `HOME=/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_<yourname> /Applications/Godot.app/Contents/MacOS/Godot ...`. Never pass a user arg starting with `--shots=`. A new `class_name` needs `--headless --path . --import` once.
10. No em dashes in code comments, strings or reports.

## What "done" means
- A real-input test `scenes/tools/Q<YourName>Test.tscn` (+ script in `scripts/tools/quality/q_<yourname>_test.gd`): every button on your screens pressed with real touch events through `Input.parse_input_event` (see `scripts/tools/quality/kit_test.gd`), asserting the same outcome the old button had, that nothing fires twice, that back works, and that no label is clipped in en, de, he and ja at the three sizes. Final line "N passed, M failed", exit code = failures. Prove 3 checks by mutation.
- Existing tests still green: run every `scenes/tools/*Test.tscn` headless except OnlineTest, OfflineQueueTest, CutsceneTapTest, QRScanTest, and report each summary line and exit code (formats differ: check both). BossNetTest and NetClientTest have known old failures.
- A capture script `scripts/tools/quality/q_<yourname>_view.gd` (+ scene) that saves each of your screens and states at the three sizes in en, plus de, he, ja at 1290x2796, into `docs/quality/after/<yourname>/`, and a before/after sheet built with the frames in `docs/quality/baseline/screens/`. Sizes are exact when the window is set borderless at runtime (see `scripts/tools/quality/qshot_run.gd`).
- You LOOKED at your frames at all three sizes (Read tool), then asked ONE fresh reviewer (Agent tool, model opus, given only the frames and the kid panel questions: do I know what to tap, do I understand each number and icon, is it exciting, would I show a friend, what is in the way) to criticise them, and fixed what it found.

## Report (under 300 words)
Functions touched; findings fixed (IDs); findings left and why; kit requests; new keys count; test summary lines before and after; the 3 mutation proofs; what the reviewer said and what you changed; what is not verified (nothing here runs on a real phone).
