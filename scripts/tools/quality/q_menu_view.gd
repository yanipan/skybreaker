extends Node
## Look check for the start screen and boot (menu screen pass, 27/11/2026). Windowed, borderless at the exact
## device size, saves one JPG per state. Display only: game state is set in memory, nothing is saved by it
## except what the screens themselves save (run it under a private HOME: scripts/tools/quality/q_menu_view.sh).
## Run: Godot --path . res://scenes/tools/quality/QMenuView.tscn -- --qsize=tall --qout=/abs/dir [--lang=de] [--qset=all|lang]

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const START := "res://scenes/main/StartScreen.tscn"
const BOOT := "res://scenes/main/Boot.tscn"
const PREFS := "user://q_menu_view_prefs.cfg"

var size_name := "tall"
var out_dir := ""
var set_name := "all"
var want := Vector2i(1290, 2796)
var _n := 0
var _ss: Node = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qsize="):
			size_name = a.trim_prefix("--qsize=")
		elif a.begins_with("--qout="):
			out_dir = a.trim_prefix("--qout=")
		elif a.begins_with("--qset="):
			set_name = a.trim_prefix("--qset=")
		elif a.begins_with("--lang="):
			Lang.apply(a.trim_prefix("--lang="))
	want = SIZES.get(size_name, want)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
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
	SbKit.fake_insets = INSETS[size_name]
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbKit.motion_override = 0.0		# still frames: everything at its end state
	Online.name_asked = true
	if set_name == "all":
		await _boot()
	await _states()
	print("QMENUVIEW DONE %d frames" % _n)
	get_tree().quit(0)


func _boot() -> void:
	SbKit.motion_override = 1.0
	var b: Node = load(BOOT).instantiate()
	add_child(b)
	await _secs(1.3)
	await snap("boot_splash")
	_tap(Vector2(want) * 0.5)
	await _secs(0.5)
	await snap("boot_loader")
	b.set_process(false)
	b.queue_free()
	await _frames(2)
	SbKit.motion_override = 0.0


func _states() -> void:
	# 1. a brand-new player
	_player(false, 0, 1, {})
	await _open_start()
	await snap("start_new_player")
	# 2. first visit after the first finished run: RUN card, then the menu with LEADERBOARD + NEW
	_player(false, 1840, 1, {"score": 1840, "sector": 3, "won": false, "ranked": false, "token": ""})
	await _open_start()
	await snap("run_card_offline")
	GameState.last_run = {}
	_ss._online_ui.close()
	await _frames(4)
	await snap("start_after_first_run")
	# 3. ranked run card
	GameState.last_run = {"score": 41250, "sector": 9, "won": false, "ranked": true, "token": "t", "rank_all": 152, "rank_week": 7}
	_ss._online_ui.open_last_run()
	await _frames(4)
	await snap("run_card_ranked")
	GameState.last_run = {}
	_ss._online_ui.close()
	# 4. returning player with a saved run
	_player(true, 41250, 7, {})
	await _open_start()
	await snap("start_with_continue")
	_ss._on_new_game_pressed()
	await _frames(4)
	await snap("new_game_confirm")
	_ss._confirm_popup.close("button")
	await _frames(2)
	_ss._open_settings()
	await _frames(4)
	await snap("settings")
	_ss._open_language_picker()
	await _frames(4)
	await snap("language_list")
	var sc: ScrollContainer = _ss._lang_scroll
	sc.scroll_vertical = 100000
	await _frames(3)
	await snap("language_list_end")
	_ss._close_settings()
	await _frames(4)
	_ss._online_ui.open_name_prompt(Callable(), true)
	await _frames(4)
	await snap("name_prompt")
	var edit: LineEdit = _ss._online_ui.find_child("NameEdit", true, false)
	edit.text = "no!"
	edit.text_submitted.emit(edit.text)
	await _frames(3)
	await snap("name_prompt_error")
	_ss._online_ui.close()
	await _frames(2)
	if set_name == "all":
		_ss._confirm_exit()
		await _frames(4)
		await snap("exit_confirm")
		GameState.app_can_quit = false
		await _open_start()
		await snap("start_ios")
		GameState.app_can_quit = true


func _player(run: bool, best: int, level: int, last: Dictionary) -> void:
	GameState.has_active_run = run
	GameState.high_score = best
	GameState.current_level = level
	GameState.last_run = last
	GameState.won_once = false
	_wipe_prefs()
	SbPrefs.reread()
	# a player who has finished a run before this visit already met the simple menu
	if best > 0 and not run:
		SbPrefs.set_value("menu_stage", "new")


func _open_start() -> void:
	if _ss != null and is_instance_valid(_ss):
		_ss.queue_free()
		await _frames(2)
	while SbKit.top_popup() != null:
		var p := SbKit.top_popup()
		SbKit._forget_popup(p)
		p.queue_free()
	_ss = load(START).instantiate()
	add_child(_ss)
	await _frames(8)


func snap(state: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_n += 1
	var f := out_dir.path_join("%02d_%s.jpg" % [_n, state])
	img.save_jpg(f, 0.88)
	print("QMENUVIEW_SNAP %s %s" % [f.get_file(), img.get_size()])


func _tap(at: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_final_transform() * (at * Vector2(get_viewport().get_visible_rect().size) / Vector2(want))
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


func _wipe_prefs() -> void:
	for p in [PREFS, PREFS + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
