extends Node
## Quality-pass screen capture director (dev only, never shipped).
## Drives the real game through every screen and state it can reach and saves
## one JPEG per state plus a manifest.json for qshot_sheets.py.
##
## Rebuilt 27/11 for the UI kit screens (SbKit): controls are found by NODE NAME
## (or kit type) wherever the screens name them, so a text change or another
## language does not break a tap. Text is only a fallback.
##
## File names: a state that also exists in the baseline capture
## (docs/quality/baseline) keeps the baseline number (NN_<state>.jpg), so
## before/after frames line up by name. New states are numbered after the last
## baseline number, in capture order.
##
## Started by res://scenes/tools/quality/QShotRun.tscn. User args:
##   --qshot=small|tall|tablet   size preset (750x1334, 1290x2796, 2048x2732)
##   --qshot_out=/abs/dir        where frames + manifest.json go (one folder per size/set)
##   --qshot_set=main|lang       main = every state; lang = start/settings/shop/pause/game over only
##   --lang=de                   (read by the Lang autoload, not saved) for the lang set
##   --qshot_only=s_a,s_b        DEV: run only those sections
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
## Baseline state order (docs/quality/baseline/screens/<size>/manifest.json): number = index + 1.
const BASE_MAIN: Array = ["boot_splash_mascot", "boot_splash_wordmark", "boot_loader_title", "start_first_launch",
	"first_launch_name_prompt", "name_prompt_too_short", "name_prompt_bad_chars", "name_prompt_no_connection", "settings",
	"settings_rows_toggled", "language_list", "language_list_scrolled", "leaderboard_offline", "leaderboard_loading",
	"leaderboard_empty", "leaderboard_populated", "report_name_dialog", "report_no_connection", "leaderboard_week_offline",
	"challenge_code_entry", "challenge_code_too_short", "challenge_code_no_connection", "challenge_found",
	"pilot_name_prompt", "coop_menu", "coop_play_now_searching", "coop_error_unreachable", "coop_creating_room",
	"coop_join_code", "coop_join_code_too_short", "coop_joining_room", "coop_join_error", "coop_join_code_with_scan",
	"coop_friend_room_code_qr", "coop_room_waiting", "coop_room_starting", "coop_pilot_found", "coop_no_pilot_found",
	"coop_error_not_found", "coop_error_started", "coop_error_version", "coop_error_busy", "coop_error_rate_limited",
	"coop_error_other", "coop_error_room_unreachable", "coop_error_room_lost", "run_over_ranked_challenge_beaten",
	"run_over_queued_challenge_short", "run_over_victory_sending", "start_menu_slide_out", "intro_beat_1", "intro_beat_2",
	"intro_beat_3", "intro_beat_4", "hud_sector1_start", "hud_steering_finger", "hud_midfight_pickups", "hud_combo_callout",
	"hud_pickup_popup", "wheel_beam_held", "wheel_missile_held", "torpedo_in_flight", "torpedo_blast", "joystick_active",
	"hud_low_health", "pause_menu", "after_resume", "warp_sector_complete", "warp_curtain", "sector2_entry",
	"starbase_arrival", "shop_top", "shop_just_bought", "shop_scrolled", "shop_scrolled_bottom", "shop_cannot_afford",
	"shop_maxed_items", "resume_countdown_after_shop", "resume_countdown_go", "start_with_continue", "continue_countdown",
	"start_ios_layout", "boss_entry", "boss_fight_bar", "boss_phase2_banner", "boss_enraged_banner", "boss_destroyed",
	"boss_destroyed_after", "boss_shell_plates", "miniboss", "red_alert_meteor", "meteor_field", "red_alert_mega_asteroid",
	"mega_asteroid", "act1_story_beat_1", "act1_story_beat_2", "act1_story_beat_3", "sector6_after_story",
	"ship_destroyed_lives_left", "ship_destroyed_late", "respawn", "ship_destroyed_game_over", "game_over",
	"start_after_game_over", "start_after_game_over_closed", "ending_beat_1", "ending_beat_2", "ending_beat_3",
	"victory_card", "start_after_victory"]
const BASE_LANG: Array = ["start", "settings", "language_list", "leaderboard_offline", "coop_menu", "hud",
	"starbase_arrival", "shop_top", "shop_scrolled", "resume_countdown", "pause_menu", "game_over", "start_after_game_over"]
## States added after the baseline, in a fixed order so their numbers (111.. / 14..) do not move when one is missing.
const NEW_MAIN: Array = ["exit_confirm", "settings_motion_tips_toggled", "start_full_menu", "leaderboard_scrolled_pinned",
	"leaderboard_week_me_off_list", "coop_play_now_waiting", "coop_creating_room_waiting", "guide_drag_to_move",
	"guide_hold_to_fire", "hud_firing_wheel_held", "guide_torpedo", "guide_switch_guns", "hud_low_hull_warning",
	"sector_tally", "guide_fly_here_to_shop", "guide_shop_buy", "shop_need_more_tapped", "new_game_confirm",
	"boss_sector_banner"]
const NEW_LANG: Array = ["start_full_menu", "guide_in_play", "guide_shop_buy", "shop_cannot_afford"]
## Guide ids (Main.GUIDE_*, StarbaseShop.COACH_ID) -> state name.
const GUIDE_STATES: Dictionary = {"hud_move": "guide_drag_to_move", "hud_fire": "guide_hold_to_fire",
	"hud_torpedo": "guide_torpedo", "hud_switch": "guide_switch_guns", "hud_shop": "guide_fly_here_to_shop",
	"shop_buy": "guide_shop_buy"}

