extends Node
## Look capture for the in-fight clarity pass (27/11/2026): the HUD words, the wheel's LV badges, the torpedo
## pips, the faded stick, the guides kept off the ship, pickups and their collect words, the starbase with one
## message, the shop's one-number card and gain chip, the boss hint with the faded score, the leaderboard goal.
## Saves JPGs into docs/quality/after/clarity/<size>[-<lang>]/.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QClarityView.tscn -- --qv=small|tall|tablet [--lang=he] [--qv_out=/abs/dir]
## The run save is backed up and put back; prefs go to their own file.

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const MAIN_SCENE := "res://scenes/main/Main.tscn"
const SHOP := preload("res://scripts/StarbaseShop.gd")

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
		d.name = "QClarityViewDirector"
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
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/clarity/" + sub)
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
	SbPrefs.file_path = "user://q_clarity_view_prefs.cfg"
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

	# --- sector 1, first run: HUD words, wheel badges, torpedo pips, faded stick, guides ---
	var m: Node = await _start(1, 3, 0)
	var p := _player()
	p.torpedo_count = 2
	await _wait(0.4)
	await _snap("01_hud_sector1_start")
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_move", 4.0)
	await _wait(0.5)
	await _snap("02_guide_drag_to_move")
	if SbCoach.current() != null:
		SbCoach.current().close("action")
	# park the ship right above the torpedo button: the worst place for the fire guide
	var mc: MobileControls = m._mobile_controls
	p.position = mc._torpedo_btn.get_global_rect().get_center() + Vector2(40, -240)
	if "_target_position" in p:
		p._target_position = p.position
	m._guide_ship_start = p.position
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", 4.0)
	await _wait(0.5)
	await _snap("03_guide_hold_to_fire_ship_low")
	mc._set_weapon(0, true)
	await _wait(0.3)
	mc._set_weapon(0, false)
	SbCoach.dismiss_all()
	await _wait(0.2)
	# torpedo guide with the ship still parked low
	m._guide_play_secs = 20.0
	for i in 7:
		var e := Node2D.new()
		e.add_to_group(&"enemies")
		e.position = Vector2(-300, -300)
		m.add_child(e)
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_torpedo", 6.0)
	await _wait(0.5)
	await _snap("04_guide_torpedo_ship_low")
	SbCoach.dismiss_all()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e.get_class() == "Node2D":
			e.queue_free()

	# --- pickups on the field, then the words when taken ---
	var vs := get_viewport().get_visible_rect().size
	p.position = Vector2(vs.x * 0.5, vs.y * 0.78)
	if "_target_position" in p:
		p._target_position = p.position
	var kinds := [Pickup.Type.POWER_PHASER, Pickup.Type.POWER_BEAM, Pickup.Type.POWER_MISSILE, Pickup.Type.TORPEDO,
		Pickup.Type.HEALTH_MEDIUM, Pickup.Type.LIFE, Pickup.Type.MONEY]
	for i in kinds.size():
		var pk: Pickup = load("res://scripts/Pickup.gd").new()
		pk.type = kinds[i]
		pk.money_value = 25
		pk.position = Vector2(vs.x * (0.14 + 0.12 * i), vs.y * (0.36 + 0.05 * (i % 2)))
		pk.process_mode = Node.PROCESS_MODE_DISABLED
		m.add_child(pk)
		pk._time = 0.9		# a moment into the spin
		pk.queue_redraw()
	await _wait(0.3)
	await _snap("05_pickups_on_field")
	p.weapon_levels = {0: 3, 1: 2, 2: 1}
	for t in [Pickup.Type.POWER_BEAM, Pickup.Type.TORPEDO]:
		var pk: Pickup = load("res://scripts/Pickup.gd").new()
		pk.type = t
		pk.position = p.position
		m.add_child(pk)
		await _frames(1)
		p._consume_pickup(pk)
		await _wait(0.25)
		await _snap("06_pickup_taken_%s" % ("beam" if t == Pickup.Type.POWER_BEAM else "torpedo"))
		await _wait(1.3)
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		pk.queue_free()
	# the stick after its first touch: full strength
	if mc._joystick != null:
		mc._joystick._aim(mc._joystick.size * 0.5)		# a first touch on the stick (the ship then flies there)
		await _wait(0.15)
		mc._joystick._release()
	await _wait(0.2)
	await _snap("07_stick_after_first_use")

	# --- starbase arrival in sector 2: one message ---
	m = await _start(2, 3, 18450)
	SbPrefs.mark_seen("hud_move")
	SbPrefs.set_value("hud_fired_once", true)
	await _wait(0.6)
	var sb: Node2D = load("res://scripts/Starbase.gd").new()
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.33)
	sb.drift_speed = 0.0
	m.add_child(sb)
	await _wait(0.9)
	await _snap("08_starbase_one_message")

	# --- shop: cannot afford, then a purchase's gain chip ---
	p = _player()
	GameState.money = 35
	get_tree().paused = true
	var shop: StarbaseShop = SHOP.new()
	shop.player_ref = p
	shop.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(shop)
	await _wait(0.8)
	SbCoach.dismiss_all()
	await _snap("09_shop_cannot_afford")
	shop.queue_free()
	await _frames(2)
	GameState.money = 18450
	p.weapon_levels = {0: 3, 1: 2, 2: 1}
	shop = SHOP.new()
	shop.player_ref = p
	shop.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(shop)
	await _wait(0.8)
	SbCoach.dismiss_all()
	var row: Dictionary = shop._row(&"power_missile")
	shop._scroll.scroll_vertical = int((row["card"] as Control).position.y)
	shop._scroll_pos = float(shop._scroll.scroll_vertical)
	await _wait(0.3)
	shop._on_card_pressed(&"power_missile")
	await _wait(0.95)
	await _snap("10_shop_gain_chip")
	shop.queue_free()
	get_tree().paused = false
	await _wait(0.3)

	# --- boss: hint under the name card, score faded ---
	m = await _start(4, 3, 4250)
	GameState.run_score = 124
	m._snap_hud()
	_quiet_field(m)
	var b: Boss = Boss.new()
	b.type = Boss.Type.BOSS2
	b.position = Vector2(vs.x * 0.5, -150)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	await _until(func() -> bool: return b._entry_done, 8.0)
	await _wait(0.45)
	await _snap("11_boss_entry_hint_and_name")
	await _wait(1.4)
	await _snap("12_boss_fight_score_faded")
	b._give_beam_gift()
	await _wait(0.4)
	await _snap("13_boss_beam_gift_hint")
	get_tree().paused = false

	# --- leaderboard: far down, opens at your row, names the next pilot (on its own, as from the menu) ---
	get_tree().unload_current_scene()
	await _wait(0.3)
	var host := FakeHost.new()
	get_tree().root.add_child(host)
	var ui: Node = load("res://scripts/OnlineUI.gd").new()
	ui.set("host", host)
	get_tree().root.add_child(ui)
	ui.call("open_leaderboard")
	await _wait(0.3)
	var rows: Array = []
	var names := ["NovaQueen", "Pilot-4821", "ZeroGravityKid_77", "ACE_PILOT", "Starling"]
	for i in 30:
		var r := {"rank": i + 1, "name": names[i] if i < names.size() else "Wing_%02d" % (i + 1), "score": [1284500, 984120, 640050, 412300, 99880][i] if i < 5 else 9000 - i * 300, "sector": 24 - mini(i, 22)}
		if i == 26:
			r = {"rank": 27, "name": "YOU_PILOT", "score": 9000 - i * 300, "sector": 2, "me": true}
		rows.append(r)
	ui.call("_board_result", "all", {"success": true, "rows": rows, "me": {"rank": 27, "name": "YOU_PILOT", "score": 1200}})
	await _wait(0.9)
	await _snap("14_leaderboard_your_row_goal")
	ui.call("close")
	await _wait(0.3)

	get_tree().paused = false
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	print("QCLARITYVIEW done -> ", out_dir)
	get_tree().quit(0)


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
	print("QCLARITYVIEW_SNAP ", state, " ", img.get_size())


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
