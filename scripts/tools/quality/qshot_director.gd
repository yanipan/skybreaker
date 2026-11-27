extends Node
## Quality-pass BASELINE screen capture director (dev only, never shipped).
## Drives the real game through every screen and state it can reach and saves
## one JPEG per state plus a manifest.json for qshot_sheets.py.
##
## Started by res://scenes/tools/quality/QShotRun.tscn. User args:
##   --qshot=small|tall|tablet   size preset (750x1334, 1290x2796, 2048x2732)
##   --qshot_out=/abs/dir        where frames + manifest.json go (one folder per size/set)
##   --qshot_set=main|lang       main = every state; lang = start/settings/shop/pause/game over only
##   --lang=de                   (read by the Lang autoload, not saved) for the lang set
## Run it with a private HOME: it writes saves under user://. It refuses to run
## when user:// is not under a folder named qa_home_A.
##
## Input: wherever possible a state is reached by REAL input events
## (InputEventScreenTouch through Input.parse_input_event, which Godot also
## turns into emulated mouse clicks for Buttons). States that need a direct
## call are marked "forced" in the manifest, with what was forced.

const START_SCENE: String = "res://scenes/main/StartScreen.tscn"
const MAIN_SCENE: String = "res://scenes/main/Main.tscn"
const BOOT_SCENE: String = "res://scenes/main/Boot.tscn"
const SIZES: Dictionary = {
	"small": Vector2i(750, 1334),
	"tall": Vector2i(1290, 2796),
	"tablet": Vector2i(2048, 2732),
}

var size_name: String = "small"
var want: Vector2i = Vector2i(750, 1334)
var out_dir: String = ""
var set_name: String = "main"
var manifest: Array = []
var _n: int = 0
var _state: String = ""
var _last_progress_ms: int = 0
## While false, a pause overlay opened by focus loss is closed straight away.
var _allow_pause: bool = false
## Keep the ship's hull full (marked in the manifest while on).
var _god: bool = false
var _touch_layer_forced: bool = false
var _notes_global: Array = []
## DEV: --qshot_only=s_boot,s_settings runs only those sections.
var _only: PackedStringArray = PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qshot="):
			size_name = a.trim_prefix("--qshot=")
		elif a.begins_with("--qshot_out="):
			out_dir = a.trim_prefix("--qshot_out=")
		elif a.begins_with("--qshot_set="):
			set_name = a.trim_prefix("--qshot_set=")
		elif a.begins_with("--qshot_only="):
			_only = a.trim_prefix("--qshot_only=").split(",")
	want = SIZES.get(size_name, Vector2i(750, 1334))
	var ud: String = OS.get_user_data_dir()
	print("QSHOT user_data_dir=", ud)
	if not ud.contains("/qa_home_A/"):
		push_error("QSHOT refusing to run: user data dir is not under qa_home_A (%s)" % ud)
		get_tree().quit(2)
		return
	if out_dir == "":
		push_error("QSHOT needs --qshot_out=/abs/dir")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	_last_progress_ms = Time.get_ticks_msec()
	call_deferred("_run")


func _process(_delta: float) -> void:
	# Watchdog: a coroutine that died on a script error never comes back.
	if Time.get_ticks_msec() - _last_progress_ms > 90000:
		push_error("QSHOT watchdog: no progress for 90 s in state '%s', quitting" % _state)
		_write_manifest()
		get_tree().quit(3)
		return
	var m: Node = _main()
	if m == null:
		return
	if not _allow_pause and (m._pause_layer != null or m._pause_pending):
		m._pause_pending = false
		m._close_pause()
		print("QSHOT auto-closed a focus-out pause in state ", _state)
	if _god:
		var p: Node = _player()
		if p != null:
			p.hp = p.max_hp


# ---------------------------------------------------------------- run

func _run() -> void:
	await _setup_window()
	var sections: Array = ["s_boot", "s_first_launch", "s_settings", "s_online", "s_coop",
		"s_last_run", "s_new_game_intro", "s_gameplay_s1", "s_warp", "s_starbase_shop",
		"s_continue", "s_ios_start", "s_boss", "s_shell_boss", "s_miniboss", "s_meteor",
		"s_act_story", "s_death", "s_game_over", "s_ending_victory"]
	if set_name == "lang":
		sections = ["l_start", "l_shop", "l_pause_gameover"]
	for s in sections:
		if not _only.is_empty() and not _only.has(s):
			continue
		_section(s)
		var r: Variant = await call(s)
		if r != true:
			push_error("QSHOT section %s did not finish" % s)
			_notes_global.append("section %s did not finish (script error?)" % s)
	_write_manifest()
	get_tree().paused = false
	Engine.time_scale = 1.0
	print("QSHOT DONE %d frames" % _n)
	get_tree().quit(0)


func _setup_window() -> void:
	var win: Window = get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 3:
		win.size = want
		win.position = Vector2i(0, 0)
		await _frames(6)
		await RenderingServer.frame_post_draw
		var got: Vector2i = get_viewport().get_texture().get_image().get_size()
		print("QSHOT window attempt %d: want %s got framebuffer %s window %s visible %s" % [attempt, want, got, win.size, get_viewport().get_visible_rect().size])
		if got == want:
			return
	_notes_global.append("framebuffer never matched %s" % want)


# ---------------------------------------------------------------- sections

func s_boot() -> bool:
	get_tree().change_scene_to_file(BOOT_SCENE)
	await _frames(3)
	await _wait(0.45)
	await snap("boot_splash_mascot", "real", "Publisher splash, 0.45 s after Boot mounts (fresh home)")
	await _wait(0.9)
	await snap("boot_splash_wordmark", "real", "Publisher splash with SHIMONSTER wordmark + presents")
	await _wait(1.3)
	await snap("boot_loader_title", "real", "SKYBREAKER loader card after the splash fades")
	await _until(func() -> bool: return _start() != null, 15.0)
	return true