var size_name: String = "small"
var want: Vector2i = Vector2i(750, 1334)
var out_dir: String = ""
var set_name: String = "main"
var manifest: Array = []
var _n: int = 0
var _next_new: int = 0
var _used: Dictionary = {}
var _state: String = ""
var _last_progress_ms: int = 0
## While false, a pause overlay opened by focus loss is closed straight away.
var _allow_pause: bool = false
## Keep the ship's hull full (marked in the manifest while on).
var _god: bool = false
var _touch_layer_forced: bool = false
var _notes_global: Array = []
var _only: PackedStringArray = PackedStringArray()
var _focus_pauses: int = 0


## Lobby client that never opens a socket and never answers (waiting screens).
class HangApi extends LobbyApi:
	func call_api(_path: String, _body: Dictionary) -> Dictionary:
		await get_tree().create_timer(600.0).timeout
		return {}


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
	_next_new = (BASE_LANG.size() if set_name == "lang" else BASE_MAIN.size()) + 1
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
		_focus_pauses += 1
		print("QSHOT auto-closed a focus-out pause in state ", _state)
	if _god:
		var p: Node = _player()
		if p != null:
			p.hp = p.max_hp


# ---------------------------------------------------------------- run

func _run() -> void:
	await _setup_window()
	var sections: Array = ["s_boot", "s_first_launch", "s_settings", "s_reveal", "s_online", "s_coop",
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
	if _focus_pauses > 0:
		_notes_global.append("%d pause(s) opened by window focus loss were closed by the tool (test noise)" % _focus_pauses)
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
	await snap("start_first_launch", "real", "Start screen on a fresh home: staged reveal shows NEW GAME, EXIT and the gear only (LEADERBOARD and CO-OP come after the first finished run)")
	var ss: Node = _start()
	# The welcome prompt only opens when online (release builds); debug builds skip it.
	ss._online_ui.open_name_prompt(Callable(), true)
	await _wait(0.5)
	await snap("first_launch_name_prompt", "forced", "open_name_prompt(first_time=true): shown once on first launch in release builds only (Online.should_ask_name is false in debug)")
	await tap_name("SaveButton")
	await _wait(0.3)
	await snap("name_prompt_too_short", "real", "SAVE tapped with an empty name")
	await tap_name("NameEdit")
	await type_text("bad name!")
	await tap_name("SaveButton")
	await _wait(0.3)
	await snap("name_prompt_bad_chars", "real", "typed 'bad name!' + SAVE")
	await clear_line_edit()
	await type_text("ACE_PILOT")
	await tap_name("SaveButton")
	await _wait(0.6)
	await snap("name_prompt_no_connection", "real", "valid name + SAVE, offline debug build answers No connection")
	await tap_name("LaterButton")
	await _wait(0.5)
	# EXIT quits at once; the LEAVE THE GAME? confirm belongs to Android back / Escape on the start screen.
	await key(KEY_ESCAPE, 0)
	await _wait(0.5)
	var how := "real"
	if SbKit.top_popup() == null:
		_start()._confirm_exit()
		how = "forced"
		await _wait(0.5)
	await snap("exit_confirm", how, "Escape (Android back) on the start screen: LEAVE THE GAME? confirm (KEEP PLAYING tapped after)" if how == "real" else "StartScreen._confirm_exit() (Escape key did not open it)")
	await tap_name("StayButton")
	await _wait(0.4)
	return true


func s_settings() -> bool:
	await tap_name("SettingsButton")
	await _wait(0.6)
	await snap("settings", "real", "gear icon (top right) opens the SETTINGS popup")
	for b in ["SideButton", "JoystickButton", "VibrationButton", "StatsButton"]:
		await tap_name(b)
	await _wait(0.4)
	await snap("settings_rows_toggled", "real", "side, joystick, vibration, play stats rows tapped once each")
	for b in ["ReduceMotionButton", "TipsButton"]:
		await tap_name(b)
	await _wait(0.4)
	await snap("settings_motion_tips_toggled", "real", "the two new switches tapped: REDUCE MOTION on, TIPS off")
	for b in ["SideButton", "JoystickButton", "VibrationButton", "StatsButton", "ReduceMotionButton", "TipsButton"]:
		await tap_name(b)
	await _wait(0.2)
	if not SbPrefs.tips_on() or SbPrefs.reduce_motion():
		_notes_global.append("settings rows did not toggle back (tips %s, reduce motion %s)" % [SbPrefs.tips_on(), SbPrefs.reduce_motion()])
	await tap_name("LanguageButton")
	await _wait(0.6)
	await snap("language_list", "real", "SETTINGS > LANGUAGE picker, top")
	var sc: ScrollContainer = _find_named(get_tree().root, "LanguageScroll") as ScrollContainer
	if sc != null:
		var r: Rect2 = _canvas_rect(sc)
		await drag(r.get_center() + Vector2(0, r.size.y * 0.35), r.get_center() - Vector2(0, r.size.y * 0.35), 14)
		await _wait(0.5)
		if sc.scroll_vertical == 0:
			_note("touch drag did not scroll the language list; scrolled with mouse wheel events instead")
			for i in 12:
				await wheel(r.get_center(), true)
			await _wait(0.4)
		await snap("language_list_scrolled", "real", "picker scrolled down by a touch drag on the list")
	else:
		_note_state_missing("language_list_scrolled", "no LanguageScroll node")
	await tap_name("CloseButton")	# language popup (top)
	await _wait(0.4)
	await tap_name("CloseButton")	# settings popup
	await _wait(0.5)
	return true


## LEADERBOARD and CO-OP are hidden on a fresh home until a run is finished. Show the whole menu now
## (as for a player who has played before) so the online and co-op screens can be reached by taps.
func s_reveal() -> bool:
	SbPrefs.set_value("menu_stage", "full")
	get_tree().change_scene_to_file(START_SCENE)
	await _until(func() -> bool: return _start() != null, 8.0)
	await _wait(1.2)
	await snap("start_full_menu", "forced", "SbPrefs menu_stage set to full + start screen reopened: LEADERBOARD (NEW badge) and CO-OP shown")
	return true


func _reset_start_overlays() -> void:
	var ss: Node = _start()
	if ss == null:
		return
	ss._online_ui.close()
	ss._coop_ui.close_lobby()
	await _wait(0.4)


func s_online() -> bool:
	await _reset_start_overlays()
	await tap_name("LeaderboardButton")
	await _wait(0.7)
	await snap("leaderboard_offline", "real", "debug build is offline: Online.board() answers no connection at once")
	var ui: Node = _start()._online_ui
	ui._board_state("loading", _tr("Loading all time..."))
	await _wait(0.4)
	await snap("leaderboard_loading", "forced", "OnlineUI._board_state(loading) (offline answers before a frame is drawn)")
	ui._board_result("all", {"success": true, "rows": []})
	await _wait(0.4)
	await snap("leaderboard_empty", "forced", "OnlineUI._board_result(all, no rows)")
	ui._board_result("all", _fake_board(true))
	await _wait(0.6)
	await snap("leaderboard_populated", "forced", "OnlineUI._board_result with fake rows (no network), incl. long name and own row")
	var bs: Control = _find_named(ui._root, "BoardScroll")
	if bs != null:
		var r: Rect2 = _canvas_rect(bs)
		await drag(r.get_center() + Vector2(0, r.size.y * 0.35), r.get_center() - Vector2(0, r.size.y * 0.35), 14)
		await _wait(0.5)
		await snap("leaderboard_scrolled_pinned", "real", "touch drag up on the list: own row pinned at the bottom while scrolled away")
		await drag(r.get_center() - Vector2(0, r.size.y * 0.4), r.get_center() + Vector2(0, r.size.y * 0.4), 14)
		await _wait(0.4)
	var row1: Node = _find_named(ui._root, "Row1")
	var flag: Control = _find_named(row1, "ReportFlag") if row1 != null else null
	await tap_ctrl(flag)
	await _wait(0.5)
	await snap("report_name_dialog", "real", "report flag on the NovaQueen row tapped -> REPORT NAME")
	await tap_name("ReportButton")
	await _wait(0.6)
	await snap("report_no_connection", "real", "REPORT tapped, offline answer")
	await tap_name("CancelButton")
	await _wait(0.6)
	await tap_name("TabWeek")
	await _wait(0.5)
	await snap("leaderboard_week_offline", "real", "THIS WEEK tab, offline")
	ui._board_result("week", _fake_board(false))
	ui._set_tabs("week")
	await _wait(0.6)
	await snap("leaderboard_week_me_off_list", "forced", "fake week board, own rank 1234 not in the list (pinned own row)")
	await tap_name("EnterChallengeCodeButton")
	await _wait(0.5)
	await snap("challenge_code_entry", "real", "")
	await tap_name("FindButton")
	await _wait(0.4)
	await snap("challenge_code_too_short", "real", "FIND with an empty code")
	await tap_name("CodeEdit")
	await type_text("abc123")
	await tap_name("FindButton")
	await _wait(0.6)
	await snap("challenge_code_no_connection", "real", "typed abc123 + FIND, offline")
	ui.open_code_entry()
	await _wait(0.4)
	var edit: LineEdit = _find_named(ui._root, "CodeEdit") as LineEdit
	var msg: Label = _find_named(ui._root, "Message") as Label
	var holder: VBoxContainer = _find_named(ui._root, "FoundHolder") as VBoxContainer
	var find_btn: Button = _find_named(ui._root, "FindButton") as Button
	if edit != null and msg != null and holder != null:
		edit.text = "ABC123"
		ui._challenge_found(holder, msg, "ABC123", {"name": "NovaQueen", "score": 1284500, "sector": 24}, find_btn)
	await _wait(0.5)
	await snap("challenge_found", "forced", "OnlineUI._challenge_found with a fake server answer (needs the server)")
	ui.close()
	await _wait(0.4)
	await tap_name("LeaderboardButton")
	await _wait(0.5)
	await tap_name("PilotNameButton")
	await _wait(0.5)
	await snap("pilot_name_prompt", "real", "PILOT NAME from the leaderboard (not the first-launch variant)")
	await tap_name("CancelButton")
	await _wait(0.4)
	await tap_name("BackButton")
	await _wait(0.5)
	return true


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


func s_coop() -> bool:
	await _reset_start_overlays()
	await tap_name("CoopButton")
	await _wait(0.6)
	await snap("coop_menu", "real", "")
	await tap_name("PlayNowButton")
	await _frames(2)
	await snap("coop_play_now_searching", "real", "first frame after PLAY NOW (no lobby on 127.0.0.1:24600)")
	await _wait(1.5)
	await snap("coop_error_unreachable", "real", "no local lobby: co-op needs the internet")
	await tap_name("BackButton")
	await _wait(0.5)
	await tap_name("PlayWithAFriendButton")
	await _frames(2)
	await snap("coop_creating_room", "real", "first frame after PLAY WITH A FRIEND")
	await _wait(1.5)
	await tap_name("BackButton")
	await _wait(0.5)
	await tap_name("JoinWithCodeButton")
	await _wait(0.5)
	await snap("coop_join_code", "real", "desktop: no SCAN button (camera_available() is phones only)")
	await tap_name("JoinButton")
	await _wait(0.4)
	await snap("coop_join_code_too_short", "real", "JOIN with an empty code")
	await tap_name("CodeEdit")
	await type_text("k7q2zx")
	await tap_name("JoinButton")
	await _frames(2)
	await snap("coop_joining_room", "real", "first frame after JOIN with a code")
	await _wait(1.5)
	await snap("coop_join_error", "real", "no local lobby")
	var co: Node = _start()._coop_ui
	# Waiting screens: a lobby client that never answers (no socket), the screens are the game's.
	var real_api: Node = co.api
	var hang := HangApi.new()
	co.remove_child(real_api)
	co.api = hang
	co.add_child(hang)
	co._play_now()
	await _wait(1.3)
	await snap("coop_play_now_waiting", "forced", "PLAY NOW with a lobby client that never answers: waiting art + tips")
	co._play_friend()
	await _wait(1.0)
	await snap("coop_creating_room_waiting", "forced", "PLAY WITH A FRIEND with a lobby client that never answers")
	co._leave_room()
	co._gen += 1
	co.remove_child(hang)
	hang.queue_free()
	co.api = real_api
	co.add_child(real_api)
	co.scan_on_desktop = true
	co._join_screen()
	await _wait(0.5)
	await snap("coop_join_code_with_scan", "forced", "scan_on_desktop = true shows SCAN QR CODE as on a phone (scan screen itself not opened: it would start the Mac camera)")
	co.scan_on_desktop = false
	co._code = "K7Q2ZX"
	co._friend_screen()
	await _wait(0.7)
	await snap("coop_friend_room_code_qr", "forced", "room code K7Q2ZX + invite QR + WAITING FOR YOUR FRIEND (needs the lobby)")
	co._room_screen(_tr("PLAY WITH A FRIEND"), _tr("WAITING FOR YOUR FRIEND..."))
	co._names.text = _tr("%s  (YOU)") % "ACE_PILOT" + "\n..."
	await _wait(0.8)
	await snap("coop_room_waiting", "forced", "room screen, one pilot + ...")
	co._names.text = _tr("%s  (YOU)") % "ACE_PILOT" + "\nNovaQueen"
	co._status.text = _tr("STARTING IN %d") % 3
	await _wait(0.5)
	await snap("coop_room_starting", "forced", "partner present, STARTING IN 3")
	co._room_screen(_tr("PILOT FOUND"), _tr("JOINING..."))
	await _wait(0.5)
	await snap("coop_pilot_found", "forced", "PLAY NOW match screen")
	co._not_found_screen()
	await _wait(0.5)
	await snap("coop_no_pilot_found", "forced", "PLAY NOW gave up")
	for e in ["not_found", "started", "version", "busy", "rate_limited", "other"]:
		co._error(co._api_error({"error": e}))
		await _wait(0.4)
		await snap("coop_error_" + e, "forced", "CoopLobbyUI._error(_api_error(%s))" % e)
	co._error(_tr("Could not reach the room."))
	await _wait(0.4)
	await snap("coop_error_room_unreachable", "forced", "")
	co._error(_tr("Lost the connection to the room."))
	await _wait(0.4)
	await snap("coop_error_room_lost", "forced", "")
	co.close_lobby()
	await _wait(0.4)
	return true


func s_last_run() -> bool:
	await _reset_start_overlays()
	var ui: Node = _start()._online_ui
	GameState.last_run = {"score": 412300, "sector": 15, "won": false, "ranked": true, "token": "x", "rank_all": 4, "rank_week": 1, "challenge_name": "NovaQueen", "challenge_target": 380000}
	ui.open_last_run()
	await _wait(1.2)
	await snap("run_over_ranked_challenge_beaten", "forced", "end-of-run panel with fake ranked result (needs the server)")
	GameState.last_run = {"score": 12840, "sector": 3, "won": false, "ranked": false, "token": "x", "queued": true, "challenge_name": "NovaQueen", "challenge_target": 380000}
	ui.open_last_run()
	await _wait(1.2)
	await snap("run_over_queued_challenge_short", "forced", "offline queued + challenge missed")
	GameState.last_run = {"score": 1284500, "sector": 24, "won": true, "ranked": false, "token": "x"}
	ui.open_last_run()
	await _wait(1.2)
	await snap("run_over_victory_sending", "forced", "VICTORY! panel while the score is sending")
	GameState.last_run = {}
	ui.close()
	await _wait(0.5)
	return true


func s_new_game_intro() -> bool:
	await tap_name("NewGameButton")
	# 28/11: a new player gets the controls guide first; GOT IT goes on with NEW GAME.
	await _until(func() -> bool: return _find_named(get_tree().root, "GotItButton") != null, 2.0)
	if _find_named(get_tree().root, "GotItButton") != null:
		await _wait(0.4)
		await snap("controls_guide_first_run", "real", "first NEW GAME of a new player: the HOW TO PLAY controls guide (GOT IT tapped after)")
		await tap_name("GotItButton")
	await _wait(0.25)
	await snap("start_menu_slide_out", "real", "0.25 s into the NEW GAME slide-out (no saved run: no confirm)")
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
	# First-run guide 1: DRAG TO MOVE (a second into play, no input yet).
	await _guide_snap("hud_move", 4.0, "real", "first run, no input yet: the game's own one-time guide")
	# One finger on the playfield steers the ship (fire mode HOLD: no shots without the wheel).
	await touch(vs * Vector2(0.5, 0.82), true, 0)
	await drag(vs * Vector2(0.5, 0.82), vs * Vector2(0.42, 0.80), 6, 0, false)
	var t0: int = Time.get_ticks_msec()
	await _guide_snap("hud_fire", 4.0, "real", "ship dragged (closes DRAG TO MOVE), finger still down, nothing fired yet")
	await _wait(maxf(0.2, 3.0 - (Time.get_ticks_msec() - t0) / 1000.0))
	await snap("hud_steering_finger", "real", "finger held on the playfield (finger ring); fire mode HOLD, so no shots")
	var mc: Node = _mc()
	if mc != null and mc._pad != null:
		await touch(mc._pad_centers[0], true, 1)
		await _wait(0.8)
		await snap("hud_firing_wheel_held", "real", "second finger on the P wedge of the fire wheel: ship fires, HOLD HERE TO FIRE closes")
	_god = true
	for i in 3:
		m._spawner._spawn_wave()
		await _wait(0.6)
	_drop_pickups(m, 5)
	await _wait(1.0)
	await snap("hud_midfight_pickups", "forced", "3 waves + 5 pickups spawned by the tool, hull kept full, P wedge held")
	_kill_enemies(6)
	await _wait(0.35)
	await snap("hud_combo_callout", "forced", "6 enemies killed in one go by the tool -> combo callout + coins")
	_drop_pickup_on_ship(m, Pickup.Type.POWER_PHASER)
	await _wait(0.5)
	await snap("hud_pickup_popup", "forced", "power pickup dropped on the ship -> POWER UP! popup")
	if mc != null and mc._pad != null:
		await touch(mc._pad_centers[0], false, 1)
		await _wait(0.2)
	# Guide 3: torpedo (needs a torpedo and a busy screen; the kit allows 2 new guides per session).
	var p: Node = _player()
	p.torpedo_count = 3
	SbCoach.session_new = 0
	for i in 2:
		m._spawner._spawn_wave()
	await _guide_snap("hud_torpedo", 9.0, "forced", "guide budget reset (SbCoach.session_new = 0), torpedoes set to 3, 2 waves spawned: the game offers the torpedo guide")
	if mc != null and mc._torpedo_btn != null:
		await tap_ctrl(mc._torpedo_btn, 2)
		await _wait(0.35)
		await snap("torpedo_in_flight", "real", "torpedo button tapped (ammo set to 3 by the tool)")
		await tap_ctrl(mc._torpedo_btn, 2)
		await _wait(0.12)
		await snap("torpedo_blast", "real", "second tap detonates")
	# Weapon wheel: hold the beam wedge with a second finger, then slide to missiles.
	if mc != null and mc._pad != null:
		var bpos: Vector2 = mc._pad_centers[1]
		await touch(bpos, true, 1)
		await _wait(0.7)
		await snap("wheel_beam_held", "real", "second finger holding the B wedge of the fire wheel")
		SbCoach.session_new = 0
		await _guide_snap("hud_switch", 3.0, "forced", "guide budget reset; phaser powered up, beam held: SLIDE TO SWITCH GUNS")
		await drag(bpos, mc._pad_centers[2], 6, 1, false)
		await _wait(0.6)
		await snap("wheel_missile_held", "real", "same finger slid to the M wedge")
		await touch(mc._pad_centers[2], false, 1)
		await _wait(0.3)
	await touch(vs * Vector2(0.42, 0.80), false, 0)
	await _wait(0.3)
	if mc != null and mc._joystick != null and mc._joystick.is_visible_in_tree():
		var jr: Rect2 = _canvas_rect(mc._joystick)
		await touch(jr.get_center(), true, 3)
		await drag(jr.get_center(), jr.get_center() + Vector2(jr.size.x * 0.25, -jr.size.y * 0.2), 6, 3, false)
		await _wait(0.6)
		await snap("joystick_active", "real", "thumb on the mini-map joystick")
		await touch(jr.get_center() + Vector2(jr.size.x * 0.25, -jr.size.y * 0.2), false, 3)
	else:
		_note_state_missing("joystick_active", "no visible joystick node")
	_god = false
	p.hp = maxi(1, int(p.max_hp * 0.28))
	if "shield" in p:
		p.shield = 0.0
	await _wait(0.6)
	await snap("hud_low_hull_warning", "forced", "hull set to 28% (just under the 30% warning line), shield 0: red edge pulse + gauge")
	p.hp = maxi(1, int(p.max_hp * 0.15))
	await _wait(0.6)
	await snap("hud_low_health", "forced", "hull set to 15%, shield 0")
	p.hp = p.max_hp
	_god = true
	_allow_pause = true
	await tap_ctrl(mc._pause_btn if mc != null else null)
	await _wait(0.5)
	await snap("pause_menu", "real", "touch on the pause button")
	await tap_name("ResumeButton")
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
	await _wait(0.4)
	await snap("sector_tally", "forced", "COINS THIS SECTOR tally counted up under WARPING TO SECTOR 2")
	await _wait(0.4)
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
	SbCoach.session_new = 0
	m._spawner._spawn_starbase()
	var sb: Node = get_tree().get_first_node_in_group(&"starbases")
	if sb == null:
		_note_state_missing("starbase_arrival", "starbase did not spawn")
		return true
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.30)
	p.position = Vector2(vs.x * 0.5, vs.y * 0.80)
	p._target_position = p.position
	await _wait(0.6)
	await snap("starbase_arrival", "forced", "starbase spawned + placed mid-screen by the tool, money set to 18,450")
	await _guide_snap("hud_shop", 3.0, "forced", "guide budget reset; first starbase on screen: FLY HERE TO SHOP")
	# Fly into it with a real finger.
	await touch(p.position + Vector2(0, 40), true, 0)
	await drag(p.position + Vector2(0, 40), sb.position + Vector2(0, 120), 20, 0, false)
	await _until(func() -> bool: return _shop() != null, 6.0)
	await touch(sb.position + Vector2(0, 120), false, 0)
	await _wait(0.6)
	var shop: Node = _shop()
	if shop == null:
		_note_state_missing("shop_top", "shop did not open on docking")
		return true
	await snap("shop_top", "real", "ship steered into the starbase by touch; the suggested card is first (yellow BUY)")
	await _guide_snap("shop_buy", 3.0, "real", "the shop's one-time guide on the suggested BUY")
	var sug: StringName = shop._suggested
	var buy: Control = _find_named(shop, "ShopBuy_%s" % sug) if sug != &"" else null
	if buy == null:
		buy = _first_buy(shop, "buy")
	await tap_ctrl(buy)
	await _wait(0.6)
	await snap("shop_just_bought", "real", "suggested BUY (%s) tapped" % sug)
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
	await _wait(1.6)
	await snap("shop_cannot_afford", "forced", "money set to 35 and the shop refreshed: NEED N MORE on the cards")
	var need: Control = _first_buy(shop, "need")
	if need != null:
		await tap_ctrl(need)
		await _wait(0.6)
		await snap("shop_need_more_tapped", "real", "a NEED N MORE card's button tapped: the keeper's not-enough-coins answer")
	else:
		_note_state_missing("shop_need_more_tapped", "no visible NEED card")
	p.max_shield = 6
	p.speed_tier = 3
	p.torpedo_tier = 3
	GameState.money = 18450
	shop._refresh_all()
	await _wait(1.6)
	await snap("shop_maxed_items", "forced", "shield 6, engine tier 3, warhead 3 set by the tool -> maxed cards")
	_allow_pause = true
	await tap_name("LeaveButton", shop)
	await _wait(0.3)
	await snap("resume_countdown_after_shop", "real", "LEAVE (footer) -> GET READY 3-2-1")
	await _wait(2.2)
	await snap("resume_countdown_go", "real", "end of the countdown")
	await _wait(1.0)
	_allow_pause = false
	return true


