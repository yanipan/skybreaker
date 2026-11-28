extends Node
## Look capture for the boss HUD mode (28/11/2026): each boss and a mini-boss at the centre and at its left
## drift end (where the old HUD covered most), at the top of its bob, with a hit taken so the bars are not
## full. --phase=before draws the old HUD (Main.boss_hud_enabled = false), --phase=after the boss mode.
## Run (needs a window): godot --path . res://scenes/tools/quality/QBossHudView.tscn -- --qv=small|tall|tablet [--lang=he] --phase=before|after --qv_out=/abs/dir

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const MainScript := preload("res://scripts/Main.gd")
const STATE := preload("res://scripts/tools/BossTestState.gd")

var director := false
var size_name := "tall"
var lang_code := "en"
var out_dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qv="):
			size_name = a.trim_prefix("--qv=")
		elif a.begins_with("--lang="):
			lang_code = a.trim_prefix("--lang=")
		elif a.begins_with("--qv_out="):
			out_dir = a.trim_prefix("--qv_out=")
		elif a == "--phase=before":
			MainScript.boss_hud_enabled = false
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var st = STATE.new()
	st.capture()
	SaveSystem.begin_coop_hold()
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	Online.name_asked = true
	SbPrefs.set_tips_on(false)
	await _setup_window()
	Lang.apply(lang_code)
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 0.0
	var cases: Array = []
	for t in Boss.Type.values():
		cases.append([t, false])
	cases.append([Boss.Type.BOSS1, true])
	for cs in cases:
		GameState.begin_run(777)
		GameState.current_level = 4
		GameState.lives = 3
		GameState.money = 1250
		GameState.intro_seen = true
		GameState.has_active_run = true
		GameState.pending_warp_entry = false
		GameState.pending_story_key = &""
		GameState.resume_pending = false
		GameState.run_score = 12480
		GameState.high_score = 30500
		get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
		await _until(func() -> bool: return _main() != null and _main().get("_hud_root") != null, 6.0)
		var m := _main()
		for c in m.get_children():
			if c is MobileControls and not c.visible:
				c.force_visible = true
				c._ready()
		if m._spawner != null:
			m._spawner.set_process(false)
		await _frames(3)
		var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
		if p != null:
			p.set_deferred("monitoring", false)
			p.set_deferred("monitorable", false)
			p.hp = int(p.max_hp * 0.6)
		m._snap_hud()
		var b := Boss.new()
		b.type = cs[0]
		b.mini = cs[1]
		b.position = Vector2(400, -300)
		m.add_child(b)
		EventBus.boss_spawned.emit(b)
		b.position.y = b._target_y - 1.0
		await _until(func() -> bool: return b.shown_arrived, 4.0)
		await _wait(2.6)		# past the name card
		for e in get_tree().get_nodes_in_group(&"enemy_bullets"):
			e.queue_free()
		b.set_process(false)
		b.set_physics_process(false)
		var vw: float = get_viewport().get_visible_rect().size.x
		var label: String = ("mini_" if cs[1] else "") + String(Boss.Type.keys()[cs[0]]).to_lower()
		for spot in [["centre", vw * 0.5], ["left", b.boss_size * 0.5 + 20.0]]:
			b.position = Vector2(spot[1], b._target_y - 18.0)
			await _wait(0.4)
			await _snap("%s_%s" % [label, spot[0]])
		get_tree().paused = false
	SaveSystem.end_coop_hold()
	st.restore()
	print("QBOSSHUDVIEW done -> ", out_dir)
	get_tree().quit(0)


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


func _snap(state: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.85)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> bool:
	var t := 0.0
	while t < limit and not cond.call():
		await get_tree().process_frame
		t += maxf(get_process_delta_time(), 0.001)
	return cond.call()
