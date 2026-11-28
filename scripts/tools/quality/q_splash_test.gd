extends Node
## Launch card test (scenes/tools/QSplashTest.tscn, 28/11/2026): Boot.gd shows ONE card (the Skybreaker emblem where
## the engine's boot image is, the Shimonster mascot + wordmark under it) for 1.0 s or the load, then fades into the
## start screen. The animated title splash (SplashTitle.gd) is off and must never be built.
## Taps are REAL events through Input.parse_input_event (a finger touch; the engine also makes the emulated click).
## Boot runs as the real first scene, the start screen as the real next one.
## Own prefs file (user://q_splash_test_prefs.cfg). Run it under a private HOME (fresh or reused: both must pass).
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QSplashTest.tscn

const BOOT := "res://scenes/main/Boot.tscn"
const PREFS := "user://q_splash_test_prefs.cfg"
const BootScript := preload("res://scripts/Boot.gd")
## Canvas size, window pixels and safe insets of the three reference devices (same as QMenuTest / QMenuView).
const DEVICES := {
	"small 750x1334": [Vector2(816, 1451), Vector2(750, 1334), {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0}],
	"tall 1290x2796": [Vector2(816, 1769), Vector2(1290, 2796), {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0}],
	"tablet 2048x2732": [Vector2(1089, 1452), Vector2(2048, 2732), {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}],
}

var runner := false
var passed := 0
var failed := 0
var _starts := 0
var _titles := 0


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
	get_tree().node_added.connect(_on_node_added)
	for t in ["t_title_splash_off", "t_card_first_frame", "t_timing_and_handover", "t_music", "t_tap_skip",
			"t_reduce_motion", "t_no_clipping"]:
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	SbPrefs.set_reduce_motion(false)
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _on_node_added(n: Node) -> void:
	if n.name == "StartScreen" and n.get("art_rect") != null:
		_starts += 1
	var sc: Script = n.get_script() as Script
	if n.name == "SplashTitle" or (sc != null and sc.resource_path == BootScript.TITLE_SCRIPT_PATH):
		_titles += 1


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


## Opens Boot like a launch and waits for its first frame; returns Boot (or null).
func _open_boot() -> Node:
	_starts = 0
	get_tree().change_scene_to_file(BOOT)
	for i in 30:
		await get_tree().process_frame
		var b := get_tree().current_scene
		if b != null and b.name == "Boot" and float(b.get("_time")) >= 0.0:
			return b
	return null


## Waits until the start screen is current and the card is gone (or a timeout). Returns ms since `t0_ms`.
func _until_menu(t0_ms: int, timeout := 8.0) -> int:
	while Time.get_ticks_msec() - t0_ms < int(timeout * 1000.0):
		await get_tree().process_frame
		var cur := get_tree().current_scene
		if cur != null and cur.name == "StartScreen" and get_tree().root.get_node_or_null("LaunchCard") == null:
			return Time.get_ticks_msec() - t0_ms
	return -1


func _music_ok() -> bool:
	var am: Node = get_node_or_null("/root/AudioManager")
	var mp: AudioStreamPlayer = am.get("_music_player") as AudioStreamPlayer if am != null else null
	return mp != null and mp.playing and mp.stream == am.get("BG_MUSIC")


func _sting_playing() -> bool:
	for n in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		var p := n as AudioStreamPlayer
		if p.playing and p.stream != null and p.stream.resource_path.contains("splash_sting"):
			return true
	return false


# ---------------------------------------------------------------- tests

func t_title_splash_off() -> bool:
	_check(BootScript.TITLE_SPLASH_ON == false, "the animated title splash is switched off (Boot.TITLE_SPLASH_ON)")
	var sc := load(BootScript.TITLE_SCRIPT_PATH) as Script
	_check(sc != null and sc.can_instantiate(), "SplashTitle.gd is kept and still compiles (it can come back)")
	return true