## The first visible BUY button of a card in the given look ("suggest", "buy", "need") inside the list.
func _first_buy(shop: Node, look: String) -> Control:
	var lr: Rect2 = shop._scroll.get_global_rect()
	for row in shop._item_rows:
		var b: Control = row.get("button")
		if b != null and str(row.get("look", "")) == look and b.is_visible_in_tree() and lr.encloses(b.get_global_rect()):
			return b
	return null


func s_continue() -> bool:
	_allow_pause = true
	var mc: Node = _mc()
	await tap_ctrl(mc._pause_btn if mc != null else null)
	await _wait(0.5)
	await tap_name("MainMenuButton")
	await _until(func() -> bool: return _start() != null, 6.0)
	_allow_pause = false
	await _wait(1.2)
	await snap("start_with_continue", "real", "PAUSE > MAIN MENU: saved run, CONTINUE: SECTOR n primary, best score row")
	await tap_name("NewGameButton")
	await _wait(0.6)
	await snap("new_game_confirm", "real", "NEW GAME with a saved run: START A NEW GAME? confirm (KEEP MY RUN tapped after)")
	await tap_name("KeepRunButton")
	await _wait(0.5)
	await tap_name("ContinueButton")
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
	await snap("start_ios_layout", "forced", "GameState.app_can_quit = false (as on iOS): no EXIT")
	GameState.app_can_quit = was
	return true