func s_first_launch() -> bool:
	await _wait(1.2)
	await snap("start_first_launch", "real", "Start screen on a fresh home: no CONTINUE, no best score")
	var ss: Node = _start()
	# The welcome prompt only opens when online (release builds); debug builds skip it.
	ss._online_ui.open_name_prompt(Callable(), true)
	await _wait(0.5)
	await snap("first_launch_name_prompt", "forced", "open_name_prompt(first_time=true): shown once on first launch in release builds only (Online.should_ask_name is false in debug)")
	await tap_text("SAVE")
	await _wait(0.3)
	await snap("name_prompt_too_short", "real", "SAVE tapped with an empty name")
	await tap_line_edit()
	await type_text("bad name!")
	await tap_text("SAVE")
	await _wait(0.3)
	await snap("name_prompt_bad_chars", "real", "typed 'bad name!' + SAVE")
	await clear_line_edit()
	await type_text("ACE_PILOT")
	await tap_text("SAVE")
	await _wait(0.6)
	await snap("name_prompt_no_connection", "real", "valid name + SAVE, offline debug build answers No connection")
	await tap_text("LATER")
	await _wait(0.4)
	return true


func s_settings() -> bool:
	await tap_text("SETTINGS")
	await _wait(0.5)
	await snap("settings", "real", "")
	await tap_text_prefix(_tr("WEAPONS RIGHT  ·  STICK LEFT"), _tr("WEAPONS LEFT  ·  STICK RIGHT"))
	await tap_text(_tr("JOYSTICK: ON"))
	await tap_text(_tr("VIBRATION: ON"))
	await tap_text(_tr("PLAY STATS: ON"))
	await _wait(0.4)
	await snap("settings_rows_toggled", "real", "every toggle row tapped once (side, joystick off, vibration off, stats off)")
	await tap_text_prefix(_tr("WEAPONS RIGHT  ·  STICK LEFT"), _tr("WEAPONS LEFT  ·  STICK RIGHT"))
	await tap_text(_tr("JOYSTICK: OFF  (DRAG ONLY)"))
	await tap_text(_tr("VIBRATION: OFF"))
	await tap_text(_tr("PLAY STATS: OFF"))
	await _wait(0.2)
	var lang_btn: Control = _find_button_prefix(get_tree().root, _tr("LANGUAGE: %s").split("%")[0])
	await tap_ctrl(lang_btn)
	await _wait(0.5)
	await snap("language_list", "real", "SETTINGS > LANGUAGE picker, top")
	var sc: ScrollContainer = _find_scroll(get_tree().root)
	if sc != null:
		var r: Rect2 = _canvas_rect(sc)
		await drag(r.get_center() + Vector2(0, r.size.y * 0.35), r.get_center() - Vector2(0, r.size.y * 0.35), 12)
		await _wait(0.4)
		if sc.scroll_vertical == 0:
			_note("touch drag did not scroll the list on desktop (Godot ScrollContainer drag-scroll needs a touchscreen); scrolled with mouse wheel events instead")
			for i in 12:
				await wheel(r.get_center(), true)
		await _wait(0.4)
	await snap("language_list_scrolled", "real", "picker scrolled down")
	await tap_last_text("BACK")
	await _wait(0.3)
	await tap_text("BACK")
	await _wait(0.4)
	return true


func _reset_start_overlays() -> void:
	var ss: Node = _start()
	if ss == null:
		return
	ss._online_ui.close()
	ss._coop_ui.close_lobby()
	await _frames(2)


func s_online() -> bool:
	await _reset_start_overlays()
	await tap_text("LEADERBOARD")
	await _wait(0.6)
	await snap("leaderboard_offline", "real", "debug build is offline: Online.board() returns {} at once")
	var ui: Node = _start()._online_ui
	ui._status.text = _tr("Loading all time...")
	await _wait(0.2)
	await snap("leaderboard_loading", "forced", "status text set to the loading line (offline answers before a frame is drawn)")
	ui._status.text = _tr("No scores yet. Finish a run to take #1!")
	await _wait(0.2)
	await snap("leaderboard_empty", "forced", "status text set to the empty-board line")
	var rows: Array = [
		{"rank": 1, "name": "NovaQueen", "score": 1284500, "sector": 24},
		{"rank": 2, "name": "Pilot-4821", "score": 984120, "sector": 22},
		{"rank": 3, "name": "ZeroGravityKid_77", "score": 640050, "sector": 19},
		{"rank": 4, "name": "ACE_PILOT", "score": 412300, "sector": 15, "me": true},
		{"rank": 5, "name": "Starling", "score": 99880, "sector": 9},
		{"rank": 6, "name": "Pilot-0042", "score": 12040, "sector": 3},
	]
	for i in 14:
		rows.append({"rank": 7 + i, "name": "Wing_%02d" % i, "score": 9000 - i * 500, "sector": 2})
	ui._status.text = _tr("%s  ·  YOU: #%d  %s") % [_tr("ALL TIME"), 4, ui.fmt(412300)]
	for row in rows:
		ui._list.add_child(ui._board_row(row))
	await _wait(0.3)
	await snap("leaderboard_populated", "forced", "fake rows built with OnlineUI._board_row (no network), incl. long name and own row")
	var target: Control = null
	for c in ui._list.get_children():
		if c is HBoxContainer and (c.get_child(1) as Label).text == "NovaQueen":
			target = c
	await tap_ctrl(target)
	await _wait(0.4)
	await snap("report_name_dialog", "real", "tap on a fake row's name opens REPORT NAME")
	await tap_text("REPORT")
	await _wait(0.5)
	await snap("report_no_connection", "real", "REPORT tapped, offline answer")
	await tap_text("CANCEL")
	await _wait(0.4)
	await tap_text("THIS WEEK")
	await _wait(0.4)
	await snap("leaderboard_week_offline", "real", "THIS WEEK tab, offline")
	await tap_text("ENTER CHALLENGE CODE")
	await _wait(0.4)
	await snap("challenge_code_entry", "real", "")
	await tap_text("FIND")
	await _wait(0.3)
	await snap("challenge_code_too_short", "real", "FIND with an empty code")
	await tap_line_edit()
	await type_text("abc123")
	await tap_text("FIND")
	await _wait(0.5)
	await snap("challenge_code_no_connection", "real", "typed abc123 (auto upper-cased) + FIND, offline")
	ui.close()
	await _frames(2)
	ui.open_code_entry()
	await _wait(0.2)
	var edit: LineEdit = _find_line_edit(ui._root)
	var find_cb: Callable = func() -> void: pass
	# Found-challenge text needs a server answer: build it with the same strings.
	var msg: Label = null
	for l in _all_labels(ui._root):
		if l.text == "" and l.get_index() > edit.get_index():
			msg = l
			break
	if msg != null:
		edit.text = "ABC123"
		msg.text = _tr("%s scored %s (reached sector %d).\nSame waves. Can you beat it?") % ["NovaQueen", ui.fmt(1284500), 24]
		var holder: Node = msg.get_parent().get_child(msg.get_index() + 1)
		holder.add_child(ui._button(_tr("START CHALLENGE"), ui.COL_GREEN, find_cb))
	await _wait(0.3)
	await snap("challenge_found", "forced", "found-challenge text + START CHALLENGE built from the real strings (needs the server)")
	ui.close()
	await _frames(3)
	await tap_text("LEADERBOARD")
	await _wait(0.4)
	await tap_text("PILOT NAME")
	await _wait(0.4)
	await snap("pilot_name_prompt", "real", "PILOT NAME from the leaderboard (not the first-launch variant)")
	await tap_text("CANCEL")
	await _wait(0.3)
	await tap_last_text("BACK")
	await _wait(0.4)
	return true