func t_card_first_frame() -> bool:
	_titles = 0
	var b := await _open_boot()
	_check(b != null, "Boot mounts and draws its first frame")
	if b == null:
		return true
	var em := b.get("emblem") as TextureRect
	var ma := b.get("mascot") as TextureRect
	var wm := b.get("wordmark") as Label
	var cr := b.get("card_root") as Control
	_check(em != null and em.is_visible_in_tree() and em.texture != null and em.texture.resource_path.ends_with("gamelogo.png"),
		"first frame: the Skybreaker emblem is on the card")
	_check(ma != null and ma.is_visible_in_tree(), "first frame: the Shimonster mascot is on the card")
	_check(wm != null and wm.is_visible_in_tree() and wm.text == "SHIMONSTER", "first frame: the SHIMONSTER wordmark is on the card")
	_check(cr != null and is_equal_approx(cr.modulate.a, 1.0) and is_equal_approx(em.modulate.a, 1.0) and is_equal_approx(wm.modulate.a, 1.0),
		"first frame: both brands fully visible together (no fade-in, no second beat)")
	var names: Array = []
	for n in get_tree().root.find_children("*", "", true, false):
		names.append(str(n.name))
	_check(not names.has("Presents") and not names.has("Logo"), "no 'presents' beat and no second (loader) card")
	var em_y := em.position.y
	await _secs(0.6)
	_check(get_tree().current_scene == b and is_equal_approx(em.position.y, em_y), "0.6 s: still the same card, emblem not moved")
	var hint := b.get("_skip_hint") as Label
	var bar := b.get("_progress_bg") as Control
	_check(hint == null or not hint.visible, "before 1 s: no TAP TO SKIP hint")
	_check(bar == null or not bar.visible, "before 1.2 s: no progress bar")
	await _until_menu(Time.get_ticks_msec())
	_check(_titles == 0, "the title splash is never built", "%d" % _titles)
	return true


func t_timing_and_handover() -> bool:
	for run in 2:
		_titles = 0
		var b := await _open_boot()
		if b == null:
			_check(false, "Boot mounts (run %d)" % (run + 1))
			continue
		var t0 := Time.get_ticks_msec()
		var loaded_at := -1.0
		while BootScript.last_switched_at < 0.0 and Time.get_ticks_msec() - t0 < 8000:
			if loaded_at < 0.0 and ResourceLoader.load_threaded_get_status(BootScript.START_SCENE_PATH) == ResourceLoader.THREAD_LOAD_LOADED:
				loaded_at = float(Time.get_ticks_msec() - t0) / 1000.0
			await get_tree().process_frame
		var sw: float = BootScript.last_switched_at
		var want := maxf(BootScript.CARD_SECONDS, loaded_at)
		_check(sw >= BootScript.CARD_SECONDS - 0.001 and sw <= want + 0.06, "run %d: the card holds 1.0 s or the load, then opens the menu" % (run + 1),
			"switch at %.3f s, load done at %.3f s" % [sw, loaded_at])
		var gone := await _until_menu(t0)
		_check(gone > 0 and gone <= 1600, "run %d: first frame to start screen (card faded away) at most 1.6 s" % (run + 1), "%d ms" % gone)
		await _secs(0.5)
		_check(_starts == 1, "run %d: the start screen opens exactly once" % (run + 1), "%d" % _starts)
		_check(get_tree().root.get_node_or_null("LaunchCard") == null, "run %d: nothing of the card left in the tree" % (run + 1))
		_check(_titles == 0, "run %d: no title splash" % (run + 1))
	return true


func t_music() -> bool:
	var b := await _open_boot()
	await _secs(0.3)
	var am: Node = get_node_or_null("/root/AudioManager")
	var mp: AudioStreamPlayer = am.get("_music_player") as AudioStreamPlayer if am != null else null
	_check(mp == null or not mp.playing or mp.volume_db < -40.0, "under the card the menu music is held back")
	await _until_menu(Time.get_ticks_msec())
	_check(_music_ok(), "after the hand-over the menu music plays")
	_check(not _sting_playing(), "the splash sting never plays")
	return true


func t_tap_skip() -> bool:
	var b := await _open_boot()
	if b == null:
		_check(false, "Boot mounts for the tap test")
		return true
	# tap once the start screen is loaded and the card has been up 0.3 s (or as soon as both are true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
		if not is_instance_valid(b) or BootScript.last_switched_at >= 0.0:
			break
		if float(b.get("_time")) >= 0.3 and ResourceLoader.load_threaded_get_status(BootScript.START_SCENE_PATH) == ResourceLoader.THREAD_LOAD_LOADED:
			break
	var tap_at: float = float(b.get("_time")) if is_instance_valid(b) else -1.0
	if tap_at >= BootScript.CARD_SECONDS:
		print("INFO the start screen took longer than the card to load here; the tap check below is for a loaded scene")
	_tap()
	await _frames(2)
	_tap()		# a second tap right after: must not open anything twice
	var gone := await _until_menu(Time.get_ticks_msec())
	var sw: float = BootScript.last_switched_at
	_check(sw >= 0.0 and sw - tap_at <= 0.1, "a tap ends the hold at once when the load is done", "tap %.2f s, switch %.2f s" % [tap_at, sw])
	_check(tap_at >= BootScript.CARD_SECONDS or sw < BootScript.CARD_SECONDS, "a tap at %.2f s opens the menu before the 1.0 s hold ends" % tap_at)
	await _secs(0.4)
	_check(_starts == 1 and gone > 0, "tap + double tap: the start screen opens exactly once", "%d" % _starts)
	return true