func s_boss() -> bool:
	await _enter_main(4, 0, 8, false)
	await _wait(0.5)
	await snap("boss_sector_banner", "forced", "jumped to sector 4: sector banner with BOSS AHEAD!")
	await _wait(2.8)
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
		await snap("boss_phase2_banner", "forced", "boss hp cut to 60% -> phase banner")
		await _wait(1.5)
		b.take_damage(int(b.hp - b.max_hp * 0.3))
		await _wait(0.4)
		await snap("boss_enraged_banner", "forced", "boss hp cut to 30% -> ENRAGED!")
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
	await _wait(1.3)
	await snap("game_over", "real", "GAME OVER card (score, coins kept, one tip, PLAY AGAIN / MAIN MENU)")
	_allow_pause = true
	await tap_name("MainMenuButton")
	await _until(func() -> bool: return _start() != null, 6.0)
	_allow_pause = false
	await _wait(1.4)
	await snap("start_after_game_over", "real", "MAIN MENU from game over: RUN OVER panel (offline: not ranked)")
	await tap_name("CloseButton")
	await _wait(0.6)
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
	await _wait(1.6)
	await snap("victory_card", "real", "VICTORY card after the ending")
	_god = false
	await tap_name("VictoryContinue")
	await _until(func() -> bool: return _start() != null, 6.0)
	_allow_pause = false
	await _wait(1.4)
	await snap("start_after_victory", "real", "start screen after the win (VICTORY panel)")
	return true