func s_coop() -> bool:
	await _reset_start_overlays()
	await tap_text("CO-OP")
	await _wait(0.4)
	await snap("coop_menu", "real", "")
	await tap_text("PLAY NOW")
	await _frames(2)
	await snap("coop_play_now_searching", "real", "first frame after PLAY NOW (no lobby on 127.0.0.1:24600)")
	await _wait(1.5)
	await snap("coop_error_unreachable", "real", "no local lobby: 'Could not reach the co-op service'")
	await tap_text("BACK")
	await _wait(0.3)
	await tap_text("PLAY WITH A FRIEND")
	await _frames(2)
	await snap("coop_creating_room", "real", "first frame after PLAY WITH A FRIEND")
	await _wait(1.5)
	await tap_text("BACK")
	await _wait(0.3)
	await tap_text("JOIN WITH CODE")
	await _wait(0.4)
	await snap("coop_join_code", "real", "desktop: no SCAN button (camera_available() is phones only)")
	await tap_text("JOIN")
	await _wait(0.3)
	await snap("coop_join_code_too_short", "real", "JOIN with an empty code")
	await tap_line_edit()
	await type_text("k7q2zx")
	await tap_text("JOIN")
	await _frames(2)
	await snap("coop_joining_room", "real", "first frame after JOIN with a code")
	await _wait(1.5)
	await snap("coop_join_error", "real", "no local lobby")
	var co: Node = _start()._coop_ui
	co.scan_on_desktop = true
	co._join_screen()
	await _wait(0.4)
	await snap("coop_join_code_with_scan", "forced", "scan_on_desktop = true shows SCAN QR CODE as on a phone (scan screen itself not opened: it would start the Mac camera)")
	co.scan_on_desktop = false
	co._code = "K7Q2ZX"
	co._friend_screen()
	await _wait(0.4)
	await snap("coop_friend_room_code_qr", "forced", "room code K7Q2ZX + invite QR + WAITING FOR YOUR FRIEND (needs the lobby)")
	co._room_screen(_tr("PLAY WITH A FRIEND"), _tr("WAITING FOR YOUR FRIEND..."))
	co._names.text = _tr("%s  (YOU)") % "ACE_PILOT" + "\n..."
	await _wait(0.3)
	await snap("coop_room_waiting", "forced", "room screen, one pilot + ...")
	co._names.text = _tr("%s  (YOU)") % "ACE_PILOT" + "\nNovaQueen"
	co._status.text = _tr("STARTING IN %d") % 3
	await _wait(0.3)
	await snap("coop_room_starting", "forced", "partner present, STARTING IN 3")
	co._room_screen(_tr("PILOT FOUND"), _tr("JOINING..."))
	await _wait(0.3)
	await snap("coop_pilot_found", "forced", "PLAY NOW match screen")
	co._not_found_screen()
	await _wait(0.3)
	await snap("coop_no_pilot_found", "forced", "PLAY NOW gave up after 10 s")
	for e in ["not_found", "started", "version", "busy", "rate_limited", "other"]:
		co._error(co._api_error({"error": e}))
		await _wait(0.2)
		await snap("coop_error_" + e, "forced", "CoopLobbyUI._error(_api_error(%s))" % e)
	co._error(_tr("Could not reach the room."))
	await _wait(0.2)
	await snap("coop_error_room_unreachable", "forced", "")
	co._error(_tr("Lost the connection to the room."))
	await _wait(0.2)
	await snap("coop_error_room_lost", "forced", "")
	co.close_lobby()
	await _wait(0.3)
	return true


func s_last_run() -> bool:
	await _reset_start_overlays()
	var ui: Node = _start()._online_ui
	GameState.last_run = {"score": 412300, "sector": 15, "won": false, "ranked": true, "token": "x", "rank_all": 4, "rank_week": 1, "challenge_name": "NovaQueen", "challenge_target": 380000}
	ui.open_last_run()
	await _wait(0.4)
	await snap("run_over_ranked_challenge_beaten", "forced", "end-of-run panel with fake ranked result (needs the server)")
	GameState.last_run = {"score": 12840, "sector": 3, "won": false, "ranked": false, "token": "x", "queued": true, "challenge_name": "NovaQueen", "challenge_target": 380000}
	ui.open_last_run()
	await _wait(0.4)
	await snap("run_over_queued_challenge_short", "forced", "offline queued + challenge missed")
	GameState.last_run = {"score": 1284500, "sector": 24, "won": true, "ranked": false, "token": "x"}
	ui.open_last_run()
	await _wait(0.4)
	await snap("run_over_victory_sending", "forced", "VICTORY! panel while the score is sending")
	GameState.last_run = {}
	ui.close()
	await _wait(0.3)
	return true


