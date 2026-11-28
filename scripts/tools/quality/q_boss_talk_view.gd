extends Node
## Look capture of the boss art install and the boss comm window (28/11): every boss mid-fight with its
## entrance line up, the Iron Tortoise with its part sprites (one plate cracked, one turret broken), one phase
## line, one defeat gag frame. Saves JPGs into docs/quality/after/boss/talk_<size>[-<lang>]/.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QBossTalkView.tscn -- --qv=small|tall|tablet [--lang=he] [--qv_out=/abs/dir]
## Never keeps the run save: savegame.dat / .bak are backed up and put back. Prefs go to their own file.

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const MAIN_SCENE := "res://scenes/main/Main.tscn"
const ORDER := [Boss.Type.BOSS1, Boss.Type.BOSS2, Boss.Type.BOSS3, Boss.Type.BOSS4, Boss.Type.BOSS5,
	Boss.Type.ARCHON, Boss.Type.HERALD, Boss.Type.FINAL]

var director := false
var size_name := "tall"
var lang_code := "en"
var out_dir := ""
var _backups: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		d.name = "QBossTalkViewDirector"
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
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/boss/talk_" + size_name + ("" if lang_code == "en" else "-" + lang_code))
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
	SbPrefs.file_path = "user://q_boss_talk_view_prefs.cfg"
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)
	await _setup_window()
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", lang_code)
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 1.0
	var m: Node = await _start(4)
	var i := 1
	for t in ORDER:
		_clear_fodder()
		var b := _spawn(m, t)
		await _until(func() -> bool: return _comm(m) != null and _comm(m).current_slot() == 1, 9.0)
		await _wait(0.45)
		_clear_fodder()
		await _snap("%02d_%s_entrance" % [i, String(Boss.Type.keys()[t]).to_lower()])
		i += 1
		if t == Boss.Type.BOSS2:
			# Tortoise parts: one plate under half hull (cracked art), one turret broken
			for p in b._parts:
				if p.part_id == &"plate_l":
					p.hp = int(p.max_hp * 0.4)
				elif p.part_id == &"turret_ur":
					p.destroy(true)
			await _wait(0.6)
			_clear_fodder()
			await _snap("%02d_tortoise_parts" % i)
			i += 1
		if t == Boss.Type.BOSS5:
			b.hp = int(b.max_hp * 0.6)
			await _until(func() -> bool: return _comm(m).current_slot() == 4, 3.0)
			await _wait(0.45)
			_clear_fodder()
			await _snap("%02d_phase_line" % i)
			i += 1
		if t == Boss.Type.ARCHON:
			b.take_damage(b.max_hp * 20)
			await _wait(0.55)
			await _snap("%02d_defeat_gag" % i)
			i += 1
			await _wait(1.6)
		else:
			b.queue_free()
		var c := _comm(m)
		if c != null:
			c._end_line()
		await _frames(3)
	get_tree().paused = false
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	AudioManager.boss_music_abort()
	print("QBOSSTALKVIEW done -> ", out_dir)
	get_tree().quit(0)


func _comm(m: Node) -> BossComm:
	return m.get_node_or_null(^"BossComm") as BossComm if is_instance_valid(m) else null


func _spawn(m: Node, t: int) -> Boss:
	var b := Boss.new()
	b.type = t
	b.position = Vector2(m.get_viewport().get_visible_rect().size.x * 0.5, -120.0)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	return b


func _clear_fodder() -> void:
	for g in [&"enemies", &"enemy_bullets"]:
		for n in get_tree().get_nodes_in_group(g):
			if not (n is Boss) and not (n is BossPart):
				n.queue_free()


func _start(level: int) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = 3
	GameState.money = 340
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	GameState.run_score = 12450
	GameState.sector_deaths = 0
	get_tree().change_scene_to_file(MAIN_SCENE)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree() and _main().get("_hud_root") != null, 6.0)
	var m := _main()
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	await _frames(3)
	if m._spawner != null:
		m._spawner.set_process(false)
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
	m._drop_level_banner()
	return m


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
	await _frames(1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QBOSSTALKVIEW_SNAP ", state, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0) and not cond.call():
		await get_tree().process_frame
