# Old save load (27/11/2026)

Verdict: the live save from before today's UI rebuild loads unchanged. `GameState.save_run_state()` writes the same `savegame.dat` bytes back. Display prefs do not touch that file or `settings.cfg`.

## What was checked

Source folder (read only, never modified): `~/skybreaker_backups/userdata_before_quality_pass_2026-11-27/Skybreaker/`.

Copied to a private Godot home and run as:

`HOME=/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_S /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://scenes/tools/OldSaveLoadTest.tscn`

Godot 4.6.3.stable.official.7d41c59c4. `--import` was run once first. The test refuses to save unless `OS.get_user_data_dir()` is that private copy.

`OldSaveLoadTest` reads `user://savegame.dat` the same way `SaveSystem._read_save_file` does (exists, open, `get_as_text`, `JSON.parse_string`, must be an object). After autoload `load_game()` / `load_settings()`, every saved field is compared to `GameState`: money, lives, current level, active run, both weapon-level dicts, both shields, energy cells, torpedoes (count, max, tier), sidekick, high score (the BEST value), run seed and token, challenge code / target / name, won_once, and every other key in the file (version against `SAVE_VERSION`). Then every `settings.cfg` key: fire mode (`fire_mode_v2`), joystick, controls side, vibration (`feel/haptics`), language. Pilot name comes from `pilot.cfg`. Telemetry enabled comes from `telemetry.cfg`.

It then calls `GameState.save_run_state()` once and checks the new file still has every key with the same values (no key dropped, none added, no value changed) and that `settings.cfg` still has every key and value. Then `SbPrefs.set_reduce_motion(true)` and `SbPrefs.set_tips_on(false)`. `savegame.dat`, `settings.cfg`, `pilot.cfg`, and `telemetry.cfg` must be byte-identical to the bytes from before that step. The two prefs must exist only in `user://ui_prefs.cfg`.

SHA-256 of the source folder, same before and after the run:

- `savegame.dat` `2ca79b337a34c726facf50703ac5f6745ab31ec7557d3e9226e9d6262bb0bb12`
- `savegame.bak` `55f60350e71c1314315c3c544cd9a76c684e34db794773841ef9e94ae3f16bb4`
- `settings.cfg` `90bc62869b36f37ae1379b8f110da5fca109d9c6625f0920a84c2ab70dee1dad`
- `pilot.cfg` `10a3f145da3ad96293811d743a67b943eeac9e04cfa04631c010b28a011db821`
- `telemetry.cfg` `195f3108eb501b8f3f275d52618e999d5ca9c1cdd3cae6b3ec71cfdfc2f4c64a`

After the run, the private copy's `savegame.dat`, `settings.cfg`, `pilot.cfg`, and `telemetry.cfg` were byte-identical to those source files. The copy's `savegame.bak` became a byte copy of the previous `savegame.dat`. That is the normal atomic rotate inside `save_game()` (old `.bak` replaced by the previous `.dat`). The source `.bak` was not touched. `ui_prefs.cfg` on the copy was only:

```
[ui]

reduce_motion=true
tips_on=false
```

## Output

Exit code 0.