func s_new_game_intro() -> bool:
	await tap_text("NEW GAME")
	await _wait(0.25)
	await snap("start_menu_slide_out", "real", "0.25 s into the NEW GAME slide-out")
	await _until(func() -> bool: return _main() != null, 10.0)
	_force_touch_layer()
	await _until(func() -> bool: return _cutscene() != null, 5.0)
	var cs: Node = _cutscene()
	var beats: int = cs._beats.size() if cs != null else 0
	for i in beats:
		await _wait(1.6)
		await snap("intro_beat_%d" % (i + 1), "real", "intro cutscene beat %d of %d (first NEW GAME)" % [i + 1, beats])
		if i < beats - 1:
			await tap_point(_vsize() * Vector2(0.5, 0.45))
	await _wait(0.4)
	# SKIP on the last beat (real tap) rather than another tap.
	cs = _cutscene()
	if cs != null and cs._skip_btn != null:
		await tap_ctrl(cs._skip_btn)
	await _until(func() -> bool: return _cutscene() == null, 5.0)
	await _wait(0.6)
	await snap("hud_sector1_start", "real", "first gameplay frame after the intro: sector banner, HUD, touch layer (forced visible on desktop)")
	return true


func s_gameplay_s1() -> bool:
	var m: Node = _main()
	var vs: Vector2 = _vsize()
	# One finger on the playfield: steers the ship and (fire mode AUTO) fires.
	await touch(vs * Vector2(0.5, 0.82), true, 0)
	await drag(vs * Vector2(0.5, 0.82), vs * Vector2(0.42, 0.80), 6, 0, false)
	await _wait(3.0)
	await snap("hud_steering_finger", "real", "finger held on the playfield (finger ring), ship auto-firing")
	_god = true
	for i in 3:
		m._spawner._spawn_wave()
		await _wait(0.6)
	_drop_pickups(m, 5)
	await _wait(1.0)
	await snap("hud_midfight_pickups", "forced", "3 waves + 5 pickups spawned by the tool, hull kept full")
	_kill_enemies(6)
	await _wait(0.35)
	await snap("hud_combo_callout", "forced", "6 enemies killed in one go by the tool -> combo callout + coins")
	_drop_pickup_on_ship(m, Pickup.Type.POWER_PHASER)
	await _wait(0.5)
	await snap("hud_pickup_popup", "forced", "power pickup dropped on the ship -> POWER UP! popup")
	# Weapon wheel: hold the beam wedge with a second finger.
	var mc: Node = _mc()
	if mc != null and mc._pad != null:
		var bpos: Vector2 = mc._pad_centers[1]
		await touch(bpos, true, 1)
		await _wait(0.7)
		await snap("wheel_beam_held", "real", "second finger holding the B wedge of the fire wheel")
		await drag(bpos, mc._pad_centers[2], 6, 1, false)
		await _wait(0.6)
		await snap("wheel_missile_held", "real", "same finger slid to the M wedge")
		await touch(mc._pad_centers[2], false, 1)
		await _wait(0.3)
	var p: Node = _player()
	p.torpedo_count = 3
	await _wait(0.2)
	if mc != null and mc._torpedo_btn != null:
		await tap_ctrl(mc._torpedo_btn, 2)
		await _wait(0.35)
		await snap("torpedo_in_flight", "real", "torpedo button tapped (ammo set to 3 by the tool)")
		await tap_ctrl(mc._torpedo_btn, 2)
		await _wait(0.12)
		await snap("torpedo_blast", "real", "second tap detonates")
	await touch(vs * Vector2(0.42, 0.80), false, 0)
	await _wait(0.3)
	if mc != null and mc._joystick != null:
		var jr: Rect2 = _canvas_rect(mc._joystick)
		await touch(jr.get_center(), true, 3)
		await drag(jr.get_center(), jr.get_center() + Vector2(jr.size.x * 0.25, -jr.size.y * 0.2), 6, 3, false)
		await _wait(0.6)
		await snap("joystick_active", "real", "thumb on the mini-map joystick")
		await touch(jr.get_center() + Vector2(jr.size.x * 0.25, -jr.size.y * 0.2), false, 3)
	else:
		_note_state_missing("joystick_active", "no joystick node")
	_god = false
	p.hp = maxi(1, int(p.max_hp * 0.15))
	if "shield" in p:
		p.shield = 0.0
	await _wait(0.8)
	await snap("hud_low_health", "forced", "hull set to 15%%, shield 0")
	p.hp = p.max_hp
	_god = true
	_allow_pause = true
	await tap_ctrl(mc._pause_btn if mc != null else null)
	await _wait(0.4)
	await snap("pause_menu", "real", "touch on the pause button")
	await tap_text("RESUME")
	await _wait(0.4)
	_allow_pause = false
	await snap("after_resume", "real", "RESUME closes the menu at once (no countdown)")
	return true


func s_warp() -> bool:
	var m: Node = _main()
	m._spawner._mission_time = m._spawner.get_level_duration() + 0.1
	await _until(func() -> bool: return m._warp_active, 5.0)
	await _wait(0.5)
	await snap("warp_sector_complete", "forced", "sector timer skipped to its end by the tool; the warp itself is the game's")
	await _wait(0.8)
	await snap("warp_curtain", "forced", "late in the warp (black curtain fading in)")
	var mid: int = m.get_instance_id() if m != null else 0
	await _until(func() -> bool: return _main_changed(mid), 10.0)
	_force_touch_layer()
	await _wait(0.5)
	await snap("sector2_entry", "real", "fly-in entry + SECTOR 2 banner")
	await _wait(1.5)
	return true


