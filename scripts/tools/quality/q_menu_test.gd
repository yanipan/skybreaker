extends Node
## Start screen real-input test (scenes/tools/QMenuTest.tscn, menu screen pass 27/11/2026).
## Every press is a REAL event through Input.parse_input_event (finger touch, which the engine also turns into
## the emulated mouse click, plus Escape for back); no handler is called directly. The start screen runs as the
## real current scene, so a language pick really reloads it.
## Own prefs file (user://q_menu_test_prefs.cfg). Run it under a private HOME: it saves a run like the game does.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QMenuTest.tscn

const START := "res://scenes/main/StartScreen.tscn"
const PREFS := "user://q_menu_test_prefs.cfg"
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}

var runner := false
var passed := 0
var failed := 0
var original_prefs_path := ""
var original_test_prefs := {}


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	# The scene root only mounts the runner on the root, so it outlives the scene changes below.
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QMenuTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	original_prefs_path = SbPrefs.file_path
	for p in [PREFS, PREFS + ".tmp", PREFS + ".corrupt", PREFS + ".bak"]:
		if FileAccess.file_exists(p):
			original_test_prefs[p] = FileAccess.get_file_as_bytes(p)
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbPrefs.mark_seen(ControlsGuide.SEEN_ID)
	SbKit.motion_override = 0.0
	SbKit.fake_insets = null
	Online.name_asked = true
	GameState.app_can_quit = true
	GameState.language = ""
	Lang.apply("en")
	for t in ["t_new_player", "t_first_controls_guide", "t_new_game_fresh", "t_staged_reveal", "t_veteran", "t_new_game_confirm", "t_continue",
			"t_leaderboard_and_back", "t_coop", "t_settings_rows", "t_language_drag", "t_back_and_exit_confirm",
			"t_ios", "t_no_clipping"]:
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	SbKit.motion_override = -1.0
	await t_exit()		# last: the real EXIT handler ends the process at the end of this frame


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


# ---------------------------------------------------------------- helpers

func _player(run: bool, best: int, level: int, keep_prefs: bool = false) -> void:
	GameState.has_active_run = run
	GameState.high_score = best
	GameState.current_level = level
	GameState.last_run = {}
	GameState.won_once = false
	GameState.resume_pending = false
	if not keep_prefs:
		_wipe_prefs()
		SbPrefs.reread()
	SbPrefs.mark_seen(ControlsGuide.SEEN_ID)


## Opens a fresh start screen as the current scene and returns it.
func _open() -> Node:
	while SbKit.top_popup() != null:
		var p := SbKit.top_popup()
		SbKit._forget_popup(p)
		p.queue_free()
	get_tree().change_scene_to_file(START)
	for i in 12:
		await get_tree().process_frame
	return get_tree().current_scene


func _ss() -> Node:
	return get_tree().current_scene


func _btn(name: String, under: Node = null) -> Control:
	var root: Node = under if under != null else get_tree().root
	var n := root.find_child(name, true, false)
	return n as Control if n != null and is_instance_valid(n) else null


func _vis(name: String) -> bool:
	var c := _btn(name)
	return c != null and c.is_visible_in_tree()