# ---- language set (tall only): start, settings, language list, leaderboard, co-op, shop, pause, game over

func l_start() -> bool:
	get_tree().change_scene_to_file(START_SCENE)
	await _until(func() -> bool: return _start() != null, 8.0)
	await _wait(1.2)
	await snap("start", "real", "fresh home, --lang=%s (reduced first-launch menu)" % Lang.current)
	await tap_name("SettingsButton")
	await _wait(0.6)
	await snap("settings", "real", "")
	await tap_name("LanguageButton")
	await _wait(0.6)
	await snap("language_list", "real", "")
	await tap_name("CloseButton")
	await _wait(0.4)
	await tap_name("CloseButton")
	await _wait(0.5)
	SbPrefs.set_value("menu_stage", "full")
	get_tree().change_scene_to_file(START_SCENE)
	await _until(func() -> bool: return _start() != null, 8.0)
	await _wait(1.2)
	await snap("start_full_menu", "forced", "menu_stage set to full + start screen reopened")
	await tap_name("LeaderboardButton")
	await _wait(0.7)
	await snap("leaderboard_offline", "real", "")
	await tap_name("BackButton")
	await _wait(0.5)
	await tap_name("CoopButton")
	await _wait(0.6)
	await snap("coop_menu", "real", "")
	await tap_name("BackButton")
	await _wait(0.5)
	return true


