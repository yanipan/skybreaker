extends Node
## Story wiring test, "The Sky Race" (scenes/tools/QStoryTest.tscn, 28/11/2026).
## Checks the 7 cutscenes against the LOCKED SCRIPT table of docs/story/STORY_RACE2.md section 7 (image file,
## speaker, exact line, seconds), beat counts 4 3 3 3 3 4 3, that every cutscene plays all its beats in order with
## the locked caption and the speaker's name tag, that each beat stays up its scripted time, that a real tap
## advances exactly one beat and the real SKIP ends it, that a missing still / clip / voice raises no error and
## shows the key art fallback (never black), that the same save flags are set as before (intro, act, ending), the
## section 6 in-game texts, no clipped caption or name tag in en, de, he, ja at 750x1334, 1290x2796, 2048x2732
## (plus a long fake caption and name), and that the narration tool's dry run lists 23 beats with the right voices.
## Every press is a real InputEventScreenTouch through Input.parse_input_event.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QStoryTest.tscn [-- --only=t_a,t_b]

const MAIN := "res://scenes/main/Main.tscn"
const PREFS := "user://q_story_test_prefs.cfg"
const SCRIPT_DOC := "res://docs/story/STORY_RACE2.md"
const TOOL := "res://scripts/tools/narration_tts.mjs"
const KEYART := "res://assets/sprites/ui/keyart_start.png"
const COUNTS: Array[int] = [4, 3, 3, 3, 3, 4, 3]
## Canvas sizes of the three devices (project stretch: 816 wide, expand), the same as QBossTest.
const CANVASES := {"750x1334": Vector2i(816, 1451), "1290x2796": Vector2i(816, 1769), "2048x2732": Vector2i(1089, 1452)}
const INSETS := {"750x1334": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"1290x2796": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"2048x2732": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const VOICES := {"NARRATOR": "Carter", "KAI": "Mia", "ORBI": "Pixie", "PEPPER": "Riley", "VEX": "Brick",
	"ZIBBO": "Hamish", "SKYBREAKER": "Russell", "NULL ARCHON": "Hades"}
## A caption longer than any locked line (German runs about 40% longer than English), and a long name.
const LONG_CAPTION := "Kapitänin Pepper fliegt immer hinter dir her, auch wenn du nein sagst!\nUnd der Riesenhimmelsbrecher schläft noch tief und fest hinter dem großen Mond."
const LONG_SPEAKER := "KAPITÄNIN PEPPER VON STERNENHAUSEN"
## Speed of the untapped run (beats are timed in game time, so the result does not change).
const FAST := 2.0

## Counts engine errors (push_error, failed loads) while a block runs.
class ErrCounter extends Logger:
	var errors: int = 0
	var last: String = ""
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		errors += 1
		last = "%s %s (%s:%d %s)" % [code, rationale, file, line, function]

var runner := false
var passed := 0
var failed := 0
var _backups: Dictionary = {}
var _only: PackedStringArray = []
var _locked: Array = []		# rows of the LOCKED SCRIPT table


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QStoryTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)
	SbKit.motion_override = 1.0
	SbKit.fake_insets = null
	Online.name_asked = true
	GameState.app_can_quit = true
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	Lang.apply("en")
	_locked = _read_locked_table()
	for t in ["t_script_table", "t_triggers_unchanged", "t_play_every_beat", "t_tap_and_skip", "t_missing_assets",
			"t_save_flags", "t_section6_texts", "t_no_clipping", "t_narration_dry_run"]:
		if not _only.is_empty() and not _only.has(t):
			continue
		print("-- ", t)
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	Engine.time_scale = 1.0
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if _backups.has(f):
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(_backups[f])
			w.close()
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_wipe_prefs()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


