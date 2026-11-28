extends Node
## Look capture for display round 2 (28/11/2026): pickups in flight with their word tags, score popups vs coin
## popups, the fire wheel's weapon names and the ship's weapon badge, the fire guide (first show and its return
## with the ring), one guide at a time, the score block under a boss, the starbase, the run-over panel after an
## offline run, the leaderboard far down, and the cutscene SKIP. Every state is reached through ordinary play
## (time passing, the touch layer, real pickups), so the same script captures the BEFORE frames on the old code.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QClarity2View.tscn -- --qv=small|tall|tablet [--lang=he] [--qv_out=/abs/dir]
## The run save is backed up and put back; prefs go to their own file.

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


class FakeHost extends Node:
	func start_challenge(_code: String, _target: int, _who: String, _msg: Label) -> void:
		pass


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		d.name = "QClarity2ViewDirector"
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
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/clarity2/after/" + sub)
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	_run.call_deferred()


func _fresh_prefs() -> void:
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.reread()
	SbPrefs.set_tips_on(true)
	SbCoach.reset_session()


func _run() -> void:
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SbPrefs.file_path = "user://q_clarity2_view_prefs.cfg"
	_fresh_prefs()
	Online.name_asked = true
	await _setup_window()
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", lang_code)
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 1.0
	var vs := get_viewport().get_visible_rect().size

	# --- 01 cutscene: the intro's first beat with its SKIP ---
	var cs: Cutscene = load("res://scripts/Cutscene.gd").new()
	get_tree().root.add_child(cs)
	cs.play(CutsceneData.beats_for(CutsceneData.ALL_KEYS[0]))
	cs._advance_timer = -999.0
	await _wait(1.6)
	await _snap("01_cutscene_skip")
	cs.queue_free()
	AudioManager.end_cutscene_music()
	get_tree().paused = false
	await _frames(2)

	# --- 02 / 03 first run, sector 1: DRAG TO MOVE, then HOLD HERE TO FIRE with enemies on screen ---
	var m: Node = await _start(1, 3, 0)
	var p := _player()
	var mc: MobileControls = m._mobile_controls
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_move", 4.0)
	await _wait(0.5)
	await _snap("02_guide_drag_to_move")
	if SbCoach.current() != null:
		SbCoach.current().close("action")
	_dummy_enemies(m, 3)
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", 4.0)
	await _wait(0.6)
	await _snap("03_guide_hold_to_fire")
	# --- 04 still not firing, enemies on screen: the guide's return (with the ring on the new code) ---
	await _wait(12.0)
	await _snap("04_fire_guide_after_12s_no_fire")

	# --- 05 the first shot, then the wheel ---
	mc._set_weapon(0, true)
	await _wait(0.5)
	mc._set_weapon(0, false)
	await _wait(1.6)
	await _snap("05_wheel_after_first_shot")

	# --- 06 pickups in flight (a new player: never collected yet) ---
	_clear_dummies()
	SbCoach.dismiss_all()
	p.position = Vector2(vs.x * 0.5, vs.y * 0.80)
	if "_target_position" in p:
		p._target_position = p.position
	var kinds := [Pickup.Type.POWER_PHASER, Pickup.Type.TORPEDO, Pickup.Type.HEALTH_MEDIUM, Pickup.Type.MONEY,
		Pickup.Type.POWER_BEAM, Pickup.Type.POWER_MISSILE, Pickup.Type.LIFE]
	for i in kinds.size():
		var pk: Pickup = load("res://scripts/Pickup.gd").new()
		pk.type = kinds[i]
		pk.money_value = 25
		pk.fall_speed = 0.0
		pk.position = Vector2(vs.x * (0.16 + 0.34 * (i % 3)), vs.y * (0.30 + 0.12 * (i / 3)))
		m.add_child(pk)
	await _wait(0.5)
	await _snap("06_pickups_in_flight_new_player")

	# --- 07 a kill's score popup and a coin taken, mid flight ---
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		pk.queue_free()
	await _frames(2)
	GameState.add_score(35)		# the two kills the popups below stand for
	var sp: ScorePopup = ScorePopup.new()
	sp.amount = 10
	sp.position = Vector2(vs.x * 0.45, vs.y * 0.40)
	m.add_child(sp)
	var sp2: ScorePopup = ScorePopup.new()
	sp2.amount = 25
	sp2.position = Vector2(vs.x * 0.70, vs.y * 0.34)
	m.add_child(sp2)
	var coin: Pickup = load("res://scripts/Pickup.gd").new()
	coin.type = Pickup.Type.MONEY
	coin.money_value = 12
	coin.position = p.position
	m.add_child(coin)
	await _frames(1)
	p._consume_pickup(coin)
	await _wait(0.42)
	await _snap("07_score_and_coin_popups")
	await _wait(1.0)

	# --- 08 the torpedo guide in a fight, one guide only ---
	p.torpedo_count = 2
	m._guide_play_secs = 20.0
	_dummy_enemies(m, 7)
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_torpedo", 6.0)
	await _wait(0.6)
	await _snap("08_torpedo_guide_in_fight")
	await _wait(4.0)
	await _snap("09_torpedo_guide_4s_later")
	_clear_dummies()
	SbCoach.dismiss_all()

	# --- 10 starbase arrival in sector 2 ---
	m = await _start(2, 3, 18450)
	SbPrefs.mark_seen("hud_move")
	SbPrefs.set_value("hud_fired_once", true)
	await _wait(0.6)
	var sb: Node2D = load("res://scripts/Starbase.gd").new()
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.33)
	sb.drift_speed = 0.0
	m.add_child(sb)
	await _wait(0.9)
	await _snap("10_starbase_arrival")

	# --- 11 boss over the score block ---
	m = await _start(4, 3, 4250)
	GameState.run_score = 1240
	GameState.high_score = 5300
	m._snap_hud()
	_quiet_field(m)
	var b: Boss = Boss.new()
	b.type = Boss.Type.BOSS2
	b.position = Vector2(vs.x * 0.5, -150)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	await _until(func() -> bool: return b._entry_done, 8.0)
	await _wait(2.5)
	b.position = Vector2(vs.x * 0.74, 190.0)
	b.set_process(false)
	b.set_physics_process(false)
	await _wait(0.9)
	await _snap("11_boss_over_score")
	b.position = Vector2(vs.x * 0.30, 190.0)
	await _wait(0.9)
	await _snap("12_boss_top_left")
	get_tree().paused = false

	# --- 13 / 14 after a run: the run-over panel (started offline), the leaderboard far down ---
	get_tree().unload_current_scene()
	await _wait(0.3)
	var host := FakeHost.new()
	get_tree().root.add_child(host)
	var ui: Node = load("res://scripts/OnlineUI.gd").new()
	ui.set("host", host)
	get_tree().root.add_child(ui)
	GameState.high_score = 84251
	GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
	ui.call("open_last_run")
	await _wait(1.3)
	await _snap("13_run_over_started_offline")
	GameState.last_run = {}
	ui.call("close")
	await _wait(0.3)
	GameState.high_score = 840
	ui.call("open_leaderboard")
	await _wait(0.3)
	var rows: Array = []
	var names := ["NovaQueen", "Pilot-4821", "ZeroGravityKid_77", "Starling", "Pilot-0042", "Wing_00", "Wing_01"]
	for i in 7:
		rows.append({"rank": i + 1, "name": names[i], "score": [1284500, 984120, 640050, 99880, 12040, 9000, 8500][i], "sector": [24, 22, 19, 9, 3, 2, 2][i]})
	ui.call("_board_result", "week", {"success": true, "rows": rows, "me": {"rank": 1500, "name": "ACE_PILOT", "score": 840}})
	await _wait(1.0)
	await _snap("14_leaderboard_me_far_down")
	ui.call("close")
	await _wait(0.3)

	get_tree().paused = false
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	print("QCLARITY2VIEW done -> ", out_dir)
	get_tree().quit(0)


## Plain nodes in the enemies group, on screen near the top (no sprite, no fire): "enemies are on screen".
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
	_force_touch(m)
	if m._spawner != null:
		m._spawner.set_process(false)
	await _frames(3)
	_shield_ship()
	return m


func _quiet_field(m: Node) -> void:
	if m != null and m._spawner != null:
		m._spawner.set_process(false)
	for g in [&"enemies", &"enemy_bullets"]:
		for n in get_tree().get_nodes_in_group(g):
			if not (n is BossPart):
				n.queue_free()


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
	var m := _main()
	if m != null and m._pause_layer != null:
		m._close_pause()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QCLARITY2VIEW_SNAP ", state, " ", img.get_size())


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