func s_starbase_shop() -> bool:
	var m: Node = _main()
	GameState.money = 18450
	EventBus.money_changed.emit(GameState.money)
	var p: Node = _player()
	var vs: Vector2 = _vsize()
	m._spawner._spawn_starbase()
	var sb: Node = get_tree().get_first_node_in_group(&"starbases")
	if sb == null:
		_note_state_missing("starbase_arrival", "starbase did not spawn")
		return true
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.30)
	p.position = Vector2(vs.x * 0.5, vs.y * 0.80)
	p._target_position = p.position
	await _wait(0.6)
	await snap("starbase_arrival", "forced", "starbase spawned + placed mid-screen by the tool, money set to $18,450")
	# Fly into it with a real finger.
	await touch(p.position + Vector2(0, 40), true, 0)
	await drag(p.position + Vector2(0, 40), sb.position + Vector2(0, 120), 20, 0, false)
	await _until(func() -> bool: return _shop() != null, 6.0)
	await touch(sb.position + Vector2(0, 120), false, 0)
	await _wait(1.0)
	var shop: Node = _shop()
	if shop == null:
		_note_state_missing("shop_top", "shop did not open on docking")
		return true
	await snap("shop_top", "real", "ship steered into the starbase by touch")
	var buy: Control = _find_button_prefix(shop, _tr("BUY  $%d").split("$")[0])
	await tap_ctrl(buy)
	await _wait(0.4)
	await snap("shop_just_bought", "real", "first BUY in the list tapped")
	var r: Rect2 = _canvas_rect(shop._scroll)
	await drag(r.get_center() + Vector2(0, r.size.y * 0.3), r.get_center() - Vector2(0, r.size.y * 0.3), 12)
	await _wait(1.0)
	await snap("shop_scrolled", "real", "touch drag up on the item list")
	shop._scroll.scroll_vertical = 100000
	await _wait(0.4)
	await snap("shop_scrolled_bottom", "forced", "list scrolled to the end (scroll_vertical)")
	shop._scroll.scroll_vertical = 0
	GameState.money = 35
	shop._refresh_all()
	await _wait(0.3)
	await snap("shop_cannot_afford", "forced", "money set to $35 and the shop refreshed")
	p.max_shield = 6
	p.speed_tier = 3
	p.torpedo_tier = 3
	GameState.money = 18450
	shop._refresh_all()
	await _wait(0.3)
	await snap("shop_maxed_items", "forced", "shield 6, engine tier 3, warhead 3 set by the tool -> MAXED rows")
	_allow_pause = true
	await tap_text("✕  LEAVE STARBASE", shop)
	await _wait(0.3)
	await snap("resume_countdown_after_shop", "real", "LEAVE -> GET READY 3-2-1")
	await _wait(2.2)
	await snap("resume_countdown_go", "real", "end of the countdown")
	await _wait(1.0)
	_allow_pause = false
	return true


func s_continue() -> bool:
	_allow_pause = true
	var mc: Node = _mc()
	await tap_ctrl(mc._pause_btn if mc != null else null)
	await _wait(0.4)
	await tap_text("MAIN MENU")
	await _until(func() -> bool: return _start() != null, 6.0)
	_allow_pause = false
	await _wait(1.2)
	await snap("start_with_continue", "real", "PAUSE > MAIN MENU: saved run, CONTINUE enabled, best score footer")
	await tap_text("CONTINUE")
	await _until(func() -> bool: return _main() != null, 6.0)
	_force_touch_layer()
	await _wait(0.3)
	await snap("continue_countdown", "real", "CONTINUE -> GET READY countdown")
	await _wait(3.3)
	return true


func s_ios_start() -> bool:
	var was: bool = GameState.app_can_quit
	GameState.app_can_quit = false
	get_tree().paused = false
	get_tree().change_scene_to_file(START_SCENE)
	await _until(func() -> bool: return _start() != null, 6.0)
	await _wait(1.2)
	await snap("start_ios_layout", "forced", "GameState.app_can_quit = false (as on iOS): no EXIT, CO-OP full width")
	GameState.app_can_quit = was
	return true


func s_boss() -> bool:
	await _enter_main(4, 0, 8)
	var m: Node = _main()
	m._spawner._mission_time = m._spawner._boss_spawn_time
	await _until(func() -> bool: return get_tree().get_first_node_in_group(&"bosses") != null, 5.0)
	await _wait(1.0)
	await snap("boss_entry", "forced", "jumped to sector 4, spawn time skipped; the boss entry is the game's")
	var b: Node = get_tree().get_first_node_in_group(&"bosses")
	var bid: int = b.get_instance_id() if b != null else 0
	await _until(func() -> bool: return _boss_entered(bid), 10.0)
	await _wait(1.5)
	await snap("boss_fight_bar", "forced", "boss fight with health bar")
	if is_instance_valid(b):
		b.take_damage(int(b.hp - b.max_hp * 0.6))
		await _wait(0.4)
		await snap("boss_phase2_banner", "forced", "boss hp cut to 60%% -> phase banner")
		await _wait(1.5)
		b.take_damage(int(b.hp - b.max_hp * 0.3))
		await _wait(0.4)
		await snap("boss_enraged_banner", "forced", "boss hp cut to 30%% -> ENRAGED!")
		await _wait(1.0)
		b.take_damage(b.hp + 10)
		await _wait(0.5)
		await snap("boss_destroyed", "forced", "boss killed by the tool: staged death, DESTROYED!, first-boss BEAM +2 popup")
		await _wait(1.5)
		await snap("boss_destroyed_after", "forced", "1.5 s later")
	return true


func s_shell_boss() -> bool:
	await _enter_main(8, 0, 12)
	var m: Node = _main()
	m._spawner._mission_time = m._spawner._boss_spawn_time
	await _until(func() -> bool: return get_tree().get_first_node_in_group(&"bosses") != null, 5.0)
	var b: Node = get_tree().get_first_node_in_group(&"bosses")
	var bid: int = b.get_instance_id() if b != null else 0
	await _until(func() -> bool: return _boss_entered(bid), 10.0)
	await _wait(0.6)
	await snap("boss_shell_plates", "forced", "sector 8 Iron Tortoise: shell plates, SHELL n bar label")
	return true


func s_miniboss() -> bool:
	await _enter_main(6, 0, 10)
	var m: Node = _main()
	m._spawner._mission_time = m._spawner._mini_time
	await _until(func() -> bool: return get_tree().get_first_node_in_group(&"bosses") != null, 5.0)
	await _wait(2.5)
	await snap("miniboss", "forced", "sector 6 mini-boss (time skipped)")
	return true


func s_meteor() -> bool:
	await _enter_main(7, 0, 10)
	var m: Node = _main()
	var sp: Node = m._spawner
	if sp._shower_times.is_empty():
		_note_state_missing("red_alert_meteor", "no shower scheduled")
		return true
	sp._mission_time = float(sp._shower_times[0]) + 0.01
	await _wait(0.9)
	await snap("red_alert_meteor", "forced", "sector 7, timer skipped to the first meteor shower: RED ALERT")
	await _wait(2.6)
	await snap("meteor_field", "forced", "shower under way")
	await _enter_main(5, 0, 8)
	m = _main()
	sp = m._spawner
	sp._mission_time = sp._mega_time
	await _wait(0.9)
	await snap("red_alert_mega_asteroid", "forced", "sector 5, timer skipped to the mega asteroid")
	await _wait(2.8)
	await snap("mega_asteroid", "forced", "")
	return true


