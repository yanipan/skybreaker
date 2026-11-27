extends Node
## Look check for the online screens after the kit pass (dev only, never shipped).
## Saves one JPEG per screen / state into docs/quality/after/online/<size>[-<lang>]/.
## Network: none. The leaderboard / name / challenge calls answer offline at once in a debug
## build (Online.online_ok() is false), and the co-op lobby client is replaced by a fake that
## never opens a socket. Server answers that need a server are drawn from fake data, the way
## qshot_director.gd does it.
## Run (windowed, private HOME):
##   Godot --path . res://scenes/tools/quality/QOnlineView.tscn -- --qsize=small|tall|tablet [--lang=de] [--qonly=board,coop,cut]

const START_SCENE := "res://scenes/main/StartScreen.tscn"
const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
## Device insets in canvas px (iPhone SE status bar, iPhone 15 Pro Max island + home bar, iPad).
const INSETS := {"small": {"top": 40.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 112.0, "bottom": 64.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 17.0, "bottom": 14.0, "left": 0.0, "right": 0.0}}

var size_name := "small"
var out_dir := ""
var only: PackedStringArray = PackedStringArray()


class FakeApi extends LobbyApi:
	var answer: Dictionary = {}
	var hang: bool = false
	func call_api(_path: String, _body: Dictionary) -> Dictionary:
		if hang:
			await get_tree().create_timer(600.0).timeout
		return answer.duplicate()


func _ready() -> void:
	if get_tree().current_scene == self:
		# the entry scene: mount a copy on the root so it survives the scene change
		var d: Node = (get_script() as Script).new()
		d.name = "QOnlineDirector"
		get_tree().root.add_child.call_deferred(d)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lang := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qsize="):
			size_name = a.trim_prefix("--qsize=")
		elif a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--qonly="):
			only = a.trim_prefix("--qonly=").split(",")
	out_dir = ProjectSettings.globalize_path("res://docs/quality/after/online/%s%s" % [size_name, ("-" + lang) if lang != "" else ""])
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var win := get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	var want: Vector2i = SIZES.get(size_name, SIZES["small"])
	for i in 3:
		win.size = want
		win.position = Vector2i.ZERO
		await _frames(6)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			break
	print("QONLINE window ", win.size, " canvas ", get_viewport().get_visible_rect().size)
	SbKit.fake_insets = INSETS[size_name]
	SbKit.motion_override = 1.0
	get_tree().change_scene_to_file(START_SCENE)
	await _frames(8)
	await _wait(0.8)
	var ss: Node = get_tree().current_scene
	var ui: Node = ss.get("_online_ui")
	var co: Node = ss.get("_coop_ui")
	var fake := FakeApi.new()
	co.remove_child(co.api)
	co.api.queue_free()
	co.api = fake
	co.add_child(fake)
	if only.is_empty() or only.has("board"):
		await _board(ui)
	if only.is_empty() or only.has("coop"):
		await _coop(co, fake)
	if only.is_empty() or only.has("cut"):
		await _cutscenes()
	SbKit.fake_insets = null
	SbKit.motion_override = -1.0
	print("QONLINE DONE ", out_dir)
	get_tree().quit(0)


func _board(ui: Node) -> void:
	ui.open_leaderboard()
	await _wait(0.6)
	await snap("13_leaderboard_offline")
	ui._board_state("loading", tr("Loading all time..."))
	await _wait(0.4)
	await snap("14_leaderboard_loading")
	ui._board_result("all", {"success": true, "rows": []})
	await _wait(0.4)
	await snap("15_leaderboard_empty")
	ui._board_result("all", _fake_board(true))
	await _wait(0.6)
	await snap("16_leaderboard_populated")
	ui._scroll.scroll_vertical = 900
	await _wait(0.4)
	await snap("16b_leaderboard_scrolled_pinned")
	ui._board_result("week", _fake_board(false))
	ui._set_tabs("week")
	await _wait(0.6)
	await snap("19_leaderboard_week_me_off_list")
	ui._confirm_report("NovaQueen")
	await _wait(0.5)
	await snap("17_report_name_dialog")
	await _press(ui._root, "ReportButton")
	await _wait(0.4)
	await snap("18_report_no_connection")
	ui.open_code_entry()
	await _wait(0.5)
	await snap("20_challenge_code_entry")
	await _press(ui._root, "FindButton")
	await _wait(0.4)
	await snap("21_challenge_code_too_short")
	(ui._root.find_child("CodeEdit", true, false) as LineEdit).text = "ABC123"
	await _press(ui._root, "FindButton")
	await _wait(0.4)
	await snap("22_challenge_code_no_connection")
	ui.open_code_entry()
	await _wait(0.3)
	var edit := ui._root.find_child("CodeEdit", true, false) as LineEdit
	edit.text = "ABC123"
	var msg := ui._root.find_child("Message", true, false) as Label
	var holder := ui._root.find_child("FoundHolder", true, false) as VBoxContainer
	var find_btn := ui._root.find_child("FindButton", true, false) as Button
	ui._challenge_found(holder, msg, "ABC123", {"name": "NovaQueen", "score": 1284500, "sector": 24}, find_btn)
	await _wait(0.5)
	await snap("23_challenge_found")
	ui.open_name_prompt(Callable(), true)
	await _wait(0.5)
	await snap("05_first_launch_name_prompt")
	await _press(ui._root, "SaveButton")
	await _wait(0.4)
	await snap("06_name_prompt_too_short")
	(ui._root.find_child("NameEdit", true, false) as LineEdit).text = "ACE_PILOT"
	await _press(ui._root, "SaveButton")
	await _wait(0.4)
	await snap("08_name_prompt_no_connection")
	ui.open_name_prompt(ui.open_leaderboard)
	await _wait(0.5)
	await snap("24_pilot_name_prompt")
	GameState.last_run = {"score": 412300, "sector": 15, "won": false, "ranked": true, "token": "x", "rank_all": 4, "rank_week": 1, "challenge_name": "NovaQueen", "challenge_target": 380000}
	ui.open_last_run()
	await _wait(1.2)
	await snap("47_run_over_ranked_challenge_beaten")
	GameState.last_run = {"score": 12840, "sector": 3, "won": false, "ranked": false, "token": "x", "queued": true, "challenge_name": "NovaQueen", "challenge_target": 380000}
	ui.open_last_run()
	await _wait(1.2)
	await snap("48_run_over_queued_challenge_short")
	GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
	ui.open_last_run()
	await _wait(1.2)
	await snap("104_run_over_started_offline")
	GameState.last_run = {"score": 1284500, "sector": 24, "won": true, "ranked": false, "token": "x"}
	ui.open_last_run()
	await _wait(1.2)
	await snap("49_run_over_victory_sending")
	GameState.last_run = {}
	ui.close()
	await _wait(0.4)