```
PASS  user data dir is the private copy (/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_S/Library/Application Support/Godot/app_userdata/Skybreaker)
PASS  savegame.dat decodes as a JSON object
PASS  beam_gift_given = false
PASS  carry_active = false
PASS  carry energy cells = 0
PASS  carry_hp = 0
PASS  carry_max_shield = 1
PASS  carry max torpedoes = 2
PASS  carry_power_level = 1
PASS  carry shield = 0.0
PASS  carry sidekick = false
PASS  carry_speed_tier = 0
PASS  carry torpedoes = 0
PASS  carry torpedo tier = 0
PASS  carry weapon levels = {  }
PASS  carry_weapon_type = 0
PASS  challenge code =
PASS  challenge name =
PASS  challenge target = 0
PASS  current_level = 1
PASS  has_active_run = true
PASS  high_score (best) = 12840
PASS  intro_seen = true
PASS  lives = 3
PASS  money = 1
PASS  respawn energy cells = 0
PASS  respawn_hp = 0
PASS  respawn_max_shield = 1
PASS  respawn max torpedoes = 2
PASS  respawn_pending = false
PASS  respawn_power_level = 1
PASS  respawn shield = 0.0
PASS  respawn_speed_tier = 0
PASS  respawn torpedoes = 0
PASS  respawn torpedo tier = 0
PASS  respawn weapon levels = {  }
PASS  respawn_weapon_type = 0
PASS  run_deaths = 0
PASS  run_score = 0
PASS  run_secs = 0.0
PASS  run_sectors = []
PASS  run seed = 573405127
PASS  run token =
PASS  sector_deaths = 0
PASS  total_score = 106
PASS  save version = 2.0 (SAVE_VERSION 2)
PASS  won_once = false
PASS  settings.cfg loads
PASS  settings fire mode = 1
PASS  settings controls side = 0
PASS  settings joystick = true
PASS  settings vibration = true
PASS  settings language = ""
PASS  pilot name = "Pilot-0000"
PASS  telemetry enabled = true
PASS  savegame.dat still decodes after save_run_state()
PASS  resave drops no save key
PASS  resave changes no save value
PASS  resave adds no save key
PASS  settings.cfg keeps every key and value
PASS  savegame.dat is byte-identical after display prefs
PASS  settings.cfg is byte-identical after display prefs
PASS  pilot.cfg is byte-identical after display prefs
PASS  telemetry.cfg is byte-identical after display prefs
PASS  display prefs file is user://ui_prefs.cfg
PASS  reduce motion on and tips off in SbPrefs
PASS  ui_prefs.cfg stores reduce_motion and tips_on
PASS  savegame.dat has no display pref keys
PASS  settings.cfg has no display pref keys
69 passed, 0 failed
```

The version line prints `2.0` because the check label stringifies the parsed JSON number. The comparison is `int(parsed) == SaveSystem.SAVE_VERSION` (2). The file text is `"version":2` and stayed byte-identical.

Loaded values that matter: money 1, lives 3, sector 1, run still active, best 12840, run seed 573405127, empty run token, empty challenge, won_once false, fire mode HOLD (1), controls side left (0), joystick on, vibration on, language empty (follow the phone), pilot `Pilot-0000`, telemetry on. This file's carry and respawn slots are the stored defaults (empty weapon dicts, shield 0, no cells, no torpedoes, no sidekick). Those defaults matched. A populated weapon dict was not in this save.

## Git diff, 8796069 to HEAD

Command: `git diff 8796069 -- scripts/autoloads/SaveSystem.gd scripts/autoloads/GameState.gd docs/SAVE_SCHEMA.md`

Result: empty. No lines changed.

`SAVE_VERSION` is `2` at `8796069` and at HEAD. No save key was added, removed, or renamed in `save_game()` / `_apply_save_data()`. The previous committed writer and today's loader use the same schema, so a save that binary would write is the schema this code already loaded above. `git stash` was not used.

## What today's work changed on the save and settings path

Not the schema files. The diff above is empty, and `scripts/autoloads/Online.gd`, `Telemetry.gd`, and `Lang.gd` are also unchanged since `8796069`.

Added: `scripts/ui/SbPrefs.gd` (`user://ui_prefs.cfg` only). Reduce motion, tips, seen guides, and (via `AudioManager`) music and sfx volume go there. `StartScreen` toggles reduce motion and tips through `SbPrefs` and says those keys must not be written to `settings.cfg` or the run save. The test confirms that: after turning reduce motion on and tips off, `savegame.dat` and `settings.cfg` were byte-identical and contain neither key.

`f03b97f` (failed friend challenge no longer wipes the solo run) changes `StartScreen.start_challenge` only. On server failure it restores the in-memory fields `begin_run` cleared and returns without saving. `save_run_state()` still runs only on the success path, inside `_prepare_new_run`. The on-disk key set did not change.

Pre-existing, not introduced by today's UI work (`GameState.gd` is identical to `8796069`): `load_settings()` ignores a stored `fire_mode_v2` and forces `FireMode.HOLD`. This save already stores `1` (HOLD), so the loaded value matches the file. A save that still said AUTO (`0`) would come back as HOLD. `save_settings()` would then write HOLD. That is outside this file and outside today's diff.

`docs/SAVE_SCHEMA.md` is behind the code (it omits run seed, token, challenge fields, won_once, and others). It was already behind at `8796069`. The test compared the file to `GameState` and to `save_game()`, not to that doc.

## Limits

One real save, plus its `.bak` (not loaded, because `.dat` parses). Carry gear in this save is empty, so a non-empty weapon-level dict was not present to compare. The resave of this file was byte-identical, which covers every key it does contain. The older `.bak` snapshot is replaced when the game saves again. That rotate is the existing atomic write, and the current `.dat` did not change.

CONFIDENCE: high
