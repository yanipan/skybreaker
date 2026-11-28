extends Node
## Look capture for the final fix round (28/11/2026): the first-run controls guide (both control sides), the wheel with gun names and levels, a busy fight (pickups with tags, no COIN tag, a combo word,
## the torpedo guide), the coin counter ticking, a boss over LIVES / SHIELD and over SCORE (dark backing,
## score in one place), the boss name card over pickups, the game over card and the RUN OVER card with the
## saved number, SETTINGS with the HOW TO PLAY row, the shop with its guide.
## Run (needs a window): godot --path . res://scenes/tools/quality/QFinalView.tscn -- --qv=small|tall|tablet [--lang=de] [--qv_out=/abs/dir]
## The run save and settings are backed up and put back; prefs go to their own file.

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const MAIN_SCENE := "res://scenes/main/Main.tscn"
const START_SCENE := "res://scenes/main/StartScreen.tscn"

var director := false
var size_name := "tall"
var lang_code := "en"
var out_dir := ""
var _backups: Dictionary = {}


class FakeHost extends Node:
	func start_challenge(_code: String, _target: int, _who: String, _msg: Label) -> void:
		pass


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		d.name = "QFinalViewDirector"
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
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/final/after/" + sub)
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	_run.call_deferred()


func _run() -> void:
	for f in ["user://savegame.dat", "user://savegame.bak", "user://settings.cfg"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SaveSystem.begin_coop_hold()
	SbPrefs.file_path = "user://q_final_view_prefs.cfg"
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.reread()
	SbPrefs.set_tips_on(true)
	SbCoach.reset_session()
	Online.name_asked = true
	await _setup_window()
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", lang_code)
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 1.0
	var vs := get_viewport().get_visible_rect().size

	# --- 01 / 02 the first-run controls guide (new player), and over SETTINGS ---
	SbPrefs.reset_seen()
	get_tree().change_scene_to_file(START_SCENE)
	await _wait(1.0)
	var g := ControlsGuide.open(get_tree().current_scene)
	await _wait(1.0)
	await _snap("01_controls_guide")
	g.close()
	await _wait(0.3)
	GameState.controls_side = 1
	g = ControlsGuide.open(get_tree().current_scene)
	await _wait(1.0)
	await _snap("02_controls_guide_controls_right")
	g.close()
	GameState.controls_side = 0
	await _wait(0.3)
	var m: Node = await _start(1, 3, 0)
	var p := _player()
	# --- 03 the wheel with names and levels, beam lit ---
	p.weapon_levels = {0: 12, 1: 6, 2: 4}
	var mc: MobileControls = m._mobile_controls
	var wc: Vector2 = mc._pad.get_global_rect().get_center() + MobileFireWheel.slot_dir(1, mc._pad.right_side) * mc._pad.radius * 0.6
	_touch(1, wc, true)
	await _wait(0.5)
	await _snap("03_wheel_names_beam_held")
	_touch(1, wc, false)
	await _wait(0.3)

	# --- 04 busy fight: pickups (no COIN tag), a combo word, the torpedo guide ---
	SbPrefs.set_value("hud_fired_once", true)
	SbPrefs.mark_seen("hud_move")
	p.position = Vector2(vs.x * 0.5, vs.y * 0.78)
	p._target_position = p.position
	var kinds := [Pickup.Type.POWER_PHASER, Pickup.Type.MONEY, Pickup.Type.POWER_BEAM, Pickup.Type.HEALTH_MEDIUM,
		Pickup.Type.TORPEDO, Pickup.Type.MONEY, Pickup.Type.MONEY]
	for i in kinds.size():
		var pk: Pickup = load("res://scripts/Pickup.gd").new()
		pk.type = kinds[i]
		pk.money_value = 25
		pk.fall_speed = 0.0
		pk.position = Vector2(vs.x * (0.18 + 0.32 * (i % 3)), vs.y * (0.36 + 0.10 * (i / 3)))
		m.add_child(pk)
	p.torpedo_count = 2
	m._guide_play_secs = 20.0
	_dummy_enemies(m, 7)
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_torpedo", 6.0)
	Juice.callout(m, Vector2(vs.x * 0.5, vs.y * 0.30), Juice.combo_text(8), Color(1.0, 0.85, 0.3), SbTheme.BUTTON, 1.4)
	await _wait(0.5)
	await _snap("04_busy_fight_layers")
	SbCoach.dismiss_all()
	_clear_dummies()

	# --- 05 a coin taken: the counter ticks ---
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		pk.queue_free()
	await _frames(2)
	var coin: Pickup = load("res://scripts/Pickup.gd").new()
	coin.type = Pickup.Type.MONEY
	coin.money_value = 12
	coin.position = p.position
	m.add_child(coin)
	await _frames(1)
	p._consume_pickup(coin)
	await _wait(0.08)
	await _snap("05_coin_counter_tick")

	# --- 06 / 07 boss over LIVES / SHIELD and over SCORE: backing, one score place ---
	m = await _start(4, 3, 4250)
	GameState.run_score = 1240
	GameState.high_score = 5300
	m._snap_hud()
	var b: Boss = Boss.new()
	b.type = Boss.Type.BOSS2
	b.position = Vector2(vs.x * 0.5, -150)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	await _until(func() -> bool: return b._entry_done, 8.0)
	await _wait(2.5)
	_quiet_field(m)
	b.position = Vector2(vs.x * 0.26, 170.0)
	b.set_process(false)
	b.set_physics_process(false)
	await _wait(0.9)
	await _snap("06_boss_over_lives_shield")
	b.position = Vector2(vs.x * 0.74, 170.0)
	await _wait(0.9)
	await _snap("07_boss_over_score")
	# --- 08 boss name card over pickups: tags wait ---
	b.position = Vector2(vs.x * 0.5, 170.0)
	for i in 4:
		var pk2: Pickup = load("res://scripts/Pickup.gd").new()
		pk2.type = [Pickup.Type.POWER_BEAM, Pickup.Type.HEALTH_SMALL][i % 2]
		pk2.fall_speed = 0.0
		pk2.position = Vector2(vs.x * (0.25 + 0.17 * i), vs.y * 0.42)
		m.add_child(pk2)
	SbPrefs.set_value(Pickup.PREF_COLLECTS + "power1", null)
	SbPrefs.set_value(Pickup.PREF_COLLECTS + "repair", null)
	m._feel_boss_name_card(tr(String(b.boss_name)), b)
	await _wait(0.5)
	await _snap("08_boss_name_over_pickups")
	get_tree().paused = false

	# --- 09 game over card and 10 RUN OVER card: the saved number ---
	m = await _start(3, 1, 400)
	GameState.high_score = 50000
	GameState.run_score = 84251
	GameState.run_token = ""
	Online.finish_run(false)
	GameState.run_score += 2
	GameState.commit_high_score()
	m._go_sector = 3
	m._show_game_over()
	await _wait(1.6)
	await _snap("09_game_over_card")
	var lr: Dictionary = GameState.last_run.duplicate()
	get_tree().paused = false
	get_tree().unload_current_scene()
	await _wait(0.3)
	var host := FakeHost.new()
	get_tree().root.add_child(host)
	var ui: Node = load("res://scripts/OnlineUI.gd").new()
	ui.set("host", host)
	get_tree().root.add_child(ui)
	GameState.last_run = lr
	ui.call("open_last_run")
	await _wait(1.3)
	await _snap("10_run_over_card")
	ui.call("close")
	ui.queue_free()
	host.queue_free()
	GameState.last_run = {}
	await _wait(0.3)

	# --- 11 SETTINGS with the HOW TO PLAY row ---
	get_tree().change_scene_to_file(START_SCENE)
	await _wait(1.0)
	var ss := get_tree().current_scene
	ss.call("_open_settings")
	await _wait(0.9)
	await _snap("11_settings_how_to_play")

	# --- 12 the shop with its guide ---
	SbCoach.reset_session()
	m = await _start(2, 3, 18450)
	var p2 := _player()
	p2.weapon_levels = {0: 3, 1: 2, 2: 1}
	p2.hp = int(p2.max_hp * 0.5)
	var shop: StarbaseShop = load("res://scripts/StarbaseShop.gd").new()
	shop.player_ref = p2
	m.add_child(shop)
	await _until(func() -> bool: return SbCoach.is_up(), 3.0)
	await _wait(0.6)
	await _snap("12_shop_guide")
	SbCoach.dismiss_all()
	get_tree().paused = false

	SaveSystem.end_coop_hold()
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	print("QFINALVIEW done -> ", out_dir)
	get_tree().quit(0)


func _pt(canvas: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * canvas


func _touch(idx: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _pt(at)
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _drag(idx: int, at: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = _pt(at)
	e.relative = rel
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _dummy_enemies(m: Node, n: int) -> void:
	var vs := get_viewport().get_visible_rect().size
	for i in n:
		var e := Node2D.new()
		e.name = "DummyEnemy%d" % i
		e.add_to_group(&"enemies")
		e.position = Vector2(vs.x * (0.2 + 0.1 * i), vs.y * 0.2)
		m.add_child(e)


func _clear_dummies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e.get_class() == "Node2D" and str(e.name).begins_with("DummyEnemy"):
			e.queue_free()


func _start(level: int, lives: int, money: int) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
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
	GameState.high_score = 0
	get_tree().change_scene_to_file(MAIN_SCENE)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree() and _main().get("_hud_root") != null, 6.0)
	var m := _main()
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	if m._spawner != null:
		m._spawner.set_process(false)
	await _frames(3)
	var p := _player()
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
	return m


func _quiet_field(m: Node) -> void:
	if m != null and m._spawner != null:
		m._spawner.set_process(false)
	for g in [&"enemies", &"enemy_bullets"]:
		for n in get_tree().get_nodes_in_group(g):
			if not (n is BossPart) and not (n is Boss):
				n.queue_free()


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
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QFINALVIEW_SNAP ", state, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not cond.call():
		await get_tree().process_frame
		t += maxf(get_process_delta_time(), 0.001)
