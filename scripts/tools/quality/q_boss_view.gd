extends Node
## Look capture of the boss show (boss feel pass 27/11): warning, slide reveal, arrival roar, name slam,
## bar fill, the fight bar, phase 2, the damage trail, death with the bar shattering, BOSS DEFEATED!.
## Saves JPGs into docs/quality/after/boss/<size>[-<lang>]/.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QBossView.tscn -- --qv=small|tall|tablet [--lang=de] [--qv_out=/abs/dir] [--qv_sector=4]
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
var sector := 4
var _backups: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		d.name = "QBossViewDirector"
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qv="):
			size_name = a.trim_prefix("--qv=")
		elif a.begins_with("--lang="):
			lang_code = a.trim_prefix("--lang=")
		elif a.begins_with("--qv_out="):
			out_dir = a.trim_prefix("--qv_out=")
		elif a.begins_with("--qv_sector="):
			sector = int(a.trim_prefix("--qv_sector="))
	if out_dir == "":
		var sub := size_name + ("" if lang_code == "en" else "-" + lang_code) + ("" if sector == 4 else "-s%d" % sector)
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/boss/" + sub)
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
	SbPrefs.file_path = "user://q_boss_view_prefs.cfg"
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

	var m: Node = await _start(sector)
	var sp: EnemySpawner = m._spawner
	sp._mission_time = sp._boss_spawn_time - 3.1
	_clear_fodder()
	await _wait(1.3)
	await _snap("01_warning")
	await _until(func() -> bool: return _boss() != null, 4.0)
	_clear_fodder()
	sp._timer = 999.0   # no new fodder: the pictures are about the boss
	await _wait(1.3)
	await _snap("02_slide_reveal")
	var b: Boss = _boss()
	await _until(func() -> bool: return b.shown_arrived, 3.0)
	await _wait(0.12)
	await _snap("03_roar_shockwave")
	await _until(func() -> bool: return m._hud_root.find_child("BossNameCard", true, false) != null, 1.0)
	await _wait(0.3)
	await _snap("04_name_slam")
	await _until(func() -> bool: return b.arrive_t >= 1.05, 2.0)
	await _snap("05_bar_fill")
	await _wait(1.3)
	_clear_fodder()
	await _snap("06_fight_bar")
	b.hp = int(b.max_hp * 0.30)
	await _wait(0.7)
	_clear_fodder()
	await _snap("07_phase2_enraged")
	b.hp = int(b.max_hp * 0.12)
	await _wait(0.2)
	await _snap("08_damage_trail")
	await _wait(1.2)
	b.take_damage(b.max_hp * 10)
	await _wait(0.22)
	await _snap("09_death_bar_shatter")
	await _until(func() -> bool: return m._hud_root.find_child("BossDefeatedCard", true, false) != null, 3.0)
	await _wait(0.35)
	await _snap("10_boss_defeated")

	get_tree().paused = false
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	AudioManager.boss_music_abort()
	print("QBOSSVIEW done -> ", out_dir)
	get_tree().quit(0)


func _boss() -> Boss:
	for n in get_tree().get_nodes_in_group(&"bosses"):
		if n is Boss and is_instance_valid(n) and not n.is_queued_for_deletion():
			return n
	return null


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
	get_tree().change_scene_to_file(MAIN_SCENE)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree() and _main().get("_hud_root") != null, 6.0)
	var m := _main()
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	await _frames(3)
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
	var m := _main()
	if m != null and m._pause_layer != null:
		m._close_pause()
	await _frames(1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QBOSSVIEW_SNAP ", state, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0) and not cond.call():
		await get_tree().process_frame