func s_act_story() -> bool:
	await _enter_main(5, 0, 8)
	var m: Node = _main()
	m._spawner._mission_time = m._spawner.get_level_duration() + 0.1
	var mid: int = m.get_instance_id() if m != null else 0
	await _until(func() -> bool: return _main_changed(mid), 12.0)
	_force_touch_layer()
	await _until(func() -> bool: return _cutscene() != null, 5.0)
	var cs: Node = _cutscene()
	var beats: int = cs._beats.size() if cs != null else 0
	for i in beats:
		await _wait(1.6)
		await snap("act1_story_beat_%d" % (i + 1), "forced", "sector 5 timer skipped; warp + act 1 story after the warp are the game's (beat %d of %d, tapped through)" % [i + 1, beats])
		await tap_point(_vsize() * Vector2(0.5, 0.45))
	await _until(func() -> bool: return _cutscene() == null, 6.0)
	await _wait(0.8)
	await snap("sector6_after_story", "real", "fly-in after the story")
	return true


func s_death() -> bool:
	await _enter_main(3, 0, 6)
	_god = false
	GameState.lives = 3
	_main()._refresh_hud()
	await _wait(0.8)
	_player()._die()
	await _wait(0.5)
	await snap("ship_destroyed_lives_left", "forced", "Player._die() called by the tool with 3 lives")
	await _wait(1.0)
	await snap("ship_destroyed_late", "forced", "1 s later (slow motion)")
	var m: Node = _main()
	var mid: int = m.get_instance_id() if m != null else 0
	await _until(func() -> bool: return _main_changed(mid), 8.0)
	_force_touch_layer()
	await _wait(0.6)
	await snap("respawn", "real", "sector reloaded after the death")
	return true


func s_game_over() -> bool:
	GameState.lives = 1
	_main()._refresh_hud()
	GameState.run_score = 84250
	await _wait(0.5)
	_player()._die()
	await _wait(0.6)
	await snap("ship_destroyed_game_over", "forced", "last life lost (Player._die by the tool)")
	await _until(func() -> bool: return _main() != null and _main()._game_over_layer != null, 6.0)
	await _wait(0.4)
	await snap("game_over", "real", "GAME OVER card with PLAY AGAIN / MAIN MENU")
	_allow_pause = true
	await tap_text("MAIN MENU")
	await _until(func() -> bool: return _start() != null, 6.0)
	_allow_pause = false
	await _wait(1.2)
	await snap("start_after_game_over", "real", "MAIN MENU from game over: RUN OVER panel (offline: not ranked)")
	await tap_text("CLOSE")
	await _wait(0.4)
	await snap("start_after_game_over_closed", "real", "after CLOSE")
	return true


func s_ending_victory() -> bool:
	await _enter_main(24, 0, 25)
	var m: Node = _main()
	_god = true
	m._spawner.set_process(false)
	m._begin_cutscene(CutsceneData.ENDING_KEY, true)
	await _until(func() -> bool: return _cutscene() != null, 5.0)
	var cs: Node = _cutscene()
	var beats: int = cs._beats.size() if cs != null else 0
	for i in beats:
		await _wait(1.6)
		await snap("ending_beat_%d" % (i + 1), "forced", "sector 24 + Main._begin_cutscene(ending) by the tool (beat %d of %d)" % [i + 1, beats])
		await tap_point(_vsize() * Vector2(0.5, 0.45))
	_allow_pause = true
	await _until(func() -> bool: return _cutscene() == null, 6.0)
	await _wait(1.2)
	await snap("victory_card", "real", "VICTORY card after the ending")
	_god = false
	await tap_text("CONTINUE")
	await _until(func() -> bool: return _start() != null, 6.0)
	_allow_pause = false
	await _wait(1.2)
	await snap("start_after_victory", "real", "start screen after the win (VICTORY panel)")
	return true


# ---- language set (tall only): start, settings, language list, shop, pause, game over

func l_start() -> bool:
	get_tree().change_scene_to_file(START_SCENE)
	await _until(func() -> bool: return _start() != null, 8.0)
	await _wait(1.2)
	await snap("start", "real", "fresh home, --lang=%s" % Lang.current)
	await tap_text("SETTINGS")
	await _wait(0.4)
	await snap("settings", "real", "")
	var lang_btn: Control = _find_button_prefix(get_tree().root, _tr("LANGUAGE: %s").split("%")[0])
	await tap_ctrl(lang_btn)
	await _wait(0.4)
	await snap("language_list", "real", "")
	await tap_last_text("BACK")
	await _wait(0.3)
	await tap_text("BACK")
	await _wait(0.3)
	await tap_text("LEADERBOARD")
	await _wait(0.4)
	await snap("leaderboard_offline", "real", "")
	await tap_last_text("BACK")
	await _wait(0.3)
	await tap_text("CO-OP")
	await _wait(0.4)
	await snap("coop_menu", "real", "")
	await tap_last_text("BACK")
	await _wait(0.3)
	return true


func l_shop() -> bool:
	await _enter_main(2, 0, 6, false)
	var m: Node = _main()
	GameState.money = 18450
	EventBus.money_changed.emit(GameState.money)
	await _wait(1.5)
	await snap("hud", "forced", "sector 2 entered by the tool, sector banner")
	m._spawner._spawn_starbase()
	var sb: Node = get_tree().get_first_node_in_group(&"starbases")
	var p: Node = _player()
	var vs: Vector2 = _vsize()
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.30)
	await _wait(0.5)
	await snap("starbase_arrival", "forced", "")
	await touch(p.position + Vector2(0, 40), true, 0)
	await drag(p.position + Vector2(0, 40), sb.position + Vector2(0, 120), 20, 0, false)
	await _until(func() -> bool: return _shop() != null, 6.0)
	await touch(sb.position + Vector2(0, 120), false, 0)
	await _wait(1.0)
	var shop: Node = _shop()
	if shop == null:
		_note_state_missing("shop_top", "shop did not open")
		return true
	await snap("shop_top", "real", "")
	var r: Rect2 = _canvas_rect(shop._scroll)
	await drag(r.get_center() + Vector2(0, r.size.y * 0.3), r.get_center() - Vector2(0, r.size.y * 0.3), 12)
	await _wait(1.0)
	await snap("shop_scrolled", "real", "")
	_allow_pause = true
	await tap_text("✕  LEAVE STARBASE", shop)
	await _wait(0.3)
	await snap("resume_countdown", "real", "")
	await _wait(3.2)
	_allow_pause = false
	return true


