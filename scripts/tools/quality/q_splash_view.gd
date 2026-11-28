extends Node
## Look check, movie and launch timer for the title splash (scripts/SplashTitle.gd, docs/SPLASH.md).
## Windowed, borderless at the exact device size. Run it under a private HOME (it writes ui prefs).
##   Frames:  Godot --path . res://scenes/tools/quality/QSplashView.tscn -- --qsize=tall --qout=/abs/dir [--qmode=full|short|calm]
##            one JPG per beat (the splash on a test clock), then the real hand-over to the start screen.
##   Movie:   Godot --path . --write-movie /abs/x.avi --fixed-fps 60 res://scenes/tools/quality/QSplashView.tscn -- --qsize=small --qmovie
##            the real launch: Boot, publisher, full splash, hand-over, 1 s of menu. The splash clock follows
##            movie time (frames / 60) so picture and sound stay locked in the file.
##   Launch:  Godot --path . res://scenes/tools/quality/QSplashView.tscn -- --qlaunch=full|short|tap|plain
##            opens Boot like a launch; prints QSPLASHLAUNCH {json} when the menu takes taps.
## (Never pass an arg starting with --shots= or --beats=: those wake ShotDirector.)

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const START := "res://scenes/main/StartScreen.tscn"
const BOOT := "res://scenes/main/Boot.tscn"
const SplashTitleScript := preload("res://scripts/SplashTitle.gd")
## Beats to capture per mode: [screen time, label].
const BEATS := {
	"full": [[0.15, "fade in"], [0.55, "climb, dusk"], [0.9, "into the deck"], [1.1, "in the cloud"], [1.3, "break out"],
		[1.5, "HIT 1 raider L"], [2.0, "HIT 2 raider R"], [2.5, "HIT 3 scout"], [2.85, "title falling"],
		[3.0, "CHORD title lands"], [3.08, "squash + cracks"], [3.35, "bounce"], [3.8, "afterglow"],
		[4.0, "KAI bip-bip"], [4.3, "Kai, radio"], [4.85, "settle into art"], [5.5, "end frame"]],
	"short": [[0.15, "fade in"], [0.4, "title falling"], [0.55, "CHORD title lands"], [0.7, "bounce"], [1.5, "end frame"]],
	"calm": [[0.1, "fade in"], [0.25, "CHORD title"], [0.5, "title in"], [1.0, "end frame"]],
}

var runner := false
var size_name := "tall"
var out_dir := ""
var mode := "full"
var movie := false
var launch := ""
var card_strip := false
var want := Vector2i(1290, 2796)
var _n := 0
var _t0_usec := 0


func _ready() -> void:
	if not runner:
		var r: Node = (get_script() as GDScript).new()
		r.set("runner", true)
		r.name = "QSplashViewRunner"
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qsize="):
			size_name = a.trim_prefix("--qsize=")
		elif a.begins_with("--qout="):
			out_dir = a.trim_prefix("--qout=")
		elif a.begins_with("--qmode="):
			mode = a.trim_prefix("--qmode=")
		elif a.begins_with("--qbest="):
			GameState.high_score = int(a.trim_prefix("--qbest="))
		elif a == "--qmovie":
			movie = true
		elif a == "--qcard":
			card_strip = true
		elif a.begins_with("--lang="):
			Lang.apply(a.trim_prefix("--lang="))
		elif a.begins_with("--qlaunch="):
			launch = a.trim_prefix("--qlaunch=")
	want = SIZES.get(size_name, want)
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
	if launch != "":
		await _launch()
		return
	await _size_window()
	SbKit.fake_insets = INSETS[size_name]
	SbPrefs.file_path = "user://q_splash_view_prefs.cfg"
	SbPrefs.reread()
	Online.name_asked = true
	GameState.last_run = {}
	if movie:
		await _movie()
		return
	if card_strip:
		await _card_strip()
		print("QSPLASHVIEW DONE %d frames" % _n)
		get_tree().quit(0)
		return
	await _frames_for(mode)
	print("QSPLASHVIEW DONE %d frames" % _n)
	get_tree().quit(0)


func _size_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var win := get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for i in 3:
		win.size = want
		win.position = Vector2i.ZERO
		await _frames(6)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			break


