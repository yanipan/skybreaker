extends Node
## Screen test for the online screens after the kit pass (scenes/tools/QOnlineTest.tscn):
## leaderboard, report name, challenge code, pilot name, run over, co-op lobby, cutscene captions + SKIP.
## Every press is a REAL event through Input.parse_input_event (touch with the engine's emulated mouse,
## keys, the OS back notification). No network: Online answers offline at once in a debug build
## (Online.online_ok() is false) and the co-op lobby client is a fake that never opens a socket.
## Output: one PASS / FAIL line per check, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QOnlineTest.tscn

const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const PREFS := "user://q_online_test_prefs.cfg"

var passed := 0
var failed := 0


class FakeHost extends Node:
	var calls: Array = []
	func start_challenge(code: String, target: int, who: String, msg: Label) -> void:
		calls.append([code, target, who])
		await get_tree().process_frame
		if is_instance_valid(msg):
			msg.text = TranslationServer.translate("Could not start the challenge. Check your connection.")


class FakeApi extends LobbyApi:
	var answer: Dictionary = {}
	var hang: bool = false
	var paths: Array = []
	func call_api(path: String, _body: Dictionary) -> Dictionary:
		paths.append(path)
		if hang:
			await get_tree().create_timer(600.0).timeout
		return answer.duplicate()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	SbPrefs.file_path = PREFS
	SbPrefs.reread()
	SbKit.fake_insets = null
	SbKit.motion_override = 0.0
	var saved_last_run: Dictionary = GameState.last_run.duplicate(true)
	await _frames(2)
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	for t in ["t_board", "t_report", "t_code", "t_name", "t_last_run", "t_coop", "t_cutscene", "t_arrive", "t_no_clipping", "t_keyboard"]:
		if not only.is_empty() and not only.has(t):
			continue
		SbKit.motion_override = 0.0
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
		_clear_popups()
	GameState.last_run = saved_last_run
	get_tree().paused = false
	SbKit.motion_override = -1.0
	SbKit.fake_insets = null
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", "en")
	SbPrefs.file_path = SbPrefs.DEFAULT_PATH
	SbPrefs.reread()
	print("QOnlineTest: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


# ---------------------------------------------------------------- real input

func _pt(canvas: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * canvas


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = _pt(at)
	e.pressed = down
	_send(e)


func _drag_to(from: Vector2, to: Vector2, steps: int = 8) -> void:
	for i in steps:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = _pt(from.lerp(to, float(i + 1) / float(steps)))
		e.relative = _pt(to - from) / float(steps)
		_send(e)
		await _frames(1)


func _tap(c: Control) -> void:
	if c == null:
		_check(false, "control to tap exists")
		return
	await _tap_at(c.get_global_rect().get_center())


func _tap_at(p: Vector2) -> void:
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(3)


## Press at `from`, slide to `to`, lift there.
func _swipe(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	await _frames(1)
	await _drag_to(from, to)
	_touch(to, false)
	await _frames(3)


func _key(code: Key, unicode: int = 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = unicode if down else 0
		e.pressed = down
		_send(e)
		await _frames(1)


func _type(text: String) -> void:
	for i in text.length():
		await _key(KEY_NONE, text.unicode_at(i))


func _os_back() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _clear_popups() -> void:
	while SbKit.top_popup() != null:
		var p := SbKit.top_popup()
		SbKit._forget_popup(p)
		p.queue_free()
	await _frames(1)


func _find(root: Node, n: String) -> Control:
	if root == null or not is_instance_valid(root):
		return null
	return root.find_child(n, true, false) as Control


func _heading(ui: Node) -> String:
	var r: Variant = ui.get("_root")
	if r == null or not is_instance_valid(r):
		return ""
	return (r.get("heading_label") as Label).text


func _new_ui(script_path: String) -> Node:
	var ui: Node = load(script_path).new()
	var host := FakeHost.new()
	host.name = "FakeHost"
	add_child(host)
	ui.set("host", host)
	add_child(ui)
	return ui


func _free_ui(ui: Node) -> void:
	if ui.has_method("close_lobby"):
		ui.call("close_lobby")
	else:
		ui.call("close")
	var h: Node = ui.get("host")
	ui.queue_free()
	if h != null:
		h.queue_free()
	await _frames(2)


func _fake_board() -> Dictionary:
	var rows: Array = [
		{"rank": 1, "name": "NovaQueen", "score": 1284500, "sector": 24},
		{"rank": 2, "name": "Pilot-4821", "score": 984120, "sector": 22},
		{"rank": 3, "name": "ZeroGravityKid_77", "score": 640050, "sector": 19},
		{"rank": 4, "name": "ACE_PILOT", "score": 412300, "sector": 15, "me": true},
		{"rank": 5, "name": "Starling", "score": 99880, "sector": 9},
	]
	for i in 15:
		rows.append({"rank": 6 + i, "name": "Wing_%02d" % i, "score": 9000 - i * 500, "sector": 2})
	return {"success": true, "rows": rows, "me": {"rank": 4, "name": "ACE_PILOT", "score": 412300}}


# ---------------------------------------------------------------- checks

func t_board() -> bool:
	var ui := _new_ui("res://scripts/OnlineUI.gd")
	ui.call("open_leaderboard")
	await _frames(4)
	_check(_heading(ui) == tr("LEADERBOARD"), "leaderboard opens as a kit popup")
	var retry := _find(ui.get("_root"), "RetryButton")
	_check(retry != null and (ui.get("_state_art") as Control).get("kind") == "offline", "offline: picture + TRY AGAIN")
	var status := ui.get("_status") as Label
	_check(status.get_theme_color(&"font_color") == SbTheme.WARNING, "offline line in the warning colour")
	await _tap(retry)
	_check(_find(ui.get("_root"), "RetryButton") != null and _find(ui.get("_root"), "RetryButton") != retry, "TRY AGAIN reloads the board (offline again, new state)")
	var kai_box := ui.get("_state_kai") as Control
	var kai := kai_box.find_child("KaiPortrait", true, false) if kai_box != null else null
	_check(kai != null and kai_box.is_visible_in_tree() and str(kai.get_meta(&"mood", "")) == "surprised" and not (ui.get("_state_art") as Control).visible,
			"art pass: offline board shows Kai surprised instead of the drawn dish")
	ui.call("_board_result", "all", {"success": true, "rows": []})
	await _frames(4)
	kai = kai_box.find_child("KaiPortrait", true, false)
	_check(kai != null and str(kai.get_meta(&"mood", "")) == "neutral" and kai_box.get_child_count() == 1, "art pass: an empty board shows Kai neutral (one portrait, the old one freed)")
	ui.call("_board_state", "loading", "...")
	await _frames(2)
	_check(not kai_box.visible and (ui.get("_state_art") as Control).visible, "art pass: loading keeps the drawn picture, no Kai")
	# tabs: a clear two-state control
	await _tap(_find(ui.get("_root"), "TabWeek"))
	var tw := _find(ui.get("_root"), "TabWeek")
	var ta := _find(ui.get("_root"), "TabAll")
	_check(ui.get("_board_kind") == "week" and bool(tw.get_meta(&"tab_on", false)) and not bool(ta.get_meta(&"tab_on", false)), "THIS WEEK tab: one tap selects it, ALL TIME shows off")
	await _tap(ta)
	_check(ui.get("_board_kind") == "all" and bool(ta.get_meta(&"tab_on", false)), "ALL TIME tab selects back")
	# rows from fake data
	ui.call("_board_result", "all", _fake_board())
	await _frames(5)
	var list := ui.get("_list") as VBoxContainer
	var rows: Array = []
	for c in list.get_children():
		if c.get_script() != null and c.has_method("_draw") and "who" in c:
			rows.append(c)
	var tall_ok := true
	for r in rows:
		if (r as Control).size.y < 88.0:
			tall_ok = false
	_check(rows.size() == 20 and tall_ok, "20 rows, each at least 88 high", "rows=%d" % rows.size())
	var r1: Control = rows[0]
	_check(int(r1.get_child(0).get("rank")) == 1 and (r1.get_child(1) as Label).text == "NovaQueen", "row 1: medal rank 1, child 1 is the name label")
	var sec := _find(r1, "Sector") as Label
	_check(sec != null and sec.text == tr("SECTOR %d") % 24, "sector reads SECTOR 24, not S24", sec.text if sec != null else "none")
	var sc := _find(r1, "Score") as Label
	_check(sc != null and sc.text == "1,284,500", "score in the kit number format")
	var mine: Control = rows[3]
	_check(bool(mine.get("mine")) and (mine.get_child(1) as Label).get_theme_color(&"font_color") == SbTheme.PRIMARY, "own row highlighted")
	var pin := ui.get("_pin") as Control
	_check(not pin.visible, "own row visible in the list: no pinned copy")
	var scroll := ui.get("_scroll") as ScrollContainer
	var area := scroll.get_global_rect()
	# a swipe that starts and ends on rows scrolls and never opens REPORT NAME
	var opens0: int = ui.get("report_opens")
	var taps0: int = ui.get("row_taps")
	await _swipe(area.get_center() + Vector2(-100, 200), area.get_center() + Vector2(-100, -260))
	_check(scroll.scroll_vertical > 100, "finger drag scrolls the list", "scroll=%d" % scroll.scroll_vertical)
	_check(int(ui.get("report_opens")) == opens0 and int(ui.get("row_taps")) == taps0 and _heading(ui) == tr("LEADERBOARD"), "a swipe that ends on a row is not a tap and opens no report")
	await _frames(3)
	await _swipe(area.get_center() + Vector2(-100, 200), area.get_center() + Vector2(-100, -260))
	_check(pin.visible, "own row scrolled away: pinned copy shows")
	# the pinned own row covers list rows: a gesture on it never acts on the pilot underneath
	await _frames(3)
	var pr := pin.get_global_rect()
	var under_pin: Control = null
	for r in list.get_children():
		if "who" in r and bool(r.get("reportable")) and (r as Control).get_global_rect().intersects(pr):
			under_pin = r
	_check(under_pin != null, "pin check setup: a reportable row sits under the pinned row", "pin %s" % str(pr))
	var opens_p: int = ui.get("report_opens")
	var at_pin := Vector2(pr.position.x + pr.size.x * 0.4, pr.get_center().y)
	_touch(at_pin, true)
	await _secs(0.8)
	_touch(at_pin, false)
	await _frames(4)
	_check(int(ui.get("report_opens")) == opens_p and _heading(ui) == tr("LEADERBOARD"), "long-press on the pinned own row reports nobody (not the row under it)")
	var under_flag: Control = under_pin.find_child("ReportFlag", false, false) as Control if under_pin != null else null
	var slot := Vector2(under_flag.get_global_rect().get_center().x if under_flag != null else pr.end.x - 40.0, pr.get_center().y)
	await _tap_at(slot)
	_check(int(ui.get("report_opens")) == opens_p and _heading(ui) == tr("LEADERBOARD"), "a tap on the pinned row's empty flag slot does not press the flag under it")
	var taps_p: int = ui.get("row_taps")
	await _tap_at(at_pin)
	_check(int(ui.get("row_taps")) == taps_p + 1 and int(ui.get("report_opens")) == opens_p, "a still tap on the pinned row counts as a tap on your own row")
	taps0 = int(ui.get("row_taps"))		# the next checks count from here
	# swipe that starts on a report flag and comes back to it
	var flag := _find_visible_flag(list, area)
	var fc := flag.get_global_rect().get_center()
	_touch(fc, true)
	await _frames(1)
	await _drag_to(fc, fc + Vector2(0, -90), 5)
	await _drag_to(fc + Vector2(0, -90), fc, 5)
	_touch(fc, false)
	await _frames(3)
	_check(int(ui.get("report_opens")) == opens0, "drag that starts and ends on a flag does not report")
	# still tap on a row: reacts (bump), no report
	var row_now := _row_under(list, area)
	await _tap_at(row_now.get_global_rect().get_center() + Vector2(-60, 0))
	_check(int(ui.get("row_taps")) == taps0 + 1 and int(ui.get("report_opens")) == opens0, "a still tap counts as one tap, never a report")
	# flag tap opens the confirm once
	flag = _find_visible_flag(list, area)
	var who: String = str(flag.get_parent().get("who"))
	await _tap(flag)
	_check(int(ui.get("report_opens")) == opens0 + 1 and _heading(ui) == tr("REPORT NAME"), "flag tap opens REPORT NAME once")
	_check(_find(ui.get("_root"), "ReportButton") != null and str(who) != "", "confirm has the REPORT button for %s" % who)
	await _tap(_find(ui.get("_root"), "CancelButton"))
	await _frames(4)
	_check(_heading(ui) == tr("LEADERBOARD"), "CANCEL goes back to the leaderboard")
	# long-press on a reportable row
	ui.call("_board_result", "all", _fake_board())
	await _frames(5)
	scroll = ui.get("_scroll")
	list = ui.get("_list")
	var nova: Control = list.get_child(0)
	var opens1: int = ui.get("report_opens")
	var at := nova.get_global_rect().get_center() + Vector2(-80, 0)
	_touch(at, true)
	await _secs(0.8)
	_touch(at, false)
	await _frames(4)
	_check(int(ui.get("report_opens")) == opens1 + 1 and _heading(ui) == tr("REPORT NAME"), "long-press on a name opens REPORT NAME once")
	# Android back on the report confirm = back to the leaderboard
	await _os_back()
	await _frames(3)
	_check(_heading(ui) == tr("LEADERBOARD"), "Android back on REPORT NAME returns to the leaderboard")
	# BACK button closes
	await _tap(_find(ui.get("_root"), "BackButton"))
	await _frames(3)
	_check(not ui.call("is_open"), "BACK closes the leaderboard")
	ui.call("open_leaderboard")
	await _frames(3)
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not ui.call("is_open"), "Escape / back on the leaderboard closes it")
	await _free_ui(ui)
	return true


func _find_visible_flag(list: Control, area: Rect2) -> Control:
	for r in list.get_children():
		var f := r.find_child("ReportFlag", false, false) as Control
		var fr := f.get_global_rect() if f != null else Rect2()
		if f != null and fr.position.y >= area.position.y + 4.0 and fr.end.y <= area.end.y - 4.0 - 110.0:
			return f
	return null


func _row_under(list: Control, area: Rect2) -> Control:
	for r in list.get_children():
		var rr := (r as Control).get_global_rect()
		if "who" in r and rr.position.y >= area.position.y + 4.0 and rr.end.y <= area.end.y - 4.0 - 110.0:
			return r
	return null


func t_report() -> bool:
	var ui := _new_ui("res://scripts/OnlineUI.gd")
	ui.call("_confirm_report", "SomeName_9")
	await _frames(3)
	await _tap(_find(ui.get("_root"), "ReportButton"))
	await _frames(4)
	var msg := _find(ui.get("_root"), "Message") as Label
	_check(msg.text == tr("No connection. Try again later."), "REPORT offline: no connection line")
	_check(msg.get_theme_color(&"font_color") == SbTheme.WARNING, "the failure is in the warning colour, not green (Q-106)")
	await _free_ui(ui)
	return true


func t_code() -> bool:
	var ui := _new_ui("res://scripts/OnlineUI.gd")
	ui.call("open_leaderboard")
	await _frames(3)
	await _tap(_find(ui.get("_root"), "EnterChallengeCodeButton"))
	await _frames(3)
	_check(_heading(ui) == tr("CHALLENGE CODE"), "ENTER CHALLENGE CODE opens the code screen")
	var edit := _find(ui.get("_root"), "CodeEdit") as LineEdit
	_check(edit != null and edit.custom_minimum_size.y >= 88.0 and edit.get_theme_font_size(&"font_size") >= SbTheme.HEADING, "big input field")
	await _tap(_find(ui.get("_root"), "FindButton"))
	var msg := _find(ui.get("_root"), "Message") as Label
	_check(msg.text == tr("Codes have 6 characters.") and msg.get_theme_color(&"font_color") == SbTheme.WARNING, "FIND with no code: warning line")
	await _tap(edit)
	await _type("abc123")
	_check(edit.text == "ABC123", "typing is upper-cased", edit.text)
	await _tap(_find(ui.get("_root"), "FindButton"))
	await _frames(3)
	_check(msg.text == tr("No connection. Try again later.") and msg.get_theme_color(&"font_color") == SbTheme.WARNING, "FIND offline: warning line")
	ui.call("_challenge_found", _find(ui.get("_root"), "FoundHolder"), msg, "ABC123", {"name": "NovaQueen", "score": 1284500, "sector": 24}, _find(ui.get("_root"), "FindButton"))
	await _frames(3)
	var found := _find(ui.get("_root"), "FoundText") as Label
	_check(found != null and found.get_theme_color(&"font_color") == SbTheme.GOOD, "challenge found in the good colour")
	var host: FakeHost = ui.get("host")
	await _tap(_find(ui.get("_root"), "StartChallengeButton"))
	await _frames(4)
	_check(host.calls.size() == 1 and host.calls[0] == ["ABC123", 1284500, "NovaQueen"], "START CHALLENGE calls start_challenge once with the same arguments", str(host.calls))
	_check(msg.text == tr("Could not start the challenge. Check your connection.") and msg.get_theme_color(&"font_color") == SbTheme.WARNING, "a failed start shows in the warning colour")
	await _os_back()
	_check(_heading(ui) == tr("LEADERBOARD"), "back on the code screen returns to the leaderboard")
	await _free_ui(ui)
	return true


func t_name() -> bool:
	var ui := _new_ui("res://scripts/OnlineUI.gd")
	ui.call("open_leaderboard")
	await _frames(3)
	await _tap(_find(ui.get("_root"), "PilotNameButton"))
	await _frames(3)
	_check(_heading(ui) == tr("PILOT NAME"), "PILOT NAME opens the name screen")
	_check(_find(ui.get("_root"), "NicknameAdvice") != null, "nickname advice line is shown")
	await _tap(_find(ui.get("_root"), "SaveButton"))
	var msg := _find(ui.get("_root"), "Message") as Label
	_check(msg.text == tr("Use 3 to 16 characters.") and msg.get_theme_color(&"font_color") == SbTheme.WARNING, "SAVE with no name: rule in the warning colour")
	var edit := _find(ui.get("_root"), "NameEdit") as LineEdit
	await _tap(edit)
	await _type("ACEPILOT")
	await _tap(_find(ui.get("_root"), "SaveButton"))
	await _frames(3)
	_check(msg.text == tr("No connection. Your name is not saved yet.") and msg.get_theme_color(&"font_color") == SbTheme.WARNING, "SAVE offline says the name is not saved yet", msg.text)
	await _tap(_find(ui.get("_root"), "CancelButton"))
	await _frames(3)
	_check(_heading(ui) == tr("LEADERBOARD"), "CANCEL returns to the leaderboard")
	ui.call("close")
	ui.call("open_name_prompt", Callable(), true)
	await _frames(3)
	_check(_heading(ui) == tr("WELCOME, PILOT"), "first-launch variant")
	await _tap(_find(ui.get("_root"), "LaterButton"))
	await _frames(3)
	_check(not ui.call("is_open"), "LATER closes it")
	await _free_ui(ui)
	return true


func t_last_run() -> bool:
	var ui := _new_ui("res://scripts/OnlineUI.gd")
	GameState.last_run = {"score": 412300, "sector": 15, "won": false, "ranked": true, "token": "x", "rank_all": 4, "rank_week": 1, "challenge_name": "NovaQueen", "challenge_target": 450000}
	ui.call("open_last_run")
	await _frames(4)
	var ch := _find(ui.get("_root"), "ChallengeLine") as Label
	_check(ch.visible and ch.get_theme_color(&"font_color") == SbTheme.WARNING, "challenge missed: warning colour, not an error red")
	_check((_find(ui.get("_root"), "RunScore") as Label).text == tr("SCORE  %s") % "412,300", "score shown exact (no motion)")
	await _tap(_find(ui.get("_root"), "ChallengeAFriendButton"))
	await _frames(4)
	var rank := _find(ui.get("_root"), "RankLine") as Label
	_check(rank.text == tr("Could not create a code. Try again.") and rank.get_theme_color(&"font_color") == SbTheme.WARNING, "offline challenge code: warning line")
	await _tap(_find(ui.get("_root"), "LeaderboardButton"))
	await _frames(3)
	_check(GameState.last_run.is_empty() and _heading(ui) == tr("LEADERBOARD"), "LEADERBOARD clears last_run and opens the board")
	GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
	ui.call("open_last_run")
	await _frames(3)
	_check((_find(ui.get("_root"), "RankLine") as Label).text == tr("Your score is saved on this phone. Play online to get on the board."), "offline-started run: says only what is true (not ranked, nothing kept to send)")
	await _os_back()
	_check(GameState.last_run.is_empty() and not ui.call("is_open"), "back on the run panel = CLOSE (clears last_run)")
	# CLOSE itself, then back and CLOSE side by side on the same card: the same end state
	GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
	ui.call("open_last_run")
	await _frames(3)
	await _tap(_find(ui.get("_root"), "CloseButton"))
	await _frames(3)
	var after_close := [GameState.last_run.is_empty(), ui.call("is_open")]
	GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
	ui.call("open_last_run")
	await _frames(3)
	await _key(KEY_ESCAPE)
	await _frames(3)
	var after_back := [GameState.last_run.is_empty(), ui.call("is_open")]
	_check(after_close == [true, false] and after_back == after_close, "Escape on the run panel ends exactly like CLOSE", "close %s back %s" % [str(after_close), str(after_back)])
	await _free_ui(ui)
	return true


func t_coop() -> bool:
	var co := _new_ui("res://scripts/net/CoopLobbyUI.gd")
	var fake := FakeApi.new()
	co.remove_child(co.get("api"))
	(co.get("api") as Node).queue_free()
	co.set("api", fake)
	co.add_child(fake)
	co.call("open_menu")
	await _frames(3)
	_check(_heading(co) == tr("CO-OP"), "co-op menu opens")
	for n in ["PlayNowButton", "PlayWithAFriendButton", "JoinWithCodeButton", "BackButton"]:
		_check(_find(co.get("_root"), n) != null, "menu has %s" % n)
	_check((_find(co.get("_root"), "PlayNowButton") as SbKit.SbButton).kind == "primary", "PLAY NOW is the one primary")
	# PLAY NOW: searching screen with ship, dots, rotating tip, cancel
	fake.hang = true
	await _tap(_find(co.get("_root"), "PlayNowButton"))
	await _frames(3)
	_check(_heading(co) == tr("PLAY NOW") and _find(co.get("_root"), "WaitArt") != null, "searching screen with the flying ship")
	var tip := _find(co.get("_root"), "Tip") as Label
	var tip0 := tip.text
	await _secs(3.5)
	_check(tip0 != "" and is_instance_valid(tip) and tip.text != tip0, "tip line rotates", "%s -> %s" % [tip0, tip.text if is_instance_valid(tip) else "freed"])
	var cancel := _find(co.get("_root"), "CancelButton")
	_check(cancel != null and SbKit.safe_rect(get_viewport()).encloses(cancel.get_global_rect()), "CANCEL visible")
	await _tap(cancel)
	await _frames(3)
	_check(_heading(co) == tr("CO-OP") and fake.paths.count("/v1/quick") == 1 and fake.paths.count("/v1/quick/cancel") == 1, "CANCEL: one quick + one cancel call, back to the menu", str(fake.paths))
	# PLAY WITH A FRIEND unreachable: error picture, plain words, one action
	fake.hang = false
	fake.answer = {}
	await _tap(_find(co.get("_root"), "PlayWithAFriendButton"))
	await _frames(4)
	var err := _find(co.get("_root"), "ErrorText") as Label
	_check(err != null and err.text == tr("Co-op needs the internet.\nTry again when you are online.") and err.get_theme_color(&"font_color") == SbTheme.WARNING, "offline co-op: plain words in the warning colour")
	var buttons: Array = (co.get("_root") as Node).find_children("*", "BaseButton", true, false)
	_check(buttons.size() == 1 and (buttons[0] as Node).name == "BackButton", "error screen has exactly one action", str(buttons.size()))
	await _tap(buttons[0])
	await _frames(3)
	_check(_heading(co) == tr("CO-OP"), "BACK on the error returns to the menu")
	# JOIN WITH CODE
	await _tap(_find(co.get("_root"), "JoinWithCodeButton"))
	await _frames(3)
	await _tap(_find(co.get("_root"), "JoinButton"))
	var msg := _find(co.get("_root"), "Message") as Label
	_check(msg.text == tr("The code has 6 characters.") and msg.get_theme_color(&"font_color") == SbTheme.WARNING, "JOIN with no code: warning line")
	await _tap(_find(co.get("_root"), "CodeEdit"))
	await _type("k7q2zx")
	var before := fake.paths.size()
	await _tap(_find(co.get("_root"), "JoinButton"))
	await _frames(4)
	_check(fake.paths.size() == before + 1 and fake.paths[-1] == "/v1/room/join" and _find(co.get("_root"), "ErrorText") != null, "JOIN: one join call, then the error screen")
	await _os_back()
	_check(_heading(co) == tr("CO-OP"), "Android back on an error returns to the menu")
	# friend room: code tiles + QR
	co.set("_code", "K7Q2ZX")
	co.call("_friend_screen")
	await _frames(4)
	var tiles := _find(co.get("_root"), "RoomCode")
	_check(tiles != null and tiles.get_child_count() == 7 and _find(co.get("_root"), "InviteQR") != null, "room code as 3 + 3 tiles, QR card kept")
	await _tap(_find(co.get("_root"), "CopyInviteButton"))
	_check((co.get("_status") as Label).text == tr("INVITE COPIED. SEND IT TO YOUR FRIEND!"), "COPY INVITE says copied")
	await _tap(_find(co.get("_root"), "CancelButton"))
	await _frames(3)
	_check(_heading(co) == tr("CO-OP"), "CANCEL on the room returns to the menu")
	await _os_back()
	_check(not co.call("is_open"), "Android back on the menu closes co-op")
	await _free_ui(co)
	return true


func t_cutscene() -> bool:
	SbKit.fake_insets = INSETS["tall"]
	var vp := get_viewport()
	var done := [0]
	var cs: Node = load("res://scripts/Cutscene.gd").new()
	add_child(cs)
	cs.connect("finished", func() -> void: done[0] += 1)
	cs.call("play", CutsceneData.beats_for(CutsceneData.ACT_1_KEY))
	await _frames(4)
	var view := vp.get_visible_rect()
	var all_ok := true
	var why := ""
	var beats: int = (cs.get("_beats") as Array).size()
	for i in beats:
		if i > 0:
			cs.call("_advance_to_beat", i, false)
		await _frames(4)
		var cap := cs.get("_caption") as Label
		var panel := cs.get("_caption_panel") as Control
		if cap.get_theme_font_size(&"font_size") < SbTheme.BODY:
			all_ok = false
			why = "beat %d caption %d px" % [i, cap.get_theme_font_size(&"font_size")]
		if not view.encloses(panel.get_global_rect()) or panel.get_global_rect().end.y > view.end.y - float(INSETS["tall"].bottom):
			all_ok = false
			why = "beat %d caption box %s off the safe bottom" % [i, panel.get_global_rect()]
	_check(all_ok, "act 1 captions at least BODY and inside the safe bottom", why)
	var skip := cs.get("_skip_btn") as Control
	var sr := SbKit.safe_rect(vp)
	_check(skip.size.x >= 96.0 and skip.size.y >= 88.0 and skip.get_global_rect().position.y >= sr.position.y + 23.0 and skip.get_global_rect().end.x <= sr.end.x - 23.0, "SKIP is a kit button >= 96x88, 24 inside the safe area", str(skip.get_global_rect()))
	await _tap(skip)
	await _secs(0.8)
	_check(done[0] == 1, "one tap on SKIP finishes the cutscene once", "finished %d" % done[0])
	get_tree().paused = false
	SbKit.fake_insets = null
	return true


func t_arrive() -> bool:
	SbKit.motion_override = 1.0
	var ui := _new_ui("res://scripts/OnlineUI.gd")
	ui.call("open_leaderboard")
	await _frames(2)
	var panel := (ui.get("_root") as Node).get("panel_box") as Control
	var mid := panel.scale.x < 0.999 or panel.modulate.a < 0.999
	await _secs(0.5)
	_check(mid and panel.scale.is_equal_approx(Vector2.ONE), "screens arrive with the kit pop-in")
	ui.call("open_code_entry")
	await _frames(1)
	var veil := ui.get("_root") as ColorRect
	_check(veil.color.a > 0.99, "switching screens keeps the veil opaque (no menu ghost)")
	SbKit.motion_override = 0.0
	await _free_ui(ui)
	return true


## Every label and button of every screen fits, in en, de, he, ja at the three canvases.
func t_no_clipping() -> bool:
	var lang := get_node_or_null("/root/Lang")
	for size_name in CANVASES.keys():
		SbKit.fake_insets = INSETS[size_name]
		for code in ["en", "de", "he", "ja"]:
			if lang != null:
				lang.call("apply", code)
			var vp := SubViewport.new()
			vp.size = CANVASES[size_name]
			vp.gui_disable_input = true
			add_child(vp)
			var host := FakeHost.new()
			vp.add_child(host)
			var ui: Node = load("res://scripts/net/CoopLobbyUI.gd").new()
			ui.set("host", host)
			vp.add_child(ui)
			var fake := FakeApi.new()
			fake.hang = true
			ui.remove_child(ui.get("api"))
			(ui.get("api") as Node).queue_free()
			ui.set("api", fake)
			ui.add_child(fake)
			var bad: Array[String] = []
			var seen := [0]
			var states: Array = [
				["board_offline", func() -> void: ui.call("open_leaderboard")],
				["board_rows", func() -> void: ui.call("_board_result", "all", _fake_board())],
				["report", func() -> void: ui.call("_confirm_report", "ZeroGravityKid_77")],
				["code", func() -> void: ui.call("open_code_entry")],
				["found", func() -> void:
					ui.call("_challenge_found", _find(ui.get("_root"), "FoundHolder"), _find(ui.get("_root"), "Message"), "ABC123", {"name": "NovaQueen", "score": 1284500, "sector": 24}, _find(ui.get("_root"), "FindButton"))],
				["name_first", func() -> void: ui.call("open_name_prompt", Callable(), true)],
				["run_over", func() -> void:
					GameState.last_run = {"score": 412300, "sector": 15, "won": false, "ranked": true, "token": "x", "rank_all": 4, "rank_week": 1, "challenge_name": "NovaQueen", "challenge_target": 380000}
					ui.call("open_last_run")],
				["menu", func() -> void: ui.call("open_menu")],
				["searching", func() -> void: ui.call("_play_now")],
				["join", func() -> void: ui.call("_join_screen")],
				["friend", func() -> void:
					ui.set("_code", "K7Q2ZX")
					ui.call("_friend_screen")],
				["room", func() -> void: ui.call("_room_screen", tr("PLAY WITH A FRIEND"), tr("WAITING FOR YOUR FRIEND..."))],
				["not_found", func() -> void: ui.call("_not_found_screen")],
				["error_busy", func() -> void: ui.call("_error", ui.call("_api_error", {"error": "busy"}))],
				["error_version", func() -> void: ui.call("_error", ui.call("_api_error", {"error": "version"}))],
			]
			for st in states:
				(st[1] as Callable).call()
				await _frames(6)
				_scan_screen(ui.get("_root"), vp, str(st[0]), bad, seen)
			GameState.last_run = {}
			ui.call("close_lobby")
			# cutscene captions (act 1 has the longest English line)
			var cs: Node = load("res://scripts/Cutscene.gd").new()
			vp.add_child(cs)
			cs.call("play", CutsceneData.beats_for(CutsceneData.ACT_1_KEY))
			for i in (cs.get("_beats") as Array).size():
				if i > 0:
					cs.call("_advance_to_beat", i, false)
				await _frames(4)
				for c in [cs.get("_caption"), cs.get("_skip_btn")]:
					seen[0] += 1
					var why := SbKit.overflow_reason(c as Control)
					if why != "":
						bad.append("cut%d %s: %s" % [i, (c as Control).name, why])
				var pr := (cs.get("_caption_panel") as Control).get_global_rect()
				if pr.end.y > float(CANVASES[size_name].y) - float(INSETS[size_name].bottom) + 1.0:
					bad.append("cut%d caption box below the safe bottom" % i)
			cs.queue_free()
			get_tree().paused = false
			_check(bad.is_empty() and seen[0] > 90, "no text clipped or off screen: %s %s (%d texts)" % [size_name, code, seen[0]], "; ".join(PackedStringArray(bad.slice(0, 4))))
			await _clear_popups()
			vp.queue_free()
			await _frames(2)
	SbKit.fake_insets = null
	if lang != null:
		lang.call("apply", "en")
	return true


func _scan_screen(root: Variant, vp: Viewport, st: String, bad: Array[String], seen: Array) -> void:
	if root == null or not is_instance_valid(root):
		bad.append("%s: no screen" % st)
		return
	var panel := (root as Node).get("panel_box") as Control
	var safe := SbKit.safe_rect(vp)
	if not safe.grow(1.0).encloses(panel.get_global_rect()):
		bad.append("%s: panel %s outside the safe area %s" % [st, panel.get_global_rect(), safe])
	var nodes := (root as Node).find_children("*", "Label", true, false)
	nodes.append_array((root as Node).find_children("*", "Button", true, false))
	var scroll: Control = (root as Node).find_child("BoardScroll", true, false) as Control
	for n in nodes:
		var c := n as Control
		if not c.is_visible_in_tree() or (c is Label and (c as Label).text == ""):
			continue
		if scroll != null and scroll.is_ancestor_of(c) and not scroll.get_global_rect().encloses(c.get_global_rect()):
			continue		# scrolled rows below the fold
		seen[0] += 1
		var why := SbKit.overflow_reason(c)
		if why != "" and not (why.begins_with("text below SMALL") and c is Button and (c as Button).text == ""):
			bad.append("%s %s '%s': %s" % [st, c.name, str(c.get("text")).left(20), why])
		if c is Button and (c.size.x < SbTheme.MIN_TOUCH.x - 0.5 or c.size.y < SbTheme.MIN_TOUCH.y - 0.5):
			bad.append("%s %s too small %s" % [st, c.name, c.size])


## Sim pass r1, finding 2: the iOS keyboard covered the buttons of the text screens. With a faked keyboard
## (42% of the window, in window pixels, converted by the screen itself) the field and every button of the
## challenge code, pilot name (both variants) and co-op join screens sit above it at the three canvases; a
## tap outside the field and the return key put the keyboard away (the field lets go of focus).
func t_keyboard() -> bool:
	var OnlineUIScript: GDScript = load("res://scripts/OnlineUI.gd")
	var win: Vector2i = DisplayServer.window_get_size()
	for size_name in CANVASES.keys():
		SbKit.fake_insets = INSETS[size_name]
		var canvas: Vector2i = CANVASES[size_name]
		var vp := SubViewport.new()
		vp.size = canvas
		vp.gui_disable_input = true
		add_child(vp)
		var host := FakeHost.new()
		vp.add_child(host)
		var ui: Node = load("res://scripts/net/CoopLobbyUI.gd").new()
		ui.set("host", host)
		vp.add_child(ui)
		var fake := FakeApi.new()
		fake.hang = true
		ui.remove_child(ui.get("api"))
		(ui.get("api") as Node).queue_free()
		ui.set("api", fake)
		ui.add_child(fake)
		OnlineUIScript.set("fake_keyboard_px", int(0.42 * float(win.y if win.y > 0 else canvas.y)))
		var bad: Array[String] = []
		var kh: float = 0.0
		var screens: Array = [
			["code", func() -> void: ui.call("open_code_entry"), ["CodeEdit", "FindButton", "BackButton"]],
			["name", func() -> void: ui.call("open_name_prompt", Callable(), false), ["NameEdit", "SaveButton", "CancelButton"]],
			["name_first", func() -> void: ui.call("open_name_prompt", Callable(), true), ["NameEdit", "SaveButton", "LaterButton"]],
			["join", func() -> void: ui.call("_join_screen"), ["CodeEdit", "JoinButton", "BackButton"]],
		]
		for sc in screens:
			(sc[1] as Callable).call()
			await _frames(6)
			kh = float(ui.call("keyboard_canvas_height"))
			var top_of_kb: float = float(canvas.y) - kh
			for n in sc[2]:
				var c := _find(ui.get("_root"), str(n))
				if c == null or not c.is_visible_in_tree():
					bad.append("%s: no %s" % [sc[0], n])
					continue
				var r := c.get_global_rect()
				if r.end.y > top_of_kb + 0.5 or r.position.y < 0.0:
					bad.append("%s %s %s not above the keyboard (top %.0f)" % [sc[0], n, r, top_of_kb])
		_check(kh > float(canvas.y) * 0.3 and bad.is_empty(), "keyboard up (%.0f canvas px): field and buttons above it, %s" % [kh, size_name], "; ".join(PackedStringArray(bad.slice(0, 3))))
		OnlineUIScript.set("fake_keyboard_px", 0)
		ui.call("open_code_entry")
		await _frames(6)
		var find := _find(ui.get("_root"), "FindButton")
		var panel: Control = (ui.get("_root") as Object).get("panel_box")
		var mid: float = panel.get_global_rect().get_center().y if panel != null else 0.0
		_check(find != null and absf(mid - (float(canvas.y) + float(INSETS[size_name].top) - float(INSETS[size_name].bottom)) * 0.5) < 2.0,
			"keyboard down: the panel is centred again, %s" % size_name, "centre %.0f" % mid)
		OnlineUIScript.set("fake_keyboard_px", -1)
		ui.call("close_lobby")
		await _clear_popups()
		vp.queue_free()
		await _frames(2)
	SbKit.fake_insets = null
	# Real taps in the main window: outside the field and the return key let go of the field.
	var ui2 := _new_ui("res://scripts/OnlineUI.gd")
	ui2.call("open_code_entry")
	await _frames(4)
	var edit := _find(ui2.get("_root"), "CodeEdit") as LineEdit
	_check(edit != null and edit.has_focus(), "the code field has the keyboard when the screen opens")
	await _tap_at(Vector2(12.0, 12.0))
	_check(edit != null and not edit.has_focus(), "a tap outside the field puts the keyboard away")
	await _tap(edit)
	_check(edit.has_focus(), "a tap on the field brings it back")
	await _key(KEY_ENTER)
	await _frames(2)
	_check(not edit.has_focus(), "the return key puts the keyboard away")
	await _free_ui(ui2)
	return true
