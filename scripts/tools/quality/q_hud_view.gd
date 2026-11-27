extends Node
## Look capture of the in-play screens (quality pass 27/11, agent "hud"): HUD at sector start, the first-run
## guides, mid-fight popups and callouts, low hull, a boss sector banner, pause, death with lives left, the
## warp tally, the resume countdown, game over, victory and the co-op end card.
## Saves JPGs into docs/quality/after/hud/<size>[-<lang>]/.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QHudView.tscn -- --qv=small|tall|tablet [--lang=de] [--qv_out=/abs/dir]
## Never keeps the run save: savegame.dat / .bak are backed up and put back. Prefs go to their own file.

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const MAIN_SCENE := "res://scenes/main/Main.tscn"

var director := false
var size_name := "tall"
var lang_code := "en"
var out_dir := ""
var _backups: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		# Mount a copy on the root so it survives every scene change, then get out of the way.
		var d: Node = get_script().new()
		d.director = true
		d.name = "QHudViewDirector"
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qv="):
			size_name = a.trim_prefix("--qv=")
		elif a.begins_with("--lang="):
			lang_code = a.trim_prefix("--lang=")
		elif a.begins_with("--qv_out="):
			out_dir = a.trim_prefix("--qv_out=")
	if out_dir == "":
		var sub := size_name + ("" if lang_code == "en" else "-" + lang_code)
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/hud/" + sub)
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	_run.call_deferred()


func _run() -> void:
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SbPrefs.file_path = "user://q_hud_view_prefs.cfg"
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.reread()
	SbPrefs.set_tips_on(true)
	SbCoach.reset_session()
	await _setup_window()
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", lang_code)
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 1.0

	# --- sector 1, first run: HUD, guides, fight ---
	var m: Node = await _start(1, 3, 0)
	await _snap("01_hud_sector1_start")
	await _wait(1.4)
	await _snap("02_guide_drag_to_move")
	var p: Node2D = _player()
	if p != null:
		p.position += Vector2(120, -40)
		p._target_position = p.position
	await _wait(0.9)
	await _snap("03_guide_hold_to_fire")
	var mc: MobileControls = m._mobile_controls
	mc._set_weapon(0, true)
	await _wait(0.4)
	mc._set_weapon(0, false)
	SbCoach.dismiss_all()
	GameState.add_money(340)
	GameState.add_score(12450)
	_fight(m)
	await _wait(0.35)
	await _snap("04_hud_midfight_callout_popups")
	await _wait(1.6)
	_quiet_field(m)
	p = _player()
	if p != null:
		p.hp = int(round(float(p.max_hp) * 0.22))
		p.shield = 0.0
	await _wait(0.5)
	await _snap("05_low_hull")
	if p != null:
		p.hp = p.max_hp
		p.shield = float(p.max_shield)
	await _wait(0.2)
	m._open_pause()
	await _wait(0.5)
	await _snap("06_pause")
	m._close_pause()
	await _wait(0.3)
	m._on_player_died()
	await _wait(0.9)
	await _snap("07_death_lives_left")
	var old_id := m.get_instance_id()
	await _until(func() -> bool: return _main() != null and _main().get_instance_id() != old_id and _main().is_inside_tree(), 8.0)
	await _wait(0.5)

	# --- warp tally ---
	m = _main()
	_force_touch(m)
	_shield_ship()
	GameState.mission_money = 0
	GameState.add_money(265)
	m._begin_warp_transition()
	await _wait(0.85)
	await _snap("08_warp_tally")
	old_id = m.get_instance_id()
	await _until(func() -> bool: return _main() != null and _main().get_instance_id() != old_id and _main().is_inside_tree(), 8.0)
	await _wait(1.8)

	# --- boss sector banner + torpedo guide ---
	m = await _start(4, 3, 0)
	await _wait(0.5)
	await _snap("09_boss_sector_banner")
	await _wait(3.0)
	SbCoach.reset_session()
	SbPrefs.reset_seen()
	SbPrefs.set_value("hud_fired_once", true)
	SbPrefs.mark_seen("hud_move")
	_player().torpedo_count = 2
	for i in 7:
		var e := Node2D.new()
		e.add_to_group(&"enemies")
		e.position = Vector2(-300, -300)
		m.add_child(e)
	await _until(func() -> bool: return SbCoach.is_up(), 9.0)
	await _wait(0.4)
	await _snap("10_guide_torpedo")
	SbCoach.dismiss_all()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e.get_class() == "Node2D" and e.position == Vector2(-300, -300):
			e.queue_free()

	_quiet_field(m)
	# --- resume countdown ---
	m._begin_resume_countdown()
	await _wait(0.25)
	await _snap("11_countdown")
	await _until(func() -> bool: return not m._resume_countdown_active, 6.0)

	# --- game over ---
	GameState.lives = 1
	GameState.money = 420
	GameState.run_score = 18740
	GameState.high_score = 52310
	m._on_player_died()
	await _wait(0.9)
	await _snap("12_ship_destroyed_game_over")
	await _until(func() -> bool: return m._game_over_layer != null, 8.0)
	await _wait(1.3)
	await _snap("13_game_over")
	m._on_game_over_menu()
	await _wait(1.0)

	# --- game over with a new best (art pass: Kai happy) ---
	m = await _start(6, 1, 0)
	GameState.money = 380
	GameState.high_score = 52310
	GameState.run_score = 61480
	m._on_player_died()
	await _until(func() -> bool: return m._game_over_layer != null, 8.0)
	await _wait(1.3)
	await _snap("13b_game_over_new_best")
	m._on_game_over_menu()
	await _wait(1.0)

	# --- victory ---
	m = await _start(24, 3, 0)
	GameState.money = GameState.VETERAN_BONUS
	m._show_victory({"score": 346993, "best": true, "secs": 3014.0, "deaths": 2})
	await _wait(1.4)
	await _snap("14_victory")
	get_tree().paused = false

	# --- co-op end card (fake result, no network) ---
	m = await _start(7, 3, 0)
	var fake := Node.new()
	fake.set_meta("x", 1)
	fake.set_script(_FakeClient)
	add_child(fake)
	Net.client = fake
	Net.my_peer = 2
	GameState.run_score = 18250
	m._coop_end("RUN OVER")
	await _wait(1.4)
	await _snap("15_coop_end")
	Net.client = null
	Net.my_peer = 0

	get_tree().paused = false
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	print("QHUDVIEW done -> ", out_dir)
	get_tree().quit(0)