## Beat frames on the test clock, then the real hand-over to the start screen.
func _frames_for(m: String) -> void:
	get_tree().change_scene_to_file(BOOT)
	await _frames(2)
	# Boot only as the dark background under the splash: no publisher, no switch of its own.
	var boot := get_tree().current_scene
	boot.set_process(false)
	boot.set_process_input(false)
	for k in ["_splash_root", "_loader_root"]:
		var n: Node2D = boot.get(k) as Node2D
		if n != null:
			n.visible = false
	var hint := boot.get_node_or_null("SkipHint") as CanvasItem
	if hint != null:
		hint.visible = false
	SplashTitleScript.test_mode = m
	SplashTitleScript.test_now_usec = 0
	var s: Node = SplashTitleScript.new()
	get_tree().root.add_child(s)
	await _frames(2)
	for beat in BEATS[m]:
		SplashTitleScript.test_now_usec = int(float(beat[0]) * 1e6)
		await _frames(2)
		await snap("%s_%.2fs_%s" % [m, float(beat[0]), str(beat[1]).replace(" ", "-")])
	# the real hand-over: the start screen opens under the end frame
	SplashTitleScript.test_now_usec = int(float(SplashTitleScript.LENGTH[m]) * 1e6) + 10000
	await _frames(2)
	get_tree().change_scene_to_file(START)
	var base := SplashTitleScript.test_now_usec
	var step := 0
	while is_instance_valid(s) and s.get("_hand_at") < 0.0 and step < 120:
		step += 1
		SplashTitleScript.test_now_usec = base + step * 16667
		await _frames(1)
	var h0 := SplashTitleScript.test_now_usec
	if is_instance_valid(s):
		print("QSPLASHVIEW LOGO estimate %s real %s | art estimate %s real %s" % [s.get("_hand_from_logo"), s.get("_hand_to_logo"),
			s.get("_hand_from_art"), s.get("_hand_to_art")])
	await snap("%s_handover-0.00s" % m)
	for dt in [0.2, 0.3]:
		SplashTitleScript.test_now_usec = h0 + int(dt * 1e6)
		await _frames(2)
		await snap("%s_handover-%.2fs" % [m, dt])
	SplashTitleScript.test_now_usec = h0 + 1000000
	await _frames(3)
	await _secs(0.6)
	await snap("%s_start-screen" % m)
	SplashTitleScript.test_now_usec = -1
	SplashTitleScript.test_mode = ""


## The launch card (Boot.gd, 28/11): a real launch, one frame every 0.1 s from Boot's first frame to 1.8 s.
func _card_strip() -> void:
	get_tree().change_scene_to_file(BOOT)
	var t0 := -1
	while t0 < 0:
		await get_tree().process_frame
		var b := get_tree().current_scene
		if b != null and b.name == "Boot" and float(b.get("_time")) >= 0.0:
			t0 = Time.get_ticks_usec()
	var step := 0
	while step <= 18:
		await get_tree().process_frame
		var t := float(Time.get_ticks_usec() - t0) / 1e6
		if t + 0.008 < float(step) * 0.1:
			continue
		var cur := get_tree().current_scene
		var what := "card"
		if cur != null and cur.name == "StartScreen":
			what = "menu, card fading" if get_tree().root.get_node_or_null("LaunchCard") != null else "start screen"
		await snap("card_%.2fs_%s" % [t, what.replace(" ", "-").replace(",", "")])
		step += 1


## The real launch for the movie: the splash clock is the movie clock.
func _movie() -> void:
	SbPrefs.set_value(SplashTitleScript.PREF_DAY, "")
	SplashTitleScript.test_now_usec = 0
	_t0_usec = 0
	get_tree().change_scene_to_file(BOOT)
	var frame := 0
	var after := -1
	while frame < 60 * 14:
		frame += 1
		SplashTitleScript.test_now_usec = int(float(frame) * 1e6 / 60.0)
		await get_tree().process_frame
		var cur := get_tree().current_scene
		if after < 0 and cur != null and cur.name == "StartScreen" and get_tree().root.get_node_or_null("SplashTitle") == null:
			after = frame
		if after >= 0 and frame - after >= 75:
			break
	print("QSPLASHVIEW MOVIE %d frames" % frame)
	SplashTitleScript.test_now_usec = -1
	get_tree().quit(0)


## A launch as the player has it: prints when the start screen takes taps (QSPLASHLAUNCH).
func _launch() -> void:
	SbPrefs.reread()
	Online.name_asked = true
	var today := Time.get_date_string_from_system()
	match launch:
		"short":
			SbPrefs.set_value(SplashTitleScript.PREF_DAY, today)
		_:
			SbPrefs.set_value(SplashTitleScript.PREF_DAY, "")
	var boot_unix := 0.0
	get_tree().change_scene_to_file(BOOT)
	await RenderingServer.frame_post_draw
	boot_unix = Time.get_unix_time_from_system()
	var tapped := false
	var splash_seen := false
	var t_limit := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < t_limit:
		await get_tree().process_frame
		var s: Node = get_tree().root.get_node_or_null("SplashTitle")
		if s != null:
			splash_seen = true
			if launch == "tap" and not tapped and float(s.get("_t")) >= 0.4:
				tapped = true
				_tap(Vector2(get_viewport().get_visible_rect().size) * 0.5)
		var cur := get_tree().current_scene
		var takes_taps: bool = s == null or float(s.get("_menu_seen_at")) >= 0.0
		if cur != null and cur.name == "StartScreen" and takes_taps and cur.find_child("NewGameButton", true, false) != null:
			await RenderingServer.frame_post_draw
			print("QSPLASHLAUNCH ", JSON.stringify({"kind": launch, "boot_drawn_unix": boot_unix,
				"interactive_unix": Time.get_unix_time_from_system(), "ticks_ms": Time.get_ticks_msec(),
				"splash_mode": SplashTitleScript.pick_mode() if s == null else str(s.get("mode")), "splash_seen": splash_seen}))
			get_tree().quit(0)
			return
	print("QSPLASHLAUNCH ", JSON.stringify({"kind": launch, "error": "timeout"}))
	get_tree().quit(1)


func snap(state: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_n += 1
	var f := out_dir.path_join("%02d_%s.jpg" % [_n, state])
	img.save_jpg(f, 0.9)
	print("QSPLASHVIEW_SNAP %s %s" % [f.get_file(), img.get_size()])


func _tap(at: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_final_transform() * at
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate() as InputEventScreenTouch
	u.pressed = false
	Input.parse_input_event(u)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