func _fake_board(me_in_list: bool) -> Dictionary:
	var rows: Array = [
		{"rank": 1, "name": "NovaQueen", "score": 1284500, "sector": 24},
		{"rank": 2, "name": "Pilot-4821", "score": 984120, "sector": 22},
		{"rank": 3, "name": "ZeroGravityKid_77", "score": 640050, "sector": 19},
	]
	if me_in_list:
		rows.append({"rank": 4, "name": "ACE_PILOT", "score": 412300, "sector": 15, "me": true})
	rows.append({"rank": 5, "name": "Starling", "score": 99880, "sector": 9})
	rows.append({"rank": 6, "name": "Pilot-0042", "score": 12040, "sector": 3})
	for i in 14:
		rows.append({"rank": 7 + i, "name": "Wing_%02d" % i, "score": 9000 - i * 500, "sector": 2})
	var me := {"rank": 4, "name": "ACE_PILOT", "score": 412300} if me_in_list else {"rank": 1234, "name": "ACE_PILOT", "score": 840}
	return {"success": true, "rows": rows, "me": me}


func _coop(co: Node, fake: FakeApi) -> void:
	co.open_menu()
	await _wait(0.6)
	await snap("25_coop_menu")
	fake.hang = true
	co._play_now()
	await _wait(1.3)
	await snap("26_coop_play_now_searching")
	co._play_friend()
	await _wait(0.9)
	await snap("28_coop_creating_room")
	fake.hang = false
	fake.answer = {}
	co._play_now()
	await _wait(0.6)
	await snap("27_coop_error_unreachable")
	co._join_screen()
	await _wait(0.5)
	await snap("29_coop_join_code")
	await _press(co._root, "JoinButton")
	await _wait(0.4)
	await snap("30_coop_join_code_too_short")
	co.scan_on_desktop = true
	co._join_screen()
	await _wait(0.5)
	await snap("33_coop_join_code_with_scan")
	co.scan_on_desktop = false
	co._code = "K7Q2ZX"
	co._friend_screen()
	await _wait(0.7)
	await snap("34_coop_friend_room_code_qr")
	co._room_screen(tr("PLAY WITH A FRIEND"), tr("WAITING FOR YOUR FRIEND..."))
	co._names.text = tr("%s  (YOU)") % "ACE_PILOT" + "\n..."
	await _wait(0.8)
	await snap("35_coop_room_waiting")
	co._names.text = tr("%s  (YOU)") % "ACE_PILOT" + "\nNovaQueen"
	co._status.text = tr("STARTING IN %d") % 3
	await _wait(0.6)
	await snap("36_coop_room_starting")
	co._room_screen(tr("PILOT FOUND"), tr("JOINING..."))
	await _wait(0.6)
	await snap("37_coop_pilot_found")
	co._not_found_screen()
	await _wait(0.6)
	await snap("38_coop_no_pilot_found")
	var n := 39
	for e in ["not_found", "started", "version", "busy", "rate_limited", "other"]:
		co._error(co._api_error({"error": e}))
		await _wait(0.4)
		await snap("%d_coop_error_%s" % [n, e])
		n += 1
	co._error(tr("Could not reach the room."))
	await _wait(0.4)
	await snap("45_coop_error_room_unreachable")
	co._error(tr("Lost the connection to the room."))
	await _wait(0.4)
	await snap("46_coop_error_room_lost")
	co.close_lobby()
	await _wait(0.4)


func _cutscenes() -> void:
	var ss := get_tree().current_scene
	for seq in [[CutsceneData.INTRO_KEY, "intro_beat", 51], [CutsceneData.ACT_1_KEY, "act1_story_beat", 95]]:
		var cs: Node = load("res://scripts/Cutscene.gd").new()
		ss.add_child(cs)
		cs.play(CutsceneData.beats_for(seq[0]))
		var count: int = cs._beats.size()
		for i in count:
			if i > 0:
				cs._advance_to_beat(i, false)
			await _wait(1.3)
			await snap("%d_%s_%d" % [int(seq[2]) + i, seq[1], i + 1])
		cs.queue_free()
		get_tree().paused = false
		await _wait(0.3)


func _press(root: Node, button_name: String) -> void:
	var b := root.find_child(button_name, true, false) as Control
	if b == null:
		push_error("QONLINE no button " + button_name)
		return
	var p: Vector2 = get_viewport().get_final_transform() * b.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(2)


func snap(state: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.85)
	print("QONLINE_SNAP ", state, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