func l_shop() -> bool:
	await _enter_main(2, 0, 6, false)
	var m: Node = _main()
	GameState.money = 18450
	EventBus.money_changed.emit(GameState.money)
	await _any_guide_snap("guide_in_play", 3.0, "forced", "sector 2 entered by the tool (weapons powered up): the first one-time guide the game offers")
	await _wait(0.3)
	await snap("hud", "forced", "sector 2 entered by the tool, sector banner")
	SbCoach.dismiss_all()
	m._spawner._spawn_starbase()
	var sb: Node = get_tree().get_first_node_in_group(&"starbases")
	var p: Node = _player()
	var vs: Vector2 = _vsize()
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.30)
	await _wait(0.5)
	await snap("starbase_arrival", "forced", "")
	SbCoach.dismiss_all()
	SbCoach.session_new = 0
	SbPrefs.mark_seen("hud_shop")
	await touch(p.position + Vector2(0, 40), true, 0)
	await drag(p.position + Vector2(0, 40), sb.position + Vector2(0, 120), 20, 0, false)
	await _until(func() -> bool: return _shop() != null, 6.0)
	await touch(sb.position + Vector2(0, 120), false, 0)
	await _wait(0.6)
	var shop: Node = _shop()
	if shop == null:
		_note_state_missing("shop_top", "shop did not open")
		return true
	await snap("shop_top", "real", "")
	await _guide_snap("shop_buy", 3.0, "forced", "guide budget reset before docking")
	var r: Rect2 = _canvas_rect(shop._scroll)
	await drag(r.get_center() + Vector2(0, r.size.y * 0.3), r.get_center() - Vector2(0, r.size.y * 0.3), 12)
	await _wait(1.0)
	await snap("shop_scrolled", "real", "")
	shop._scroll.scroll_vertical = 0
	GameState.money = 35
	shop._refresh_all()
	await _wait(1.6)
	await snap("shop_cannot_afford", "forced", "money 35: NEED N MORE")
	_allow_pause = true
	await tap_name("LeaveButton", shop)
	await _wait(0.3)
	await snap("resume_countdown", "real", "")
	await _wait(3.2)
	_allow_pause = false
	return true