func t_reduce_motion() -> bool:
	for rm in [false, true]:
		SbPrefs.set_reduce_motion(rm)
		var b := await _open_boot()
		var ma := b.get("mascot") as TextureRect if b != null else null
		var p0 := ma.position if ma != null else Vector2.ZERO
		var r0 := ma.rotation if ma != null else 0.0
		await _secs(0.4)
		var moved: bool = ma != null and is_instance_valid(ma) and (ma.position.distance_to(p0) > 0.01 or absf(ma.rotation - r0) > 0.0001)
		if rm:
			_check(ma != null and not moved, "reduce motion: the card is still (no float)")
		else:
			_check(moved, "motion on: the mascot floats gently")
		await _until_menu(Time.get_ticks_msec())
	SbPrefs.set_reduce_motion(false)
	return true


func t_no_clipping() -> bool:
	var bn: Node = BootScript.new()
	var font: Font = bn.call("_brand_font")
	bn.free()
	var stretch := int(ProjectSettings.get_setting("application/boot_splash/stretch_mode", 0))
	for dev: String in DEVICES:
		var d: Array = DEVICES[dev]
		var vs: Vector2 = d[0]
		var win: Vector2 = d[1]
		var ins: Dictionary = d[2]
		var word := int(clampf(vs.y * 0.032, 34.0, 60.0))
		var lay: Dictionary = BootScript.layout(Rect2(Vector2.ZERO, vs), win, ins, stretch, font, word)
		var safe := Rect2(float(ins.left) + SbTheme.SPACE_S, float(ins.top), vs.x - float(ins.left) - float(ins.right) - 2.0 * SbTheme.SPACE_S,
			vs.y - float(ins.top) - float(ins.bottom))
		for k in ["emblem_art", "mascot", "word", "bar", "hint"]:
			var r: Rect2 = lay[k]
			_check(safe.encloses(r) or (k == "hint" and r.position.y >= safe.position.y and r.end.y <= safe.end.y),
				"%s: %s inside the safe area" % [dev, k], "%s in %s" % [r, safe])
		var art: Rect2 = lay["emblem_art"]
		_check(not art.intersects(lay["mascot"]) and not art.intersects(lay["word"]) and not (lay["mascot"] as Rect2).intersects(lay["word"]),
			"%s: emblem, mascot and wordmark do not overlap" % dev)
		var engine := BootScript.engine_image_rect(Rect2(Vector2.ZERO, vs), win, Vector2(1024, 1024), stretch)
		if bool(lay["fitted"]):
			print("INFO %s: the engine's boot image (1024 px, stretch_mode %d) is wider than this screen; the card fits the emblem inside the margins (engine %s, card %s)" % [dev, stretch, engine, lay["emblem"]])
			_check((lay["emblem"] as Rect2).get_center().distance_to(engine.get_center()) < 1.0, "%s: fitted emblem keeps the engine image's centre" % dev)
		else:
			_check((lay["emblem"] as Rect2).is_equal_approx(engine), "%s: emblem exactly where the engine drew its boot image" % dev, str(engine))
		# the kit texts the card can show, in four languages
		for lang in ["en", "de", "he", "ja"]:
			Lang.apply(lang)
			var hint_w := SbTheme.body_font().get_string_size(tr("TAP TO SKIP"), HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x
			var load_w := SbTheme.body_font().get_string_size(tr("loading") + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x
			_check(hint_w <= safe.size.x and load_w <= safe.size.x, "%s %s: TAP TO SKIP and loading fit on one line" % [dev, lang],
				"%.0f / %.0f of %.0f" % [hint_w, load_w, safe.size.x])
	Lang.apply("en")
	return true