const _FakeClient := preload("res://scripts/tools/quality/q_hud_fake_client.gd")


func _start(level: int, lives: int, money: int) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = lives
	GameState.money = money
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	GameState.run_score = 0
	get_tree().change_scene_to_file(MAIN_SCENE)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree() and _main().get("_hud_root") != null, 6.0)
	var m := _main()
	_force_touch(m)
	await _frames(3)
	_shield_ship()
	return m


## No more enemies or shots: the rest of the scene is about cards and banners.
func _quiet_field(m: Node) -> void:
	if m != null and m._spawner != null:
		m._spawner.set_process(false)
	for g in [&"enemies", &"enemy_bullets", &"bosses"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()


## Nothing may kill the capture ship by accident (a reload would free Main under the script).
func _shield_ship() -> void:
	var p := _player()
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)


func _force_touch(m: Node) -> void:
	if m == null:
		return
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()


## A burst of kills on the world for the combo callout, coin and score popups.
func _fight(m: Node) -> void:
	var vs := get_viewport().get_visible_rect().size
	for i in 5:
		Juice.kill_feedback(Vector2(vs.x * (0.25 + 0.12 * i), vs.y * 0.22), 60.0, m, true)
		var sp: ScorePopup = ScorePopup.new()
		sp.amount = [10, 25, 60, 10, 40][i]
		sp.position = Vector2(vs.x * (0.22 + 0.14 * i), vs.y * 0.30)
		m.add_child(sp)
	var p := _player()
	if p != null:
		Juice.pickup_feedback(p, Pickup.Type.MONEY, 24, Color(1, 0.8, 0.3))


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _setup_window() -> void:
	var want: Vector2i = SIZES.get(size_name, SIZES["tall"])
	var win: Window = get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 3:
		win.size = want
		win.position = Vector2i(0, 0)
		await _frames(6)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			return
	push_warning("framebuffer never matched %s" % want)


func _snap(state: String) -> void:
	# A borderless resize can send a focus-out: Main then opens pause by itself.
	var m := _main()
	if m != null and m._pause_layer != null and not state.ends_with("pause"):
		m._close_pause()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QHUDVIEW_SNAP ", state, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not cond.call():
		await get_tree().process_frame
		t += get_process_delta_time()