func l_pause_gameover() -> bool:
	_allow_pause = true
	var mc: Node = _mc()
	await tap_ctrl(mc._pause_btn if mc != null else null)
	await _wait(0.4)
	await snap("pause_menu", "real", "")
	await tap_text("RESUME")
	await _wait(0.3)
	_allow_pause = false
	GameState.lives = 1
	_god = false
	_player()._die()
	await _until(func() -> bool: return _main() != null and _main()._game_over_layer != null, 6.0)
	await _wait(0.4)
	await snap("game_over", "forced", "Player._die by the tool on the last life")
	_allow_pause = true
	await tap_text("MAIN MENU")
	await _until(func() -> bool: return _start() != null, 6.0)
	await _wait(1.0)
	await snap("start_after_game_over", "real", "")
	_allow_pause = false
	return true


# ---------------------------------------------------------------- staging helpers

func _enter_main(level: int, weapon: int, weapon_lvl: int, settle: bool = true) -> void:
	_god = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.current_level = level
	GameState.lives = 3
	GameState.money = 4250
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	GameState.clear_respawn()
	GameState.clear_carry()
	GameState.carry_active = true
	GameState.carry_hp = 20
	GameState.carry_max_shield = 2
	GameState.carry_shield = 2.0
	GameState.carry_max_torpedoes = 3
	GameState.carry_torpedo_count = 3
	GameState.carry_weapon_type = weapon
	GameState.carry_weapon_levels = {0: weapon_lvl, 1: maxi(1, weapon_lvl / 2), 2: maxi(1, weapon_lvl / 3)}
	GameState.carry_power_level = weapon_lvl
	GameState.carry_energy_cells = 2
	GameState.carry_speed_tier = 1
	var old: Node = get_tree().current_scene
	get_tree().change_scene_to_file(MAIN_SCENE)
	var mid: int = old.get_instance_id() if old != null else 0
	await _until(func() -> bool: return _main_changed(mid), 8.0)
	await _frames(2)
	_force_touch_layer()
	_god = true
	var vs: Vector2 = _vsize()
	await touch(vs * Vector2(0.5, 0.85), true, 0)
	await touch(vs * Vector2(0.5, 0.85), false, 0)
	if settle:
		# Let the 3 s sector banner fade so later forced events do not overlap it.
		await _wait(3.3)


## Desktop hides the touch layer; a phone always shows it. Same steps as
## scripts/tools/ShotDirector.gd (incl. the HUD shift Main makes on mobile).
func _force_touch_layer() -> void:
	var m: Node = _main()
	if m == null:
		return
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
			m._score_label.position.x -= 112.0
			m._high_score_label.position.x -= 112.0
			_touch_layer_forced = true


func _drop_pickups(m: Node, n: int) -> void:
	var vs: Vector2 = _vsize()
	var types: Array = [Pickup.Type.POWER_PHASER, Pickup.Type.MONEY, Pickup.Type.TORPEDO, Pickup.Type.POWER_BEAM, Pickup.Type.HEALTH_MEDIUM]
	for i in n:
		var pk: Area2D = Pickup.new()
		pk.type = types[i % types.size()]
		if pk.type == Pickup.Type.MONEY:
			pk.money_value = 50
		pk.position = Vector2(vs.x * (0.2 + 0.15 * i), vs.y * (0.30 + 0.04 * (i % 3)))
		m.add_child(pk)


func _drop_pickup_on_ship(m: Node, t: int) -> void:
	var p: Node = _player()
	var pk: Area2D = Pickup.new()
	pk.type = t
	pk.position = p.position + Vector2(0, -30)
	m.add_child(pk)


func _kill_enemies(n: int) -> void:
	var vs: Vector2 = _vsize()
	var k: int = 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if k >= n:
			break
		if not is_instance_valid(e) or e.is_in_group(&"bosses") or e.is_in_group(&"boss_parts"):
			continue
		if e.global_position.y < 40 or e.global_position.y > vs.y * 0.75:
			continue
		e.take_damage(99999)
		k += 1


# ---------------------------------------------------------------- input helpers

func _vsize() -> Vector2:
	return get_viewport().get_visible_rect().size


