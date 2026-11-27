extends Node
## Title splash test (scenes/tools/QSplashTest.tscn, 27/11/2026). scripts/SplashTitle.gd + its hand-over in Boot.gd.
## Taps are REAL events through Input.parse_input_event (a finger touch; the engine also makes the emulated
## click). Boot runs as the real first scene, the start screen as the real next one.
## Own prefs file (user://q_splash_test_prefs.cfg). Run it under a private HOME.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QSplashTest.tscn

const BOOT := "res://scenes/main/Boot.tscn"
const PREFS := "user://q_splash_test_prefs.cfg"
const Splash := preload("res://scripts/SplashTitle.gd")

var runner := false
var passed := 0
var failed := 0
var _starts := 0


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QSplashTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbKit.motion_override = -1.0
	SbKit.fake_insets = null
	Online.name_asked = true
	GameState.last_run = {}
	get_tree().node_added.connect(func(n: Node) -> void:
		if n.name == "StartScreen" and n.get("art_rect") != null:
			_starts += 1)
	for t in ["t_lands_on_chord_fake_clock", "t_lands_on_chord_real_clock_hitch", "t_mode_rules", "t_daily_policy_real_launch",
			"t_taps_reach_menu_once", "t_reduce_motion_calm", "t_short_length"]:
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	Splash.test_now_usec = -1
	Splash.test_mode = ""
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what, ("  (" + detail + ")") if detail != "" else "")
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


# ---------------------------------------------------------------- helpers