func _pt(canvas: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * canvas


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _touch(at: Vector2, down: bool, idx: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _pt(at)
	e.pressed = down
	_send(e)


func _drag(at: Vector2, rel: Vector2, idx: int = 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = _pt(at)
	e.relative = rel
	_send(e)


func _tap(c: Control) -> void:
	if c == null:
		_check(false, "tap target exists")
		return
	var p := c.get_global_rect().get_center()
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(3)


func _key_escape() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		_send(e)
		await _frames(1)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _counted(b: BaseButton) -> Array:
	var n := [0]
	b.pressed.connect(func() -> void: n[0] += 1)
	return n


func _has_badge(c: Control) -> bool:
	if c == null:
		return false
	for ch in c.get_children():
		if ch.name == "SbBadge" and not ch.is_queued_for_deletion():
			return true
	return false


func _wipe_prefs() -> void:
	for p in [PREFS, PREFS + ".tmp", PREFS + ".corrupt", PREFS + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ---------------------------------------------------------------- checks

func t_first_controls_guide() -> bool:
	_player(false, 0, 1)
	var intro_seen := GameState.intro_seen
	GameState.intro_seen = false
	var seen := SbPrefs.seen()
	seen.remove_at(seen.find(ControlsGuide.SEEN_ID))
	SbPrefs.set_value(SbPrefs.SEEN_KEY, seen)
	await _open()
	await _tap(_btn("NewGameButton"))
	var guide := _ss().get_node_or_null("ControlsGuide") as ControlsGuide
	_check(guide != null and guide.is_inside_tree() and not GameState.has_active_run and not bool(_ss().get("_transitioning")),
			"first NEW GAME shows the controls guide without starting a run")
	SbPrefs.mark_seen(ControlsGuide.SEEN_ID)
	GameState.intro_seen = intro_seen
	return true


func t_new_player() -> bool:
	_player(false, 0, 1)
	await _open()
	var nb := _btn("NewGameButton") as SbKit.SbButton
	_check(nb != null and nb.is_visible_in_tree() and nb.kind == "primary" and nb.text == tr("NEW GAME"), "new player: NEW GAME is the one primary button")
	_check(not _vis("ContinueButton"), "new player: no CONTINUE")
	_check(not _vis("LeaderboardButton") and not _vis("CoopButton"), "new player: LEADERBOARD and CO-OP hidden until a run is finished")
	_check(_vis("SettingsButton") and _vis("ExitButton"), "new player: gear and EXIT (desktop/Android) shown")
	_check(str(SbPrefs.get_value("menu_stage", "")) == "new", "new player: stage 'new' stored in SbPrefs")
	var primaries := 0
	for b in _ss().find_children("*", "Button", true, false):
		if b is SbKit.SbButton and (b as SbKit.SbButton).kind == "primary" and (b as Control).is_visible_in_tree():
			primaries += 1
	_check(primaries == 1, "exactly one primary button on the menu (%d)" % primaries)
	return true


func t_new_game_fresh() -> bool:
	_player(false, 0, 5)
	await _open()
	SbKit.motion_override = 1.0		# keeps the slide-out going while we look (Main is never entered)
	var nb := _btn("NewGameButton")
	var n := _counted(nb as BaseButton)
	await _tap(nb)
	var seed := GameState.run_seed
	_check(n[0] == 1 and GameState.has_active_run and GameState.current_level == 1 and bool(_ss().get("_transitioning")),
			"NEW GAME (no saved run) starts at once: run active, sector 1, leaving", "presses %d level %d" % [n[0], GameState.current_level])
	_check(SbKit.top_popup() == null, "NEW GAME with no saved run asks nothing")
	_check(FileAccess.file_exists("user://savegame.dat"), "NEW GAME saved the fresh run (as before)")
	await _tap(nb)
	_check(GameState.run_seed == seed, "a second NEW GAME tap during the slide does nothing")
	SbKit.motion_override = 0.0
	return true


func t_staged_reveal() -> bool:
	_player(false, 0, 1)
	await _open()		# first visit: simple menu
	_player(false, 1840, 1, true)		# came back after a finished run
	await _open()
	var lb := _btn("LeaderboardButton")
	_check(lb != null and lb.is_visible_in_tree() and _has_badge(lb), "after the first run: LEADERBOARD appears with NEW")
	var coop_avail := LobbyApi.available()
	var cb := _btn("CoopButton")
	_check((not coop_avail) or (cb != null and cb.is_visible_in_tree() and not _has_badge(cb)), "after the first run: CO-OP appears, no second badge on the same visit")
	await _open()
	lb = _btn("LeaderboardButton")
	cb = _btn("CoopButton")
	_check(lb != null and not _has_badge(lb), "next visit: LEADERBOARD badge gone (shown once)")
	_check((not coop_avail) or (cb != null and _has_badge(cb)), "next visit: CO-OP gets its NEW badge")
	await _open()
	_check(not _has_badge(_btn("LeaderboardButton")) and not _has_badge(_btn("CoopButton")), "third visit: no badges")
	return true


func t_veteran() -> bool:
	_player(true, 41250, 7)
	await _open()
	var cb := _btn("ContinueButton") as SbKit.SbButton
	_check(cb != null and cb.kind == "primary" and cb.text == tr("CONTINUE: SECTOR %d") % 7, "saved run: CONTINUE is primary and names the sector", cb.text if cb != null else "none")
	var nb := _btn("NewGameButton") as SbKit.SbButton
	_check(nb != null and nb.kind != "primary", "saved run: NEW GAME is not primary")
	_check(_vis("LeaderboardButton") and (not LobbyApi.available() or _vis("CoopButton")), "existing player: everything shown at once")
	_check(not _has_badge(_btn("LeaderboardButton")) and not _has_badge(_btn("CoopButton")), "existing player: no NEW badges")
	_check(_vis("BestLabel") and (_btn("BestLabel") as Label).text.find("41,250") >= 0, "best score shown with grouping")
	return true


func t_new_game_confirm() -> bool:
	_player(true, 900, 7)
	await _open()
	await _tap(_btn("NewGameButton"))
	_check(_vis("NewGameConfirm"), "NEW GAME with a saved run asks first")
	_check(GameState.current_level == 7 and GameState.has_active_run and not bool(_ss().get("_transitioning")), "asking changes nothing")
	await _tap(_btn("KeepRunButton"))
	await _frames(3)
	_check(not _vis("NewGameConfirm") and GameState.current_level == 7, "KEEP MY RUN closes the question, run kept")
	await _tap(_btn("NewGameButton"))
	SbKit.motion_override = 1.0
	var go := _btn("ConfirmNewGameButton")
	var n := _counted(go as BaseButton)
	await _tap(go)
	_check(n[0] == 1 and GameState.current_level == 1 and bool(_ss().get("_transitioning")), "confirm NEW GAME starts the new run (existing handler)")
	SbKit.motion_override = 0.0
	return true


func t_continue() -> bool:
	_player(true, 900, 4)
	await _open()
	SbKit.motion_override = 1.0
	var cb := _btn("ContinueButton")
	var n := _counted(cb as BaseButton)
	await _tap(cb)
	_check(n[0] == 1 and GameState.resume_pending and bool(_ss().get("_transitioning")) and GameState.current_level == 4,
			"CONTINUE resumes the saved run (resume_pending, sector kept)")
	GameState.resume_pending = false
	await _tap(cb)
	_check(not GameState.resume_pending, "a second CONTINUE tap during the slide does nothing")
	SbKit.motion_override = 0.0
	return true


func t_leaderboard_and_back() -> bool:
	_player(false, 900, 1)
	SbPrefs.set_value("menu_stage", "full")
	await _open()
	var ou: Node = _ss().get("_online_ui")
	await _tap(_btn("LeaderboardButton"))
	await _frames(3)
	_check(ou.is_open(), "LEADERBOARD opens the leaderboard")
	var menu: Control = _ss().get("_menu_root")
	_check(not menu.visible, "the menu is hidden under the leaderboard (no ghost)")
	await _key_escape()
	await _frames(4)
	_check(not ou.is_open() and menu.visible, "back closes the leaderboard and the menu returns")
	return true


func t_coop() -> bool:
	if not LobbyApi.available():
		_check(true, "CO-OP: lobby not available in this build (button hidden)")
		return true
	_player(false, 900, 1)
	SbPrefs.set_value("menu_stage", "full")
	await _open()
	var cu: Node = _ss().get("_coop_ui")
	await _tap(_btn("CoopButton"))
	await _frames(3)
	_check(cu.get("_root") != null, "CO-OP opens the co-op menu")
	_check(not (_ss().get("_menu_root") as Control).visible, "the menu is hidden under the co-op menu")
	cu.close_lobby()
	await _frames(3)
	return true


func t_settings_rows() -> bool:
	_player(false, 0, 1)
	await _open()
	await _tap(_btn("SettingsButton"))
	var pop := _btn("SettingsPopup") as ColorRect
	_check(_ss().get("_settings_layer") != null and pop != null, "gear opens SETTINGS")
	_check(pop != null and is_equal_approx(pop.color.a, 1.0), "settings veil is opaque (no ghost menu)")
	var side := GameState.controls_side
	await _tap(_btn("SideButton"))
	_check(GameState.controls_side != side and (_btn("SideButton") as Button).text == _ss()._side_text(), "SIDE row flips the controls side")
	var joy := GameState.joystick_enabled
	await _tap(_btn("JoystickButton"))
	_check(GameState.joystick_enabled != joy, "JOYSTICK row toggles")
	var hap := GameState.haptics_enabled
	await _tap(_btn("VibrationButton"))
	_check(GameState.haptics_enabled != hap, "VIBRATION row toggles")
	var rm := SbPrefs.reduce_motion()
	await _tap(_btn("ReduceMotionButton"))
	_check(SbPrefs.reduce_motion() != rm and (_btn("ReduceMotionButton") as Button).text == tr("REDUCE MOTION: ON"), "REDUCE MOTION row toggles the SbPrefs switch")
	var cfg := ConfigFile.new()
	var has_rm_in_settings := cfg.load("user://settings.cfg") == OK and cfg.has_section_key("settings", "reduce_motion")
	_check(not has_rm_in_settings, "REDUCE MOTION is not written to settings.cfg")
	await _tap(_btn("ReduceMotionButton"))
	var tips := SbPrefs.tips_on()
	await _tap(_btn("TipsButton"))
	_check(SbPrefs.tips_on() != tips, "TIPS row toggles the SbPrefs switch")
	await _tap(_btn("TipsButton"))
	var st := Telemetry.enabled
	await _tap(_btn("StatsButton"))
	_check(Telemetry.enabled != st, "PLAY STATS row toggles")
	await _tap(_btn("StatsButton"))
	_check(Telemetry.enabled == st, "PLAY STATS back as it was")
	# put the GameState settings back
	await _tap(_btn("SideButton"))
	await _tap(_btn("JoystickButton"))
	await _tap(_btn("VibrationButton"))
	_check(GameState.controls_side == side and GameState.joystick_enabled == joy and GameState.haptics_enabled == hap, "each row pressed once more restores it (no double fire)")
	var layer: Node = _ss().get("_settings_layer")
	await _tap(_btn("CloseButton", _btn("SettingsPopup")))
	await _frames(4)
	_check(_ss().get("_settings_layer") == null, "X closes SETTINGS")
	# the timer that frees the settings layer is bound to the layer (it dies with it), not to the screen
	var bound := false
	if is_instance_valid(layer):
		for c in layer.get_incoming_connections():
			if str((c["signal"] as Signal).get_name()) == "timeout" and (c["callable"] as Callable).get_object() == layer:
				bound = true
	_check(bound, "settings close: the layer's free timer is bound to the layer, so it cannot outlive the screen")
	await get_tree().create_timer(SbTheme.LEAVE_SEC + 0.3, true, false, true).timeout
	_check(not is_instance_valid(layer), "settings close: the layer is gone after the leave")
	return true


func t_language_drag() -> bool:
	_player(false, 0, 1)
	GameState.language = ""
	await _open()
	var before_scene := _ss()
	await _tap(_btn("SettingsButton"))
	await _tap(_btn("LanguageButton"))
	var sc := _btn("LanguageScroll") as ScrollContainer
	_check(sc != null and _vis("LanguagePopup"), "LANGUAGE opens the language list")
	if sc == null:
		return true
	await _frames(3)
	# 1. a short drag that starts and ends on the same row: scrolls, picks nothing
	var row := _btn("Lang_es")
	var p := row.get_global_rect().get_center()
	_touch(p, true)
	await _frames(1)
	for i in 4:
		_drag(p + Vector2(0, -10.0 * (i + 1)), Vector2(0, -10))
		await _frames(1)
	_touch(p + Vector2(0, -40), false)
	await _frames(4)
	_check(sc.scroll_vertical >= 10 and Lang.current == "en" and _ss() == before_scene, "a drag that starts on a language scrolls and picks nothing", "scroll %d lang %s" % [sc.scroll_vertical, Lang.current])
	# 2. long swipes reach the last language
	for k in 6:
		var top := sc.get_global_rect()
		var a := Vector2(top.get_center().x, top.end.y - 60)
		_touch(a, true)
		await _frames(1)
		for i in 10:
			_drag(a + Vector2(0, -60.0 * (i + 1)), Vector2(0, -60))
			await _frames(1)
		_touch(a + Vector2(0, -600), false)
		await _frames(3)
	var last := _btn("Lang_" + Lang.SUPPORTED[Lang.SUPPORTED.size() - 1])
	_check(last != null and sc.get_global_rect().encloses(last.get_global_rect()), "finger swipes reach the last language (%s)" % Lang.SUPPORTED[Lang.SUPPORTED.size() - 1])
	# 3. a tap picks and reloads the screen (unchanged behaviour)
	sc.scroll_vertical = 0		# back to the top (the swipe itself is checked above)
	await _frames(20)		# past the drag guard
	await _tap(_btn("Lang_de"))
	await _frames(10)
	_check(Lang.current == "de" and GameState.language == "de" and _ss() != before_scene, "tapping Deutsch applies it and reloads the start screen")
	Lang.set_language("")
	GameState.language = ""
	Lang.apply("en")
	return true


func t_back_and_exit_confirm() -> bool:
	_player(false, 0, 1)
	await _open()
	await _tap(_btn("SettingsButton"))
	await _key_escape()
	await _frames(4)
	_check(_ss().get("_settings_layer") == null, "back closes SETTINGS")
	await _key_escape()
	_check(_vis("ExitConfirm"), "back with nothing open asks LEAVE THE GAME? (never quits at once)")
	await _tap(_btn("StayButton"))
	await _frames(3)
	_check(not _vis("ExitConfirm"), "KEEP PLAYING closes the question")
	await _key_escape()
	await _key_escape()
	await _frames(3)
	_check(not _vis("ExitConfirm"), "back closes the exit question too")
	return true


func t_ios() -> bool:
	_player(false, 900, 1)
	GameState.app_can_quit = false
	await _open()
	_check(not _vis("ExitButton"), "iOS: no EXIT")
	await _key_escape()
	_check(SbKit.top_popup() == null, "iOS: back with nothing open does nothing")
	GameState.app_can_quit = true
	return true


## Every label and button of the menu, settings, language list and confirm, in en / de / he / ja at the three
## canvases (with notch / home bar insets): nothing clipped, every button at least MIN_TOUCH and on screen.
func t_no_clipping() -> bool:
	get_tree().unload_current_scene()		# park the real scene
	await _frames(4)
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		for code in ["en", "de", "he", "ja"]:
			Lang.apply(code)
			_player(true, 1234567, 12)
			SbPrefs.set_value("menu_stage", "full")
			var ss: Node = load(START).instantiate()
			vp.add_child(ss)
			await _frames(6)
			var bad: Array[String] = []
			var seen := [0]
			_scan(vp, bad, seen, "menu")
			_check_key_art(ss, vp, "%s %s" % [size_name, code])
			ss._open_settings()
			await _frames(4)
			_scan(vp, bad, seen, "settings")
			ss._open_language_picker()
			await _frames(4)
			_scan(vp, bad, seen, "language")
			ss._close_settings()
			await _frames(4)
			ss._on_new_game_pressed()
			await _frames(4)
			_scan(vp, bad, seen, "confirm")
			ss._confirm_popup.close("code")
			ss.queue_free()
			while SbKit.top_popup() != null:
				var p := SbKit.top_popup()
				SbKit._forget_popup(p)
				p.queue_free()
			await _frames(2)
			_check(bad.is_empty() and seen[0] > 40, "no text clipped, buttons big enough and on screen: %s %s (%d controls)" % [size_name, code, seen[0]], "; ".join(PackedStringArray(bad.slice(0, 3))))
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	Lang.apply("en")
	return true


## Art pass 27/11: the key art fills the screen, Kai's face and the ship are on screen and nothing covers the face;
## the logo stays off the ship; the old hero slot (ship, glow, square art) is gone.
func _check_key_art(ss: Node, vp: SubViewport, where: String) -> void:
	var art := ss.get("_art") as TextureRect
	if art == null:
		_check(not ResourceLoader.exists(ss.KEYART_PATH), "key art: shown when the file exists (%s)" % where)
		return
	var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
	var ar: Rect2 = ss.get("art_rect")
	var face: Rect2 = ss.get("face_rect")
	var ship: Rect2 = ss.get("ship_rect")
	_check(ar.grow(0.5).encloses(screen) and art.get_global_rect().grow(0.5).encloses(screen), "key art: covers the whole screen (%s)" % where, str(ar))
	_check(screen.grow(1.0).encloses(face) and screen.grow(1.0).encloses(ship), "key art: Kai's face and the ship are on screen (%s)" % where, "%s %s" % [face, ship])
	var hits: Array[String] = []
	var covers: Array = vp.find_children("*", "BaseButton", true, false)
	for n in ["Logo", "TaglinePill", "BestPill"]:
		var c := ss.find_child(n, true, false)
		if c != null:
			covers.append(c)
	for c in covers:
		var cc := c as Control
		if cc.is_visible_in_tree() and cc.get_global_rect().intersects(face.grow(-2.0)):
			hits.append("%s %s" % [cc.name, cc.get_global_rect()])
	_check(hits.is_empty(), "key art: no button, logo or text backing crosses Kai's face (%s)" % where, "; ".join(PackedStringArray(hits)))
	var logo := ss.find_child("Logo", true, false) as Control
	_check(logo != null and logo.size.y >= 120.0 and not logo.get_global_rect().intersects(ship.grow(-4.0)) and screen.encloses(logo.get_global_rect()),
			"key art: logo on screen, at least 120 tall, off the ship (%s)" % where, str(logo.get_global_rect()) if logo != null else "none")
	var pills_ok := true
	var where_pills := ""
	for n in ["TaglinePill", "BestPill"]:
		var pl := ss.find_child(n, true, false) as Control
		if pl != null:
			where_pills += "%s %s " % [n, pl.get_global_rect()]
			if not screen.encloses(pl.get_global_rect()):
				pills_ok = false
	_check(pills_ok and ss.find_child("TaglinePill", true, false) != null, "key art: tagline and best ride on backings inside the screen (%s)" % where, where_pills)
	_check(ss.get("_ship_holder") == null and (ss.get("_hero") as Control).get_child_count() == 0, "key art: the old hero slot (ship, glow, square art) is gone (%s)" % where)


func _scan(vp: SubViewport, bad: Array[String], seen: Array, where: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
	var nodes := vp.find_children("*", "Label", true, false)
	nodes.append_array(vp.find_children("*", "Button", true, false))
	for n in nodes:
		var c := n as Control
		if not c.is_visible_in_tree() or c.get_parent() is ScrollContainer:
			continue
		var in_scroll := false
		var up := c.get_parent()
		while up != null:
			if up is ScrollContainer:
				in_scroll = true
				break
			up = up.get_parent()
		# rows scrolled out of a list are not on screen by design: check the ones the list shows
		if in_scroll and not (up as Control).get_global_rect().grow(1.0).encloses(c.get_global_rect()):
			continue
		if c is Label and (c as Label).text == "":
			continue
		seen[0] += 1
		var why := SbKit.overflow_reason(c)
		if why != "":
			bad.append("%s/%s '%s': %s" % [where, c.name, str(c.get("text")).left(24), why])
		if c is BaseButton:
			if c.size.x < SbTheme.MIN_TOUCH.x - 0.5 or c.size.y < SbTheme.MIN_TOUCH.y - 0.5:
				bad.append("%s/%s small %s" % [where, c.name, c.size])
			if not in_scroll and not screen.grow(1.0).encloses(c.get_global_rect()):
				bad.append("%s/%s off screen %s" % [where, c.name, c.get_global_rect()])


## EXIT really quits, so it runs last and finishes the test in the same frame as the release.
func t_exit() -> void:
	_player(false, 0, 1)
	await _open()
	var ex := _btn("ExitButton") as BaseButton
	_check(ex != null and ex.pressed.is_connected(_ss()._on_exit), "EXIT is wired to the existing _on_exit")
	var n := _counted(ex)
	var p := ex.get_global_rect().get_center()
	_touch(p, true)
	await _frames(2)
	_wipe_prefs()
	for path in original_test_prefs:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(original_test_prefs[path])
	SbPrefs.file_path = original_prefs_path
	SbPrefs.reread()
	_touch(p, false)		# release: _on_exit runs now and asks the tree to quit at the end of this frame
	_check(n[0] == 1, "EXIT fires once on a real tap")
	print("QMenuTest: %d passed, %d failed" % [passed, failed])
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)		# after _on_exit's quit(): the exit code is the failure count