func l_pause_gameover() -> bool:
	_allow_pause = true
	var mc: Node = _mc()
	await tap_ctrl(mc._pause_btn if mc != null else null)
	await _wait(0.5)
	await snap("pause_menu", "real", "")
	await tap_name("ResumeButton")
	await _wait(0.3)
	_allow_pause = false
	GameState.lives = 1
	_god = false
	_player()._die()
	await _until(func() -> bool: return _main() != null and _main()._game_over_layer != null, 6.0)
	await _wait(1.3)
	await snap("game_over", "forced", "Player._die by the tool on the last life")
	_allow_pause = true
	await tap_name("MainMenuButton")
	await _until(func() -> bool: return _start() != null, 6.0)
	await _wait(1.4)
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


## Desktop hides the touch layer; a phone always shows it. Main lays the HUD out around the
## touch layer's pause button by itself since the kit pass (no HUD shift by the tool any more).
func _force_touch_layer() -> void:
	var m: Node = _main()
	if m == null:
		return
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
			_touch_layer_forced = true
			# A phone has the layer from the first frame; relayout the HUD now (Main only does it from
			# _process, which does not run while a countdown holds the tree paused).
			if m.has_method("_layout_hud"):
				m._layout_hud()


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


## Snaps whatever one-time guide the game shows first (lang runs: the text is what matters).
func _any_guide_snap(state: String, timeout: float, how: String, note: String) -> bool:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		var c: SbCoach = SbCoach.current()
		if c != null:
			await _wait(0.5)
			await snap(state, how, "%s; guide %s, text: %s" % [note, c.guide_id, c.text()])
			return true
		await get_tree().process_frame
	_note_state_missing(state, "no guide within %.0f s" % timeout)
	return false