func _wipe_prefs() -> void:
	for p in [PREFS, PREFS + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _tap(at: Vector2 = Vector2(400, 700)) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate() as InputEventScreenTouch
	u.pressed = false
	Input.parse_input_event(u)


func _splash() -> Node:
	return get_tree().root.get_node_or_null("SplashTitle")


## Anything of the splash still around: the node, or a sting player that still plays.
func _leftovers() -> String:
	var out: Array = []
	if _splash() != null:
		out.append("SplashTitle node")
	for n in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		var p := n as AudioStreamPlayer
		if p.stream == Splash.STING and (p.playing or p.is_inside_tree()):
			out.append("sting player " + str(p.get_path()))
	return ", ".join(out)


## Opens Boot like a launch; returns when the start screen is current and the splash is gone (or a timeout).
func _launch(tap_at: Array = [], publisher_tap := -1.0, timeout := 14.0) -> Dictionary:
	_starts = 0
	get_tree().change_scene_to_file(BOOT)
	await _frames(2)
	var t0 := Time.get_ticks_msec()
	var res := {"mode": "", "tap_ms": -1, "menu_ms": -1, "taps": 0}
	var pending: Array = tap_at.duplicate()
	var pub_tapped := publisher_tap < 0.0
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		await get_tree().process_frame
		var s := _splash()
		if not pub_tapped and s == null and float(Time.get_ticks_msec() - t0) / 1000.0 >= publisher_tap:
			pub_tapped = true
			_tap()
			res["tap_ms"] = Time.get_ticks_msec()
		if s != null:
			res["mode"] = str(s.get("mode"))
			res["taps"] = int(s.get("taps"))
			if not pending.is_empty() and float(s.get("_t")) >= float(pending[0]):
				pending.pop_front()
				_tap()
				if int(res["tap_ms"]) < 0:
					res["tap_ms"] = Time.get_ticks_msec()
				await _frames(3)
				_tap()		# a second tap right after: must not open anything twice
		var cur := get_tree().current_scene
		if cur != null and cur.name == "StartScreen":
			if int(res["menu_ms"]) < 0 and (s == null or float(s.get("_menu_seen_at")) >= 0.0):
				res["menu_ms"] = Time.get_ticks_msec()
			if s == null:
				break
	await _secs(1.0)
	res["starts"] = _starts
	res["leftovers"] = _leftovers()
	res["scene"] = str(get_tree().current_scene.name) if get_tree().current_scene != null else ""
	return res


## Drives a lone splash on the test clock at `fps`; an optional hitch of `hitch` seconds at `hitch_at`.
func _drive(mode: String, fps: float, hitch_at := -1.0, hitch := 0.0) -> Node:
	Splash.test_mode = mode
	Splash.test_now_usec = 0
	var s: Node = Splash.new()
	get_tree().root.add_child(s)
	var now := 0.0
	var hitched := false
	while now < float(Splash.LENGTH[mode]) + 0.2:
		await get_tree().process_frame
		var step := 1.0 / fps
		if hitch_at >= 0.0 and not hitched and now >= hitch_at:
			hitched = true
			step = hitch
		now += step
		Splash.test_now_usec = int(round(now * 1e6))
	return s


func _drop(s: Node) -> void:
	if is_instance_valid(s):
		s.queue_free()
	await _frames(2)
	Splash.test_now_usec = -1
	Splash.test_mode = ""


# ---------------------------------------------------------------- tests

func t_lands_on_chord_fake_clock() -> bool:
	for fps in [30.0, 60.0, 120.0]:
		var s := await _drive("full", fps)
		var land: float = s.get("landed_at")
		var late := land - Splash.CHORD_SEC
		_check(late >= 0.0 and late <= 1.0 / fps + 1e-6, "title lands within one frame of the chord at %d fps" % int(fps),
			"landed at %.4f s, chord %.2f s, frame %.4f s" % [land, Splash.CHORD_SEC, 1.0 / fps])
		var times: PackedFloat64Array = s.get("frame_times")
		var first_after := -1.0
		for x in times:
			if x >= Splash.CHORD_SEC:
				first_after = x
				break
		_check(is_equal_approx(first_after, land), "%d fps: the landing frame is the first frame at or after the chord" % int(fps))
		await _drop(s)
	# a 300 ms hitch just before the chord: the next frame already shows the title landed, at its true time
	var h := await _drive("full", 60.0, 2.85, 0.3)
	var hl: float = h.get("landed_at")
	_check(hl >= Splash.CHORD_SEC and hl <= 2.85 + 0.3 + 1.0 / 60.0 + 1e-6, "300 ms hitch: title landed on the first frame after it",
		"landed at %.3f s" % hl)
	var ft: PackedFloat64Array = h.get("frame_times")
	var jump := 0.0
	for i in range(1, ft.size()):
		jump = maxf(jump, ft[i] - ft[i - 1])
	_check(absf(jump - 0.3) < 0.02, "300 ms hitch: the clock jumps with it (no slow catch-up, no drift)", "largest step %.3f s" % jump)
	# every mode lands on its own chord time
	for m in ["short", "calm"]:
		var s2 := await _drive(m, 60.0)
		var l2: float = s2.get("landed_at")
		var want: float = Splash.CHORD_SEC - float(Splash.STING_FROM[m])
		_check(l2 - want >= 0.0 and l2 - want <= 1.0 / 60.0 + 1e-6, "%s: title lands on the chord (%.2f s)" % [m, want], "at %.4f" % l2)
		await _drop(s2)
	await _drop(h)
	return true


func t_lands_on_chord_real_clock_hitch() -> bool:
	Splash.test_mode = "full"
	Splash.test_now_usec = -1
	var s: Node = Splash.new()
	get_tree().root.add_child(s)
	var start_usec := -1
	var hitched := false
	var pos_err := -1.0
	while is_instance_valid(s) and not bool(s.get("is_done")):
		await get_tree().process_frame
		if start_usec < 0 and int(s.get("_start_usec")) >= 0:
			start_usec = int(s.get("_start_usec"))
		var t: float = s.get("_t")
		# sound vs picture, read in the same instant as this frame's clock (before the stall below)
		var pl := s.get_node_or_null("Sting") as AudioStreamPlayer
		if pl != null and pl.playing and t > 1.0 and t < 4.0 and pl.get_playback_position() > 0.0:
			var now_t := float(Time.get_ticks_usec() - start_usec) / 1e6
			pos_err = maxf(pos_err, absf(pl.get_playback_position() + AudioServer.get_time_since_last_mix() - now_t))
		if not hitched and t >= 2.8:
			hitched = true
			OS.delay_msec(300)		# a real 300 ms stall of the main thread
	var land: float = s.get("landed_at")
	_check(land >= Splash.CHORD_SEC and land - Splash.CHORD_SEC <= 0.3 + 0.05, "real clock + real 300 ms stall: title lands on the first frame after the chord",
		"landed at %.3f s" % land)
	var driver := AudioServer.get_driver_name()
	if pos_err >= 0.0 and driver != "Dummy":
		_check(pos_err < 0.035, "real clock + %s audio: sting playback position follows the picture clock" % driver, "worst %.3f s" % pos_err)
	else:
		print("INFO audio driver %s does not play in real time: the sound lock is checked in a windowed run" % driver)
	_check(bool(s.get("is_done")), "real clock: the splash reaches its end frame")
	await _drop(s)
	return true


func t_mode_rules() -> bool:
	_wipe_prefs()
	SbPrefs.reread()
	_check(Splash.pick_mode("2026-11-27") == "full", "first launch ever: full")
	SbPrefs.set_value(Splash.PREF_DAY, "2026-11-27")
	_check(Splash.pick_mode("2026-11-27") == "short", "again the same day: short")
	_check(Splash.pick_mode("2026-11-28") == "full", "next day: full again")
	SbPrefs.set_reduce_motion(true)
	_check(Splash.pick_mode("2026-11-28") == "calm", "reduce motion: calm, whatever the day")
	SbPrefs.set_reduce_motion(false)
	_wipe_prefs()
	SbPrefs.reread()
	return true


func t_daily_policy_real_launch() -> bool:
	_wipe_prefs()
	SbPrefs.reread()
	var a := await _launch([0.4])
	_check(str(a["mode"]) == "full", "cold launch, first of the day: full splash", str(a["mode"]))
	var b := await _launch([0.4])
	_check(str(b["mode"]) == "short", "second launch the same day: short splash", str(b["mode"]))
	SbPrefs.set_value(Splash.PREF_DAY, "2001-01-01")
	var c := await _launch([0.4])
	_check(str(c["mode"]) == "full", "first launch of a new day: full again", str(c["mode"]))
	return true


func t_taps_reach_menu_once() -> bool:
	# a tap on the publisher splash, then taps at four different times of the full splash
	var plans := [
		{"name": "publisher beat (0.5 s into Boot)", "pub": 0.5, "at": []},
		{"name": "splash 0.30 s (climb)", "pub": -1.0, "at": [0.3]},
		{"name": "splash 1.60 s (hits)", "pub": -1.0, "at": [1.6]},
		{"name": "splash 3.05 s (title landing)", "pub": -1.0, "at": [3.05]},
		{"name": "splash 5.35 s (end of settle)", "pub": -1.0, "at": [5.35]},
	]
	for plan: Dictionary in plans:
		SbPrefs.set_value(Splash.PREF_DAY, "")
		var r := await _launch(plan["at"], float(plan["pub"]))
		_check(int(r["starts"]) == 1, "tap at %s: the start screen opens exactly once" % plan["name"], "%d start screens" % int(r["starts"]))
		_check(str(r["scene"]) == "StartScreen", "tap at %s: ends on the start screen" % plan["name"])
		_check(str(r["leftovers"]) == "", "tap at %s: nothing of the splash left in the tree or playing" % plan["name"], str(r["leftovers"]))
		if (plan["at"] as Array).size() > 0:
			var wait_ms := int(r["menu_ms"]) - int(r["tap_ms"])
			_check(int(r["menu_ms"]) > 0 and wait_ms <= 1200, "tap at %s: the menu takes taps soon after (quick settle)" % plan["name"],
				"%d ms after the tap" % wait_ms)
			_check(int(r["taps"]) <= 1, "tap at %s: a double tap counts once" % plan["name"], "%d" % int(r["taps"]))
	# the menu music is back after the hand-over, the sting is not
	var am: Node = get_node_or_null("/root/AudioManager")
	var mp: AudioStreamPlayer = am.get("_music_player") as AudioStreamPlayer if am != null else null
	_check(mp != null and mp.playing and mp.stream == am.get("BG_MUSIC"), "after the hand-over the menu music plays")
	return true


func t_reduce_motion_calm() -> bool:
	SbPrefs.set_reduce_motion(true)
	var r := await _launch([])
	_check(str(r["mode"]) == "calm", "reduce motion: the calm version plays", str(r["mode"]))
	_check(int(r["starts"]) == 1 and str(r["leftovers"]) == "", "reduce motion: start screen once, nothing left")
	SbPrefs.set_reduce_motion(false)
	Splash.test_mode = "calm"
	Splash.test_now_usec = 0
	var s: Node = Splash.new()
	get_tree().root.add_child(s)
	await _frames(2)
	Splash.test_now_usec = 400000
	await _frames(2)
	var title_y: float = (s.get("_logo_rect") as Rect2).position.y
	_check(float(s.call("length_sec")) <= 1.05 and float(s.call("length_sec")) >= 0.9, "calm version is about 1 s")
	_check(absf(title_y - (s.call("_estimate_logo", (s.get("_view") as Control).size) as Rect2).position.y) < 0.5,
		"calm version: the title does not move (no fall, no bounce)")
	await _drop(s)
	return true


func t_short_length() -> bool:
	SbPrefs.set_value(Splash.PREF_DAY, Time.get_date_string_from_system())
	var r := await _launch([])
	_check(str(r["mode"]) == "short", "same-day launch plays the short version")
	var s := await _drive("short", 60.0)
	var len: float = s.call("length_sec")
	_check(len >= 1.3 and len <= 1.7, "short version is about 1.5 s", "%.2f s" % len)
	await _drop(s)
	return true