func _wipe_prefs() -> void:
	for f in [PREFS, PREFS + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


# ---------------------------------------------------------------- real input

func _pt(canvas: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * canvas


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = _pt(at)
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap_at(p: Vector2) -> void:
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(2)


# ---------------------------------------------------------------- data

## Rows of the LOCKED SCRIPT table: {id, image_file, speaker, line, seconds, clip}.
func _read_locked_table() -> Array:
	var rows: Array = []
	var text := FileAccess.get_file_as_string(SCRIPT_DOC)
	var at := text.find("## 7. LOCKED SCRIPT")
	if at < 0:
		return rows
	for line in text.substr(at).split("\n"):
		var l := line.strip_edges()
		if not l.begins_with("| ") or l.begins_with("| beat id") or l.begins_with("|---"):
			continue
		var cells := l.trim_prefix("|").trim_suffix("|").split("|")
		if cells.size() != 6 or not cells[1].strip_edges().begins_with("cutscene_"):
			continue
		rows.append({"id": cells[0].strip_edges(), "image_file": cells[1].strip_edges(), "speaker": cells[2].strip_edges(),
			"line": cells[3].strip_edges(), "seconds": float(cells[4].strip_edges()), "clip": cells[5].strip_edges() == "yes"})
	return rows


func _all_beats() -> Array:
	var out: Array = []
	for key in CutsceneData.ALL_KEYS:
		out.append_array(CutsceneData.beats_for(key))
	return out


func t_script_table() -> bool:
	_check(_locked.size() == 23, "locked table read from the story doc: 23 rows (%d)" % _locked.size())
	var counts: Array[int] = []
	for key in CutsceneData.ALL_KEYS:
		counts.append(CutsceneData.beats_for(key).size())
	_check(counts == COUNTS, "beat counts 4,3,3,3,3,4,3 (%s)" % str(counts))
	var beats := _all_beats()
	var bad: Array[String] = []
	for i in mini(beats.size(), _locked.size()):
		var b: Dictionary = beats[i]
		var r: Dictionary = _locked[i]
		var cap := String(b["caption"])
		if String(b["image_file"]) != r["image_file"]:
			bad.append("%s image %s" % [r["id"], b["image_file"]])
		if String(b.get("speaker", "")) != r["speaker"]:
			bad.append("%s speaker %s" % [r["id"], b.get("speaker", "")])
		if cap.replace("\n", " ") != r["line"]:
			bad.append("%s caption '%s'" % [r["id"], cap.replace("\n", " ")])
		if absf(float(b["duration"]) - float(r["seconds"])) > 0.001:
			bad.append("%s %.1f s" % [r["id"], float(b["duration"])])
		# one line break, between the two sentences
		var parts := cap.split("\n")
		if parts.size() != 2 or not (parts[0].ends_with(".") or parts[0].ends_with("!") or parts[0].ends_with("?")):
			bad.append("%s line break" % r["id"])
		if not CutsceneData.SPEAKERS.has(String(b.get("speaker", ""))):
			bad.append("%s unknown speaker" % r["id"])
	_check(beats.size() == 23 and bad.is_empty(), "every beat = the locked line, speaker, image name and seconds, line break between the sentences", "; ".join(PackedStringArray(bad.slice(0, 4))))
	var longest := 0.0
	for b in beats:
		longest = maxf(longest, float(b["duration"]))
	_check(longest <= 8.0, "no beat over 8.0 s (%.1f)" % longest)
	return true


func t_triggers_unchanged() -> bool:
	# The same as HEAD: keys, sectors and their order.
	_check(CutsceneData.TRIGGERS == {5: &"act1", 10: &"act2", 15: &"act3", 19: &"act4", 21: &"act5", 24: &"ending"}, "triggers unchanged: 5 10 15 19 21 24")
	_check(CutsceneData.INTRO_KEY == &"intro" and CutsceneData.ENDING_KEY == &"ending", "intro and ending keys unchanged")
	_check(CutsceneData.beats_for(&"nope").is_empty(), "unknown key has no beats")
	return true


# ---------------------------------------------------------------- playback

func _make(beats: Array) -> Cutscene:
	get_tree().paused = false
	var cs: Cutscene = load("res://scripts/Cutscene.gd").new()
	get_tree().root.add_child(cs)
	cs.play(beats)
	return cs


func _kill(cs: Variant) -> void:
	if is_instance_valid(cs):
		(cs as Node).queue_free()
	AudioManager.end_cutscene_music()
	get_tree().paused = false
	await _frames(2)


func t_play_every_beat() -> bool:
	Engine.time_scale = FAST
	var k := 0
	for key in CutsceneData.ALL_KEYS:
		var beats: Array = CutsceneData.beats_for(key)
		var cs := _make(beats)
		var done := [false]
		cs.finished.connect(func() -> void: done[0] = true)
		var order: Array[int] = []
		var shown: Array[float] = []
		var cap_bad: Array[String] = []
		var t := 0.0
		var cur := -1
		var music_ok := AudioManager._cutscene_music_on and AudioManager._music_player.stream != null \
				and AudioManager._music_player.stream.resource_path.ends_with("cutscene_race.mp3")
		var guard := 0.0
		while is_instance_valid(cs) and not cs._dismissing and guard < 80.0:
			if cs._current_index != cur:
				if cur >= 0:
					shown.append(t)
				cur = cs._current_index
				order.append(cur)
				t = 0.0
				await _frames(1)
				var b: Dictionary = beats[cur]
				var who := String(b["speaker"])
				if cs._caption.text != tr(String(b["caption"])):
					cap_bad.append("%d caption" % cur)
				if not cs._tag_row.visible or cs._tag_label.text != tr(who):
					cap_bad.append("%d tag '%s'" % [cur, cs._tag_label.text])
				if cs._tag_style.bg_color != Cutscene.speaker_color(who):
					cap_bad.append("%d tag colour" % cur)
				if cs._tag_label.get_theme_font_size(&"font_size") < SbTheme.SMALL:
					cap_bad.append("%d tag font" % cur)
				t += get_process_delta_time()
				continue
			await get_tree().process_frame
			var d := get_process_delta_time()
			t += d
			guard += d
		shown.append(t)
		var want: Array[int] = []
		for i in beats.size():
			want.append(i)
		_check(order == want, "%s plays all %d beats in order (%s)" % [key, beats.size(), str(order)])
		_check(cap_bad.is_empty(), "%s: locked caption, speaker name tag in the speaker's colour on every beat" % key, ", ".join(PackedStringArray(cap_bad)))
		var tbad: Array[String] = []
		for i in mini(shown.size(), beats.size()):
			var dur := float(beats[i]["duration"])
			if shown[i] < dur - 0.12 or shown[i] > dur + 0.25:		# loading a full still costs a frame or two
				tbad.append("%d: %.2f of %.1f s" % [i, shown[i], dur])
		_check(tbad.is_empty() and shown.size() == beats.size(), "%s: every untapped beat stays up its scripted seconds" % key, ", ".join(PackedStringArray(tbad)))
		var missing := 0
		for bt in beats:
			if not ResourceLoader.exists("res://assets/cutscenes/%s.png" % str(bt["image_file"])):
				missing += 1
		_check(cs.fallback_beats.size() == missing, "%s: exactly the beats without a still show the key art fallback (%d, %d missing)" % [key, cs.fallback_beats.size(), missing])
		_check(music_ok, "%s: the race cue plays under the slides" % key)
		await _until(func() -> bool: return done[0], 3.0)
		_check(done[0], "%s: finished emitted after the last beat" % key)
		k += beats.size()
		await _kill(cs)
	Engine.time_scale = 1.0
	_check(k == 23, "23 beats played in all (%d)" % k)
	return true


func t_tap_and_skip() -> bool:
	var beats: Array = CutsceneData.beats_for(CutsceneData.INTRO_KEY)
	var cs := _make(beats)
	var done := [false]
	cs.finished.connect(func() -> void: done[0] = true)
	await _wait(1.0)
	var mid: Vector2 = cs._viewport_size * Vector2(0.5, 0.4)
	_check(cs._current_index == 0, "starts on beat 1")
	await _tap_at(mid)
	_check(cs._current_index == 1, "one real tap -> beat 2 (at %d)" % (cs._current_index + 1))
	await _wait(0.9)
	await _tap_at(mid)
	_check(cs._current_index == 2, "second tap -> beat 3, one beat per tap (at %d)" % (cs._current_index + 1))
	_check(cs._caption.text == tr(String(beats[2]["caption"])) and cs._tag_label.text == tr("VEX"), "beat 3 shows its caption and VEX")
	await _wait(0.9)
	var skip: Control = cs._skip_btn
	_check(skip != null and skip.is_visible_in_tree(), "SKIP button shown")
	await _tap_at(skip.get_global_rect().get_center())
	_check(cs._dismissing, "real tap on SKIP ends the cutscene")
	await _until(func() -> bool: return done[0], 3.0)
	_check(done[0] and not get_tree().paused, "finished emitted and the tree unpaused after SKIP")
	await _kill(cs)
	# Tap on the last beat ends it too.
	cs = _make(beats)
	done[0] = false
	cs.finished.connect(func() -> void: done[0] = true)
	await _wait(0.8)
	for i in 3:
		await _tap_at(mid)
		await _wait(0.5)
	_check(cs._current_index == 3 and not cs._dismissing, "three taps -> last beat")
	await _tap_at(mid)
	await _until(func() -> bool: return done[0], 3.0)
	_check(done[0], "tap on the last beat ends the cutscene")
	await _kill(cs)
	return true


## The slot of the beat on screen (play() flips _using_a after filling the other slot).
func _shown_rect(cs: Cutscene) -> TextureRect:
	return cs._rect_b if not cs._using_a else cs._rect_a


func t_missing_assets() -> bool:
	var log := ErrCounter.new()
	OS.add_logger(log)
	push_error("q_story_test: logger self-check (expected)")
	_check(log.errors == 1, "error counter sees engine errors (self-check)")
	log.errors = 0
	# 1 missing still, clip and voice; 2 an old still that exists; 3 an old clip; 4 a beat with an old voice
	var beats: Array = [
		CutsceneData._beat("cutscene_99_no_such_still", "Missing still.\nNo clip, no voice.", 1.5, "KAI"),
		CutsceneData._beat("cutscene_00_intro_01_sky_cracks", "An old still.\nIt still loads.", 1.5, "ORBI"),
		CutsceneData._beat("cutscene_00_intro_04_kai_launch", "An old clip.\nIt still plays.", 1.5, "PEPPER"),
		CutsceneData._beat("cutscene_00_intro_03_vex_on_screen", "An old voice.\nThe beat waits for it.", 1.0, ""),
	]
	var cs := _make(beats)
	await _frames(3)
	var r: TextureRect = _shown_rect(cs)
	_check(cs.fallback_beats == [0], "missing still -> fallback (%s)" % str(cs.fallback_beats))
	var keyart: Texture2D = load(KEYART)
	_check(r.visible and r.texture == keyart, "fallback is the start key art, not black")
	_check(r.self_modulate.v < 0.6 and r.self_modulate.v > 0.2, "fallback darkened (value %.2f)" % r.self_modulate.v)
	_check(cs._caption_panel.visible and cs._tag_label.text == tr("KAI"), "caption and tag still shown on the fallback")
	cs._on_advance_requested()
	await _frames(3)
	r = _shown_rect(cs)
	_check(r.texture != null and r.texture.resource_path.ends_with("sky_cracks.png") and r.self_modulate == SbTheme.TEXT, "a still that exists shows as is")
	cs._on_advance_requested()
	await _frames(3)
	var v: VideoStreamPlayer = cs._video_b if not cs._using_a else cs._video_a
	_check(v.visible and v.stream != null, "a clip that exists plays")
	cs._on_advance_requested()
	await _frames(3)
	_check(not cs._tag_row.visible, "no speaker -> no tag")
	var voice: AudioStream = AudioManager.narration_for("cutscene_00_intro_03_vex_on_screen")
	_check(voice != null and absf(cs._beat_duration - maxf(1.0, voice.get_length() + Cutscene.NARRATION_TAIL_SECONDS)) < 0.01,
		"a voice holds the beat until it ends + tail (%.2f s)" % cs._beat_duration)
	await _kill(cs)
	# The real story with nothing new on disk: whole intro, no voice, no clip.
	var names_missing := 0
	for b in _all_beats():
		var f := String(b["image_file"])
		if not ResourceLoader.exists(Cutscene.CUTSCENE_DIR + f + ".png") and not ResourceLoader.exists(Cutscene.CUTSCENE_DIR + f + ".ogv"):
			names_missing += 1
	print("   new stills / clips on disk: %d of 23 beats have neither yet" % names_missing)
	cs = _make(CutsceneData.beats_for(CutsceneData.ACT_5_KEY))
	await _frames(3)
	for i in 3:
		cs._on_advance_requested()
		await _frames(3)
	await _kill(cs)
	OS.remove_logger(log)
	_check(log.errors == 0, "no engine error with missing still, clip and voice (%d)" % log.errors, log.last)
	return true


# ---------------------------------------------------------------- save flags

func _save_json() -> Dictionary:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://savegame.dat"))
	return p if p is Dictionary else {}


func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _cutscene_in(m: Node) -> Cutscene:
	if m == null:
		return null
	for c in m.get_children():
		if c is Cutscene:
			return c
	return null


func _start(level: int, intro_seen: bool, story_key: StringName = &"", warp: bool = false) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = 3
	GameState.intro_seen = intro_seen
	GameState.has_active_run = true
	GameState.pending_warp_entry = warp
	GameState.pending_story_key = story_key
	GameState.resume_pending = false
	GameState.save_run_state()
	get_tree().change_scene_to_file(MAIN)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree(), 5.0)
	await _frames(3)
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
	return _main()


func _skip(cs: Cutscene) -> void:
	await _tap_at(cs._skip_btn.get_global_rect().get_center())
	await _wait(EDGE_WAIT)


const EDGE_WAIT := 1.0


## Expected flags are read off Main.gd's cutscene code at HEAD (unchanged in this pass, see the report):
## intro: intro_seen true + saved; act: no flag changes, story key consumed; ending: won_once, run wiped to
## sector 1 with the veteran bonus, has_active_run false, saved.
func t_save_flags() -> bool:
	# intro
	var m := await _start(1, false)
	await _frames(3)
	var cs := _cutscene_in(m)
	_check(cs != null and cs._beats.size() == 4, "intro plays on the first entry to sector 1 (4 beats)")
	_check(not GameState.intro_seen and not bool(_save_json().get("intro_seen", true)), "intro_seen false while it plays")
	if cs != null:
		await _wait(0.8)
		await _skip(cs)
	_check(GameState.intro_seen and bool(_save_json().get("intro_seen", false)), "SKIP: intro_seen true and saved (as before)")
	_check(not get_tree().paused and m._spawner.is_processing(), "gameplay resumes after the intro")
	# a returning player: no intro
	m = await _start(1, true)
	await _frames(4)
	_check(_cutscene_in(m) == null, "intro_seen = no intro (as before)")
	# act 1 after the warp into sector 6
	var before := _save_json()
	m = await _start(6, true, CutsceneData.TRIGGERS[5], true)
	await _frames(3)
	cs = _cutscene_in(m)
	_check(cs != null and cs._beats.size() == 3 and String(cs._beats[0]["image_file"]).begins_with("cutscene_01_act1"), "act 1 plays on arrival in sector 6")
	_check(GameState.pending_story_key == &"", "story key consumed (plays once)")
	if cs != null:
		await _wait(0.8)
		await _skip(cs)
	var after := _save_json()
	_check(GameState.intro_seen and GameState.has_active_run and GameState.current_level == 6 and bool(after.get("intro_seen", false)) == bool(before.get("intro_seen", false)),
		"act: no save flag changes")
	# ending after sector 24
	GameState.won_once = false
	m = await _start(24, true)
	await _frames(3)
	m._spawner.set_process(false)
	m._begin_cutscene(CutsceneData.ENDING_KEY, false)
	await _frames(3)
	cs = _cutscene_in(m)
	_check(cs != null and cs._beats.size() == 3 and String(cs._beats[0]["speaker"]) == "SKYBREAKER", "ending plays (3 beats, the Skybreaker speaks first)")
	if cs != null:
		await _wait(0.8)
		await _skip(cs)
	var s := _save_json()
	_check(GameState.won_once and not GameState.has_active_run and GameState.current_level == 1 and GameState.money == GameState.VETERAN_BONUS,
		"ending: won_once, run wiped to sector 1 with the veteran bonus (as before)")
	_check(bool(s.get("won_once", false)) and not bool(s.get("has_active_run", true)) and int(s.get("current_level", 0)) == 1, "ending flags saved")
	var vic := m.find_child("VictoryLayer", true, false)
	_check(vic != null, "victory card after the ending")
	var line_ok := false
	if vic != null:
		for l in vic.find_children("*", "Label", true, false):
			if (l as Label).text == tr("VEX WANTS A REMATCH. BEAT YOUR TIME!"):
				line_ok = true
	_check(line_ok, "victory card says VEX WANTS A REMATCH. BEAT YOUR TIME!")
	get_tree().paused = false
	get_tree().unload_current_scene()
	await _frames(3)
	return true


func t_section6_texts() -> bool:
	_check(Pickup.collect_word(Pickup.Type.SIDEKICK) == "PEPPER IS HERE!" and Pickup.feedback_words(Pickup.Type.SIDEKICK) == ["PEPPER IS HERE!"], "sidekick pickup popup: PEPPER IS HERE!")
	var desc := ""
	for it in StarbaseShop.ITEMS:
		if it[0] == &"sidekick":
			desc = String(it[1])
	_check(desc == "Pepper flies with you, even if you say no.", "shop sidekick card line")
	var host := Node2D.new()
	get_tree().root.add_child(host)
	var texts := {}
	for t in [Boss.Type.FINAL, Boss.Type.BOSS4]:
		var b := Boss.new()
		b.type = t
		b.position = Vector2(400, 300)
		host.add_child(b)
		await _frames(2)
		b._on_phase_up(2)
		await _frames(1)
		var seen: Array[String] = []
		for c in b.get_children():
			if c is Label:
				seen.append((c as Label).text)
		texts[t] = seen
	_check(texts[Boss.Type.FINAL].has(tr("THE LOCKS FIGHT BACK!")) and not texts[Boss.Type.FINAL].has(tr("ENRAGED!")), "THE SKYBREAKER phase banner: THE LOCKS FIGHT BACK!", str(texts[Boss.Type.FINAL]))
	_check(texts[Boss.Type.BOSS4].has(tr("ENRAGED!")), "other bosses keep ENRAGED!", str(texts[Boss.Type.BOSS4]))
	host.queue_free()
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.queue_free()
	await _frames(2)
	var keys := FileAccess.get_file_as_string("res://i18n/keys_q_story.txt")
	var missing: Array[String] = []
	for b in _all_beats():
		if not keys.contains(String(b["caption"]).replace("\n", "\\n") + "\t"):
			missing.append(String(b["image_file"]))
	for sp in CutsceneData.SPEAKERS:
		if not keys.contains("\n" + sp + "\t"):
			missing.append(sp)
	for k in ["VEX WANTS A REMATCH. BEAT YOUR TIME!", "Pepper flies with you, even if you say no.", "PEPPER IS HERE!", "THE LOCKS FIGHT BACK!"]:
		if not keys.contains(k + "\t"):
			missing.append(k)
	_check(missing.is_empty(), "keys_q_story.txt has all 23 captions, 7 names and 4 in-game texts", ", ".join(PackedStringArray(missing)))
	return true


# ---------------------------------------------------------------- layout

func _scan(vp: SubViewport, cs: Cutscene, bad: Array[String], where: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
	var safe := SbKit.safe_rect(vp)
	var skip_r := cs._skip_btn.get_global_rect()
	for c in [cs._caption, cs._tag_label]:
		var lbl := c as Label
		if not lbl.is_visible_in_tree():
			bad.append("%s %s hidden" % [where, lbl.name])
			continue
		var why := SbKit.overflow_reason(lbl)
		if why != "":
			bad.append("%s %s: %s" % [where, lbl.name, why])
		var r := lbl.get_global_rect()
		if not screen.grow(1.0).encloses(r) or not safe.grow(1.0).encloses(r):
			bad.append("%s %s outside the safe area %s" % [where, lbl.name, r])
		if lbl.get_theme_font_size(&"font_size") < SbTheme.SMALL:
			bad.append("%s %s font %d" % [where, lbl.name, lbl.get_theme_font_size(&"font_size")])
		if r.intersects(skip_r):
			bad.append("%s %s under SKIP" % [where, lbl.name])
	var tag_r := cs._tag_panel.get_global_rect()
	var panel_r := cs._caption_panel.get_global_rect()
	if not panel_r.grow(1.0).encloses(tag_r):
		bad.append("%s tag outside the caption panel" % where)
	# start side: left in en / de / ja, right in he
	var rtl := SbTheme.is_rtl()
	var at_left := tag_r.position.x - panel_r.position.x < panel_r.end.x - tag_r.end.x
	if at_left == rtl:
		bad.append("%s tag on the wrong side (rtl %s)" % [where, rtl])


func t_no_clipping() -> bool:
	SbKit.motion_override = 0.0
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		for code in ["en", "de", "he", "ja"]:
			Lang.apply(code)
			var bad: Array[String] = []
			var n := 0
			var beats := _all_beats()
			beats.append(CutsceneData._beat("cutscene_99_long", LONG_CAPTION, 8.0, LONG_SPEAKER))
			var cs: Cutscene = load("res://scripts/Cutscene.gd").new()
			vp.add_child(cs)
			cs.play(beats)
			await _frames(2)
			for i in beats.size():
				cs._advance_to_beat(i, false)
				await _frames(3)
				_scan(vp, cs, bad, "%s#%d" % [String(beats[i]["image_file"]).right(14), i])
				n += 1
			_check(bad.is_empty() and n == 24, "no clipped caption or name tag: %s %s (%d beats + long fake)" % [size_name, code, n - 1], "; ".join(PackedStringArray(bad.slice(0, 3))))
			cs.queue_free()
			AudioManager.end_cutscene_music()
			get_tree().paused = false
			await _frames(2)
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	SbKit.motion_override = 1.0
	Lang.apply("en")
	return true


# ---------------------------------------------------------------- narration tool

func t_narration_dry_run() -> bool:
	var out: Array = []
	var tool := ProjectSettings.globalize_path(TOOL)
	var code := -1
	for node in ["node", "/opt/homebrew/bin/node", "/usr/local/bin/node"]:
		out.clear()
		code = OS.execute(node, [tool, "--dry-run"], out, true)
		if code == 0:
			break
	_check(code == 0, "narration_tts.mjs --dry-run runs without the API key (exit %d)" % code)
	var lines: Array[String] = []
	for chunk in out:
		for l in String(chunk).split("\n"):
			if l.begins_with("beat "):
				lines.append(l)
	_check(lines.size() == 23, "dry run lists 23 beats (%d)" % lines.size())
	var beats := _all_beats()
	var bad: Array[String] = []
	for i in mini(lines.size(), beats.size()):
		var b: Dictionary = beats[i]
		var cells := lines[i].split(" | ")
		var who := String(b["speaker"])
		if cells.size() < 6 or cells[0] != "beat " + String(b["image_file"]) or cells[1] != "speaker " + who \
				or cells[2] != "voice " + String(VOICES[who]) or cells[5] != String(b["caption"]).replace("\n", " "):
			bad.append(lines[i].left(90))
	_check(bad.is_empty() and lines.size() == 23, "every beat has its speaker's voice and the caption text", "; ".join(PackedStringArray(bad.slice(0, 2))))
	var all_text := "\n".join(PackedStringArray(out))
	var key := OS.get_environment("INWORLD_API_KEY")
	_check(key == "" or not all_text.contains(key), "the API key is never printed")
	return true