func _canvas_to_window(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p


func _canvas_rect(c: Control) -> Rect2:
	var xf: Transform2D = c.get_global_transform_with_canvas()
	return Rect2(xf.origin, c.size * xf.get_scale())


func touch(canvas_pos: Vector2, pressed: bool, idx: int = 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = _canvas_to_window(canvas_pos)
	Input.parse_input_event(ev)
	await _frames(2)


func drag(from: Vector2, to: Vector2, steps: int, idx: int = 0, press_release: bool = true) -> void:
	if press_release:
		await touch(from, true, idx)
	var last: Vector2 = from
	for i in range(1, steps + 1):
		var p: Vector2 = from.lerp(to, float(i) / steps)
		var ev := InputEventScreenDrag.new()
		ev.index = idx
		ev.position = _canvas_to_window(p)
		ev.relative = (p - last) * get_viewport().get_final_transform().get_scale()
		ev.velocity = ev.relative * 60.0
		Input.parse_input_event(ev)
		last = p
		await _frames(1)
	if press_release:
		await touch(to, false, idx)


func wheel(canvas_pos: Vector2, down: bool) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		ev.pressed = pressed
		ev.factor = 1.0
		ev.position = _canvas_to_window(canvas_pos)
		ev.global_position = ev.position
		Input.parse_input_event(ev)
	await _frames(1)


func tap_point(canvas_pos: Vector2, idx: int = 0) -> void:
	await touch(canvas_pos, true, idx)
	await touch(canvas_pos, false, idx)


func tap_ctrl(c: Control, idx: int = 0) -> void:
	if c == null or not is_instance_valid(c):
		push_error("QSHOT tap_ctrl: no control in state %s" % _state)
		_note("tap target missing")
		return
	await tap_point(_canvas_rect(c).get_center(), idx)
	await _frames(2)


func tap_text(key: String, under: Node = null) -> void:
	var b: Control = _find_button(under if under != null else get_tree().root, _tr(key), false)
	if b == null:
		push_error("QSHOT button '%s' not found in state %s" % [key, _state])
		_note("button '%s' not found" % key)
		return
	await tap_ctrl(b)


func tap_last_text(key: String) -> void:
	var b: Control = _find_button(get_tree().root, _tr(key), true)
	if b == null:
		push_error("QSHOT button '%s' not found in state %s" % [key, _state])
		_note("button '%s' not found" % key)
		return
	await tap_ctrl(b)


func tap_text_prefix(a: String, b: String) -> void:
	var c: Control = _find_button(get_tree().root, a, false)
	if c == null:
		c = _find_button(get_tree().root, b, false)
	await tap_ctrl(c)


func tap_line_edit() -> void:
	var e: LineEdit = _find_line_edit(get_tree().root)
	await tap_ctrl(e)


func clear_line_edit() -> void:
	var e: LineEdit = _find_line_edit(get_tree().root)
	if e != null:
		e.grab_focus()
		for i in e.text.length() + 2:
			await key(KEY_BACKSPACE, 0)


func type_text(s: String) -> void:
	for ch in s:
		await key(OS.find_keycode_from_string(ch.to_upper()) if ch != " " else KEY_SPACE, ch.unicode_at(0))


func key(code: int, uni: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.unicode = uni if pressed else 0
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(1)


# ---------------------------------------------------------------- tree helpers

func _tr(key: String) -> String:
	return TranslationServer.translate(key)


func _find_button(n: Node, text: String, last: bool) -> Control:
	var found: Control = null
	for c in _walk(n):
		if c is BaseButton and (c as Control).is_visible_in_tree() and "text" in c and str(c.text) == text:
			found = c
			if not last:
				return found
	return found


func _find_button_prefix(n: Node, prefix: String) -> Control:
	for c in _walk(n):
		if c is Button and (c as Control).is_visible_in_tree() and str(c.text).begins_with(prefix):
			return c
	return null


func _find_line_edit(n: Node) -> LineEdit:
	for c in _walk(n):
		if c is LineEdit and (c as Control).is_visible_in_tree():
			return c
	return null


func _find_scroll(n: Node) -> ScrollContainer:
	var found: ScrollContainer = null
	for c in _walk(n):
		if c is ScrollContainer and (c as Control).is_visible_in_tree():
			found = c
	return found


func _all_labels(n: Node) -> Array:
	var out: Array = []
	for c in _walk(n):
		if c is Label:
			out.append(c)
	return out


func _walk(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c == self:
			continue
		out.append(c)
		out.append_array(_walk(c))
	return out


func _main_changed(old_id: int) -> bool:
	var m: Node = _main()
	return m != null and m.get_instance_id() != old_id


func _boss_entered(bid: int) -> bool:
	var b: Object = instance_from_id(bid)
	return b == null or not is_instance_valid(b) or b._entry_done


func _main() -> Node:
	var cs: Node = get_tree().current_scene
	if cs != null and is_instance_valid(cs) and "_spawner" in cs and "_pause_layer" in cs:
		return cs
	return null


func _start() -> Node:
	var cs: Node = get_tree().current_scene
	if cs != null and is_instance_valid(cs) and cs is StartScreen and cs._online_ui != null:
		return cs
	return null


func _player() -> Node:
	return get_tree().get_first_node_in_group(&"player")


func _mc() -> Node:
	var m: Node = _main()
	if m == null:
		return null
	for c in m.get_children():
		if c is MobileControls:
			return c
	return null


func _cutscene() -> Node:
	var m: Node = _main()
	if m == null:
		return null
	for c in m.get_children():
		if c is Cutscene and is_instance_valid(c) and not c.is_queued_for_deletion():
			return c
	return null


func _shop() -> Node:
	for c in get_tree().root.get_children():
		if c is CanvasLayer and "_scroll" in c and "player_ref" in c and not c.is_queued_for_deletion():
			return c
	return null


# ---------------------------------------------------------------- capture

func _section(s: String) -> void:
	_state = s
	_last_progress_ms = Time.get_ticks_msec()
	print("QSHOT_SECTION ", s)


var _pending_notes: Array = []

func _note(t: String) -> void:
	_pending_notes.append(t)


func _note_state_missing(state: String, why: String) -> void:
	manifest.append({"state": state, "how": "not reached", "note": why, "file": "", "w": 0, "h": 0, "ok": false, "section": _state})
	print("QSHOT_MISSING %s: %s" % [state, why])


func snap(state: String, how: String, note: String) -> void:
	_last_progress_ms = Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	_n += 1
	var fname: String = "%02d_%s.jpg" % [_n, state]
	var ok: bool = img.get_size() == want
	var err: int = img.save_jpg(out_dir.path_join(fname), 0.88)
	var notes: Array = _pending_notes.duplicate()
	_pending_notes.clear()
	if _god and how != "real":
		notes.append("hull kept full by the tool")
	var entry: Dictionary = {
		"n": _n, "state": state, "how": how, "note": note, "file": fname,
		"w": img.get_width(), "h": img.get_height(), "ok": ok and err == OK,
		"section": _state, "lang": Lang.current, "issues": notes,
		"touch_layer_forced": _touch_layer_forced and _main() != null,
		"visible": "%dx%d" % [int(_vsize().x), int(_vsize().y)],
	}
	manifest.append(entry)
	print("QSHOT_SNAP %s %dx%d %s" % [fname, img.get_width(), img.get_height(), "OK" if entry.ok else "SIZE/SAVE MISMATCH"])
	_write_manifest()


func _write_manifest() -> void:
	var f := FileAccess.open(out_dir.path_join("manifest.json"), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"size": size_name, "want": [want.x, want.y], "set": set_name,
		"lang": Lang.current, "user_data_dir": OS.get_user_data_dir(), "notes": _notes_global,
		"frames": manifest}, "  "))


func _wait(sec: float) -> void:
	_last_progress_ms = Time.get_ticks_msec()
	await get_tree().create_timer(sec, true, false, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _until(cond: Callable, timeout: float) -> bool:
	var t0: int = Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > int(timeout * 1000.0):
			push_error("QSHOT wait timed out in state %s" % _state)
			_note("wait timed out")
			return false
		await get_tree().process_frame
	return true