## Waits for the game to show guide `id` and snaps it as GUIDE_STATES[id]. The guide itself is the game's.
func _guide_snap(id: String, timeout: float, how: String, note: String) -> bool:
	var st: String = GUIDE_STATES.get(id, "guide_" + id)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		var c: SbCoach = SbCoach.current()
		if c != null and c.guide_id == id:
			await _wait(0.5)	# bubble + arrow settled
			await snap(st, how, (note + "; " if note != "" else "") + "text: " + c.text())
			return true
		await get_tree().process_frame
	var why := "guide %s not shown within %.0f s" % [id, timeout]
	var cur: SbCoach = SbCoach.current()
	if cur != null:
		why += " (guide %s up instead)" % cur.guide_id
	elif SbPrefs.is_seen(id):
		why += " (already seen)"
	_note_state_missing(st, why)
	return false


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


## Taps the visible control named `node_name`, looking in the top kit popup first (the one that takes taps).
func tap_name(node_name: String, under: Node = null) -> void:
	var c: Control = null
	if under == null:
		var top: Node = SbKit.top_popup()
		if top != null:
			c = _find_named(top, node_name)
	if c == null:
		c = _find_named(under if under != null else get_tree().root, node_name)
	if c == null:
		push_error("QSHOT control '%s' not found in state %s" % [node_name, _state])
		_note("control '%s' not found" % node_name)
		return
	await tap_ctrl(c)


func tap_text(key: String, under: Node = null) -> void:
	var b: Control = _find_button(under if under != null else get_tree().root, _tr(key), false)
	if b == null:
		push_error("QSHOT button '%s' not found in state %s" % [key, _state])
		_note("button '%s' not found" % key)
		return
	await tap_ctrl(b)


func clear_line_edit() -> void:
	var e: LineEdit = _find_line_edit(get_tree().root)
	if e != null:
		e.grab_focus()
		e.caret_column = e.text.length()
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

func _tr(k: String) -> String:
	return TranslationServer.translate(k)


## The LAST visible, not-closing Control named `node_name` under `n` (popups are added last, so the top one wins).
func _find_named(n: Node, node_name: String) -> Control:
	if n == null:
		return null
	var found: Control = null
	for c in _walk(n):
		if c is Control and String(c.name) == node_name and (c as Control).is_visible_in_tree():
			if c is BaseButton and (c as BaseButton).disabled:
				continue
			found = c
	return found


func _find_button(n: Node, text: String, last: bool) -> Control:
	var found: Control = null
	for c in _walk(n):
		if c is BaseButton and (c as Control).is_visible_in_tree() and "text" in c and str(c.text) == text:
			found = c
			if not last:
				return found
	return found


func _find_line_edit(n: Node) -> LineEdit:
	var found: LineEdit = null
	for c in _walk(n):
		if c is LineEdit and (c as Control).is_visible_in_tree():
			found = c
	return found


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
	manifest.append({"state": state, "how": "not reached", "note": why, "file": "", "w": 0, "h": 0, "ok": false, "section": _state, "issues": []})
	print("QSHOT_MISSING %s: %s" % [state, why])


func _number_for(state: String) -> int:
	var base: Array = BASE_LANG if set_name == "lang" else BASE_MAIN
	var i: int = base.find(state)
	if i >= 0 and not _used.has(i + 1):
		return i + 1
	var extra: Array = NEW_LANG if set_name == "lang" else NEW_MAIN
	var j: int = extra.find(state)
	if j >= 0 and not _used.has(base.size() + 1 + j):
		return base.size() + 1 + j
	var k: int = maxi(_next_new, base.size() + 1 + extra.size())
	_next_new = k
	_next_new += 1
	return k


func snap(state: String, how: String, note: String) -> void:
	_last_progress_ms = Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	_n += 1
	var num: int = _number_for(state)
	_used[num] = true
	var fname: String = "%02d_%s.jpg" % [num, state]
	var ok: bool = img.get_size() == want
	var err: int = img.save_jpg(out_dir.path_join(fname), 0.88)
	var notes: Array = _pending_notes.duplicate()
	_pending_notes.clear()
	if _god and how != "real":
		notes.append("hull kept full by the tool")
	var guide: String = ""
	var c: SbCoach = SbCoach.current()
	if c != null:
		guide = c.guide_id
	var entry: Dictionary = {
		"n": num, "seq": _n, "state": state, "how": how, "note": note, "file": fname,
		"w": img.get_width(), "h": img.get_height(), "ok": ok and err == OK,
		"section": _state, "lang": Lang.current, "issues": notes, "guide_up": guide,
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
