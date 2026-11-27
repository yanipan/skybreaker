extends Node
## Quality pass walkthrough driver. Observes the real game and plays it with REAL
## touch events (Input.parse_input_event, InputEventScreenTouch/Drag) like a
## player's fingers. Reads game state only to decide where a finger goes and to
## log what happened; never calls gameplay functions, never writes saves itself.
## Modes: walk (first-session walkthrough, 3 runs), launch (time to interactive
## start screen, then quit), menus (frame times on menus).
## 27/11 (UI kit screens): buttons are found by node name first (NewGameButton,
## PlayAgainButton, ...), text second. One-time guides (SbCoach) are logged
## (guide_shown / guide_closed). The naive persona (run 1) answers a guide the way a
## child would: about NAIVE_REACT_SECS after it appears it does what the guide says
## (hold / tap / slide / fly there), logged as naive_reaction with the reason.

var mode: String = "walk"

const OUT_REL := "docs/quality/baseline/walkthrough"
const RUN_CAP_SECS := 480.0          ## ~8 min of play per run
const PERIODIC_SECS := 2.0
const NAIVE_REACT_SECS := 2.0
## English key -> node name of the kit screens (used before any text search).
const NAMES := {"NEW GAME": "NewGameButton", "PLAY AGAIN": "PlayAgainButton", "MAIN MENU": "MainMenuButton",
	"RESUME": "ResumeButton", "LEAVE": "LeaveButton", "SKIP": "SkipButton", "SETTINGS": "SettingsButton",
	"LEADERBOARD": "LeaderboardButton", "CO-OP": "CoopButton", "BACK": "BackButton", "CONTINUE": "ContinueButton"}

var _out: String = ""
var _frames_dir: String = ""
var _events_f: FileAccess
var _frames_f: FileAccess
var _texts_f: FileAccess
var _t0_unix: float = 0.0

var _screen: String = ""
var _screen_t: float = 0.0
var _run: int = 0
var _run_time: float = 0.0            ## game seconds in Main while not paused
var _run_wall0: float = 0.0
var _flags: Dictionary = {}
var _taps: int = 0
var _taps_at_first_play: int = -1
var _last_periodic: float = -100.0
var _texts_seen: Dictionary = {}
var _pending_text: Array = []
var _text_scan_t: float = 0.0
var _mc: Node = null                  ## MobileControls
var _shop: Node = null
var _cutscene: Node = null
var _pilot: int = 0
var _fingers: Dictionary = {}         ## index -> canvas pos
var _finger_speed: float = 600.0
var _wander_target: Vector2 = Vector2.ZERO
var _wander_t: float = 0.0
var _clumsy_target_x: float = 408.0
var _clumsy_t: float = 0.0
var _fire_cycle_t: float = 0.0
var _bullet_last: Dictionary = {}
var _last_hp: float = -1.0
var _last_shield: float = -1.0
var _last_score: int = -1
var _pickup_watch: Dictionary = {}
var _stats: Dictionary = {}
var _busy_capture: int = 0
var _capturing_enabled: bool = true
var _pause_wanted: bool = false
var _resuming: bool = false
## frame timing
var _ft_last_us: int = 0
var _ft_rec: bool = false
var _ft: PackedFloat32Array = PackedFloat32Array()
var _ft_cpu: PackedFloat32Array = PackedFloat32Array()
## guides
var _guide_id: String = ""
var _guide_t: float = 0.0
var _guide_target: Variant = null
var _naive_hold: bool = false
var _naive_slot: int = 0
var _naive_steer_to: Vector2 = Vector2.INF
var _game_over_logged: bool = false
var _last_frame_hash: int = 0
var _last_frame_label: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	_t0_unix = Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0
	var out_override := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qout="):
			out_override = a.trim_prefix("--qout=")
	_out = out_override if out_override != "" else ProjectSettings.globalize_path("res://" + OUT_REL)
	if not OS.get_user_data_dir().contains("/qa_home_A/"):
		push_error("QWALK refusing to run: user data dir is not under qa_home_A (%s)" % OS.get_user_data_dir())
		get_tree().quit(2)
		return
	_frames_dir = _out + "/frames"
	DirAccess.make_dir_recursive_absolute(_frames_dir)
	get_tree().node_added.connect(_on_node_added)
	if mode == "walk":
		_events_f = FileAccess.open(_out + "/events.jsonl", FileAccess.WRITE)
		_frames_f = FileAccess.open(_out + "/frames.jsonl", FileAccess.WRITE)
		_texts_f = FileAccess.open(_out + "/texts.jsonl", FileAccess.WRITE)
		_log("driver_ready", {"user_data_dir": OS.get_user_data_dir(), "window": str(DisplayServer.window_get_size()),
			"engine_ticks_ms": Time.get_ticks_msec()})
		_walk.call_deferred()
	elif mode == "launch":
		_launch.call_deferred()
	elif mode == "menus":
		_capturing_enabled = false
		_menus.call_deferred()
	elif mode == "shop":
		_capturing_enabled = false
		_shop_only.call_deferred()


# ---------------------------------------------------------------- helpers

func now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _log(ev: String, detail: Dictionary = {}) -> void:
	var rec := {"t": snappedf(now(), 0.001), "run": _run, "run_t": snappedf(_run_time, 0.01), "screen": _screen, "ev": ev}
	rec.merge(detail)
	print("QEV ", JSON.stringify(rec))
	if _events_f != null:
		_events_f.store_line(JSON.stringify(rec))
		_events_f.flush()


func _first(key: String, detail: Dictionary = {}) -> void:
	var k := "%d:%s" % [_run, key]
	if _flags.has(k):
		return
	_flags[k] = true
	_log("first_" + key, detail)


func _count(key: String) -> void:
	var k := "%d:%s" % [_run, key]
	_stats[k] = int(_stats.get(k, 0)) + 1


func _wait(secs: float) -> void:
	var end := now() + secs
	while now() < end:
		await get_tree().process_frame


func _until(cond: Callable, timeout: float) -> bool:
	var end := now() + timeout
	while now() < end:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


func _canvas_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _to_win(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * p


func _node_canvas_center(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


## Every visible control in the tree whose text (or a child Label's text)
## matches. Returns the topmost-looking candidate (last in tree order).
func _find_button(pattern: String) -> Control:
	var nm: String = NAMES.get(pattern.to_upper(), "")
	if nm != "":
		var byname: Control = null
		for n in get_tree().root.find_children(nm, "Control", true, false):
			var c := n as Control
			if c != null and c.is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
				byname = c
		if byname != null:
			return byname
	var best: Control = null
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == null or not c.is_visible_in_tree():
			continue
		var txt := ""
		if c is BaseButton and "text" in c:
			txt = str(c.get("text"))
		elif c.mouse_filter == Control.MOUSE_FILTER_STOP and not (c is Label):
			for ch in c.get_children():
				if ch is Label:
					txt = (ch as Label).text
					break
		if txt == "":
			continue
		if txt.strip_edges().to_upper().contains(pattern.to_upper()):
			if c is BaseButton and (c as BaseButton).disabled:
				continue
			best = c
	return best


func _touch(idx: int, p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _to_win(p)
	e.pressed = pressed
	Input.parse_input_event(e)
	if pressed:
		_fingers[idx] = p
	else:
		_fingers.erase(idx)


func _drag(idx: int, p: Vector2, dt: float) -> void:
	var from: Vector2 = _fingers.get(idx, p)
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = _to_win(p)
	e.relative = _to_win(p) - _to_win(from)
	e.velocity = e.relative / maxf(dt, 0.001)
	Input.parse_input_event(e)
	_fingers[idx] = p


func _tap_at(p: Vector2, label: String) -> void:
	_touch(0, p, true)
	await _wait(0.09)
	_touch(0, p, false)
	_taps += 1
	_log("tap", {"what": label, "at": [snappedf(p.x, 1), snappedf(p.y, 1)], "taps_total": _taps})


func _tap_button(pattern: String, timeout: float = 15.0) -> bool:
	var ok := await _until(func() -> bool: return _find_button(pattern) != null, timeout)
	if not ok:
		_log("tap_target_missing", {"what": pattern})
		return false
	var b := _find_button(pattern)
	await _tap_at(_node_canvas_center(b), pattern)
	return true


func _release_all() -> void:
	for idx in _fingers.keys():
		_touch(idx, _fingers[idx], false)


# ---------------------------------------------------------------- tracking

func _on_node_added(n: Node) -> void:
	var s: Script = n.get_script()
	var path: String = s.resource_path if s != null else ""
	if path.ends_with("/MobileControls.gd"):
		# Desktop debug run stands in for a phone: show the touch overlay that a
		# phone build shows by itself (OS.has_feature("mobile")).
		n.set("force_visible", true)
		_mc = n
	elif path.ends_with("/StarbaseShop.gd"):
		_shop = n
	elif path.ends_with("/Cutscene.gd"):
		_cutscene = n
	if "text" in n and (n is CanvasItem):
		_pending_text.append(weakref(n))
	if n.is_in_group(&"pickups") or path.ends_with("/Pickup.gd"):
		pass


func _screen_label() -> String:
	var cs := get_tree().current_scene
	if cs == null:
		return "none"
	var n := String(cs.name)
	if n == "Boot":
		return "splash" if not bool(cs.get("_splash_done")) else "title_loader"
	if n == "StartScreen":
		if cs.get("_settings_layer") != null:
			return "start_settings"
		var cp = cs.get("_confirm_popup")
		if cp != null and is_instance_valid(cp) and not bool(cp.get("closing")):
			return "start_confirm"
		var cu = cs.get("_coop_ui")
		if cu != null and is_instance_valid(cu) and cu.get("_root") != null and is_instance_valid(cu.get("_root")):
			return "start_coop"
		var ou = cs.get("_online_ui")
		if ou != null and is_instance_valid(ou) and ou.get("_root") != null and is_instance_valid(ou.get("_root")):
			return "start_online"
		if bool(cs.get("_transitioning")):
			return "start_leaving"
		return "start"
	if n == "Main":
		if _cutscene != null and is_instance_valid(_cutscene):
			return "cutscene"
		if _shop != null and is_instance_valid(_shop):
			return "shop"
		if cs.get("_game_over_layer") != null:
			return "game_over"
		if cs.get("_pause_layer") != null:
			return "pause"
		if bool(cs.get("_death_active")):
			return "death"
		if bool(cs.get("_warp_active")):
			return "warp"
		if bool(cs.get("_entry_active")):
			return "entry"
		if bool(cs.get("_resume_countdown_active")):
			return "get_ready"
		if get_tree().paused:
			return "paused_other"
		return "play"
	return n


func _process(delta: float) -> void:
	var us := Time.get_ticks_usec()
	if _ft_last_us > 0 and _ft_rec:
		_ft.append((us - _ft_last_us) / 1000.0)
		_ft_cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_ft_last_us = us
	var s := _screen_label()
	if s != _screen:
		var prev := _screen
		_screen = s
		_screen_t = now()
		if mode == "walk":
			_log("screen", {"from": prev, "to": s})
			if s == "play":
				_first("play_screen")
				if _taps_at_first_play < 0 and _run == 1:
					_taps_at_first_play = _taps
					_log("taps_launch_to_gameplay", {"taps": _taps})
			_capture(s)
			_settle_capture(s)
			if s != "play":
				_release_all()
	var cs := get_tree().current_scene
	if cs != null and String(cs.name) == "Main" and not get_tree().paused and _run > 0:
		_run_time += delta
	if mode == "walk":
		_track_texts(delta)
		_track_play()
		_track_guides()
		_track_game_over()
		if _run > 0 and cs != null and String(cs.name) == "Main" and now() - _last_periodic >= PERIODIC_SECS:
			_last_periodic = now()
			_capture(_screen)
	if _screen == "pause" and not _pause_wanted and not _resuming and cs != null and String(cs.name) == "Main":
		_auto_resume()
	if (_pilot > 0) and _screen == "play":
		_pilot_tick(delta)


## The window lost focus (another app took it): Main pauses itself. Not part
## of the player's session: log it and tap RESUME like a player would.
func _auto_resume() -> void:
	_resuming = true
	_log("unrequested_pause_focus_loss")
	_count("focus_pauses")
	await _wait(0.8)
	DisplayServer.window_move_to_foreground()
	await _tap_button("RESUME", 5.0)
	await _until(func() -> bool: return _screen != "pause", 5.0)
	_resuming = false


func _settle_capture(s: String) -> void:
	await _wait(0.6)
	if _screen == s:
		_capture(s + "_settled")


func _capture(label: String) -> void:
	if not _capturing_enabled or mode != "walk":
		return
	if _busy_capture > 3:
		return
	_busy_capture += 1
	var launch_s := now()
	var run_t := _run_time
	var run := _run
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	# Stale picture check: the window can stop drawing while covered by another window (test noise).
	var small: Image = img.duplicate()
	small.resize(24, 48, Image.INTERPOLATE_NEAREST)
	var h: int = hash(small.get_data())
	if h == _last_frame_hash and label != _last_frame_label and not label.ends_with("_settled"):
		_log("stale_frame", {"label": label, "same_as": _last_frame_label})
		_count("stale_frames")
	_last_frame_hash = h
	_last_frame_label = label
	var mm := int(launch_s) / 60
	var ss := int(launch_s) % 60
	var fname := "run%d_%02d%02d_%s.jpg" % [run, mm, ss, label]
	var i := 1
	while FileAccess.file_exists(_frames_dir + "/" + fname):
		i += 1
		fname = "run%d_%02d%02d_%s_%d.jpg" % [run, mm, ss, label, i]
	var path := _frames_dir + "/" + fname
	# Reserve the name now (the save runs on a worker thread).
	var fr := FileAccess.open(path, FileAccess.WRITE)
	fr.close()
	_frames_f.store_line(JSON.stringify({"file": fname, "t": snappedf(launch_s, 0.01), "run": run,
		"run_t": snappedf(run_t, 0.1), "label": label, "w": img.get_width(), "h": img.get_height()}))
	_frames_f.flush()
	WorkerThreadPool.add_task(func() -> void:
		img.save_jpg(path, 0.85)
		_capture_done.call_deferred())


func _capture_done() -> void:
	_busy_capture -= 1


static func _norm(t: String) -> String:
	var r := RegEx.new()
	r.compile("[0-9]+")
	return r.sub(t.strip_edges(), "#", true)


func _track_texts(delta: float) -> void:
	_text_scan_t += delta
	if _text_scan_t < 0.2:
		return
	_text_scan_t = 0.0
	var nodes: Array = []
	for w in _pending_text:
		var n = w.get_ref()
		if n != null:
			nodes.append(n)
	_pending_text = _pending_text.filter(func(w) -> bool: return w.get_ref() != null)
	for n in nodes:
		if not is_instance_valid(n):
			continue
		var ci := n as CanvasItem
		if ci == null or not ci.is_visible_in_tree():
			continue
		var txt := str(n.get("text"))
		if txt.strip_edges() == "":
			continue
		var key := _norm(txt)
		if _texts_seen.has(key):
			continue
		_texts_seen[key] = true
		var rec := {"t": snappedf(now(), 0.01), "run": _run, "run_t": snappedf(_run_time, 0.1), "screen": _screen,
			"text": txt, "node": n.get_class()}
		if _texts_f != null:
			_texts_f.store_line(JSON.stringify(rec))
			_texts_f.flush()


func _track_play() -> void:
	if _run <= 0:
		return
	var cs := get_tree().current_scene
	if cs == null or String(cs.name) != "Main":
		return
	var vr := Rect2(Vector2.ZERO, _canvas_size())
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Node2D and vr.has_point((e as Node2D).global_position):
			_first("enemy_on_screen", {"type": int(e.get("type")) if "type" in e else -1})
			break
	if get_tree().get_nodes_in_group(&"player_bullets").size() > 0 or get_tree().get_nodes_in_group(&"player_torpedoes").size() > 0:
		_first("shot_fired")
	var mk: int = GameState.mission_kills
	if _last_score >= 0 and mk > _last_score:
		_first("kill", {"mission_kills": mk, "score": GameState.run_score})
		for i in mk - _last_score:
			_count("kills")
	_last_score = mk
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p != null and "hp" in p:
		var hp := float(p.get("hp"))
		var sh := float(p.get("shield"))
		if _last_hp >= 0 and (hp < _last_hp - 0.01 or sh < _last_shield - 0.5):
			_first("damage", {"hp": hp, "shield": sh})
			_count("damage_events")
		_last_hp = hp
		_last_shield = sh
		for pk in get_tree().get_nodes_in_group(&"pickups"):
			var id := pk.get_instance_id()
			if not _pickup_watch.has(id):
				_pickup_watch[id] = true
				_first("pickup_on_screen", {"type": int(pk.get("type")) if "type" in pk else -1})
				pk.tree_exiting.connect(_on_pickup_exit.bind(pk, int(pk.get("type")) if "type" in pk else -1))
	if get_tree().get_nodes_in_group(&"starbases").size() > 0:
		_first("starbase_on_screen")
	if get_tree().get_nodes_in_group(&"bosses").size() > 0:
		_first("boss_on_screen")


## One-time guides (SbCoach): logged when they appear and close; the naive pilot reacts to them.
func _track_guides() -> void:
	var c: SbCoach = SbCoach.current()
	var id: String = c.guide_id if c != null else ""
	if id != _guide_id:
		if _guide_id != "":
			_log("guide_closed", {"id": _guide_id, "up_secs": snappedf(now() - _guide_t, 0.01)})
		_guide_id = id
		_guide_t = now()
		if c != null:
			_guide_target = c.target if c.target != null else c.point
			_log("guide_shown", {"id": id, "text": c.text(), "pilot": _pilot})
			_count("guides")
			_capture("guide_" + id)
			if _pilot == 1:
				_naive_react.call_deferred(id, c.text(), _guide_t)


func _guide_point(t: Variant) -> Vector2:
	if t is Control and is_instance_valid(t):
		return _node_canvas_center(t as Control)
	if t is Vector2:
		return t
	return Vector2(-1, -1)


## A child reads the bubble, waits a moment, then does exactly what it says where the arrow points.
func _naive_react(id: String, text: String, shown_t: float) -> void:
	await _wait(NAIVE_REACT_SECS)
	if _pilot != 1:
		return
	var at: Vector2 = _guide_point(_guide_target if _guide_id == id else null)
	var still_up: bool = _guide_id == id
	var upper := text.to_upper()
	var reason := "guide '%s' on screen for %.1f s%s" % [text, now() - shown_t, "" if still_up else " (already closed)"]
	if upper.contains("HOLD"):
		if at.x < 0:
			at = _fire_point()
		_naive_hold = true
		_naive_slot = 0
		if not _fingers.has(1) and at.x >= 0:
			_touch(1, at, true)
			_first("fire_control_pressed")
		_log("naive_reaction", {"guide": id, "action": "holds a finger where the arrow points and keeps it there", "at": [snappedf(at.x, 1), snappedf(at.y, 1)], "reason": reason})
	elif upper.contains("TAP"):
		if at.x >= 0:
			_touch(2, at, true)
			await _wait(0.09)
			_touch(2, at, false)
			_taps += 1
		_log("naive_reaction", {"guide": id, "action": "taps where the arrow points", "at": [snappedf(at.x, 1), snappedf(at.y, 1)], "reason": reason})
	elif upper.contains("SLIDE"):
		var wheel := _mc.get_node_or_null("FIRE_WHEEL") if _mc != null and is_instance_valid(_mc) else null
		if wheel != null:
			var from: Vector2 = _fingers.get(1, wheel.call("slot_center", 0))
			if not _fingers.has(1):
				_touch(1, from, true)
			_naive_slot = (_naive_slot + 1) % 3
			var to: Vector2 = wheel.call("slot_center", _naive_slot)
			for i in range(1, 9):
				_drag(1, from.lerp(to, i / 8.0), 1.0 / 60.0)
				await get_tree().process_frame
			if not _naive_hold:
				_touch(1, to, false)
		_log("naive_reaction", {"guide": id, "action": "slides the finger on the wheel to the next gun", "reason": reason})
	elif upper.contains("FLY") or upper.contains("DRAG"):
		if upper.contains("FLY") and at.x >= 0:
			_naive_steer_to = at
			_log("naive_reaction", {"guide": id, "action": "steers the ship to where the arrow points", "at": [snappedf(at.x, 1), snappedf(at.y, 1)], "reason": reason})
		else:
			_log("naive_reaction", {"guide": id, "action": "keeps dragging the ship (already doing what it says)", "reason": reason})
	else:
		_log("naive_reaction", {"guide": id, "action": "none (does not know what to do)", "reason": reason})


## The texts of the game over card, once per card.
func _track_game_over() -> void:
	if _screen != "game_over":
		_game_over_logged = false
		return
	if _game_over_logged or now() - _screen_t < 2.5:
		return
	_game_over_logged = true
	var cs := get_tree().current_scene
	var layer: Node = cs.get("_game_over_layer") if cs != null else null
	if layer == null or not is_instance_valid(layer):
		return
	var texts: Array = []
	for n in layer.find_children("*", "", true, false):
		if (n is Label or n is Button) and str(n.get("text")).strip_edges() != "" and (n as CanvasItem).is_visible_in_tree():
			texts.append(str(n.get("text")))
	_log("game_over_card", {"texts": texts, "score": GameState.run_score, "sector": GameState.current_level})


func _on_pickup_exit(pk: Node2D, kind: int) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null or not is_instance_valid(pk):
		return
	if pk.global_position.distance_to(p.global_position) < 110.0:
		_first("pickup_collected", {"type": kind})
		_count("pickups")
		_log("pickup", {"type": kind})


func _on_player_died() -> void:
	_first("death")
	_count("deaths")
	_log("death", {"lives_before": GameState.lives})


# ---------------------------------------------------------------- pilots

func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


func _over_controls(p: Vector2) -> bool:
	if _mc != null and is_instance_valid(_mc) and _mc.has_method("_over_controls"):
		return bool(_mc.call("_over_controls", _to_win(p))) or bool(_mc.call("_over_controls", p))
	return false


func _fire_point() -> Vector2:
	if _mc == null or not is_instance_valid(_mc):
		return Vector2(-1, -1)
	var wheel := _mc.get_node_or_null("FIRE_WHEEL")
	if wheel == null:
		return Vector2(-1, -1)
	return wheel.call("slot_center", 0)


func _steer_to(ship_target: Vector2, delta: float) -> void:
	var p := _player()
	if p == null:
		return
	var vs := _canvas_size()
	var off: float = float(p.get("thumb_offset")) if "thumb_offset" in p else 150.0
	var ft := ship_target + Vector2(0, off)
	ft.x = clampf(ft.x, 24.0, vs.x - 24.0)
	ft.y = clampf(ft.y, vs.y * 0.30, vs.y - 16.0)
	if not _fingers.has(0):
		var start: Vector2 = p.global_position + Vector2(0, off)
		start.x = clampf(start.x, 24.0, vs.x - 24.0)
		start.y = clampf(start.y, vs.y * 0.30, vs.y - 16.0)
		var tries := 0
		while _over_controls(start) and tries < 20:
			start.y -= 30.0
			tries += 1
		_touch(0, start, true)
		_count("steer_touches")
		return
	var cur: Vector2 = _fingers[0]
	var step := _finger_speed * delta
	var nxt := cur.move_toward(ft, step)
	if nxt.distance_to(cur) > 0.5:
		_drag(0, nxt, delta)


func _set_fire(on: bool) -> void:
	var has := _fingers.has(1)
	if on and not has:
		var fp := _fire_point()
		if fp.x < 0:
			return
		_touch(1, fp, true)
		_first("fire_control_pressed")
	elif not on and has:
		_touch(1, _fingers[1], false)


func _nearest_enemy(from: Vector2) -> Node2D:
	var best: Node2D = null
	var bd := INF
	var vr := Rect2(Vector2(0, -40), _canvas_size() + Vector2(0, 40))
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n := e as Node2D
		if n == null or not vr.has_point(n.global_position):
			continue
		var d := absf(n.global_position.x - from.x) + 0.3 * absf(n.global_position.y - from.y)
		if d < bd:
			bd = d
			best = n
	return best


func _pilot_tick(delta: float) -> void:
	var p := _player()
	if p == null:
		return
	var vs := _canvas_size()
	var ship := p.global_position
	match _pilot:
		1:
			_finger_speed = 520.0
			if _naive_hold and not _fingers.has(1):
				# Back in play after a death or a menu: the thumb goes back where the guide said.
				var wheel := _mc.get_node_or_null("FIRE_WHEEL") if _mc != null and is_instance_valid(_mc) else null
				if wheel != null:
					_touch(1, wheel.call("slot_center", _naive_slot), true)
					_count("naive_rehold")
			if _naive_steer_to != Vector2.INF:
				_steer_to(_naive_steer_to, delta)
				if ship.distance_to(_naive_steer_to) < 60.0 or get_tree().get_nodes_in_group(&"starbases").is_empty():
					_naive_steer_to = Vector2.INF
				return
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(1.5, 3.0)
				_wander_target = Vector2(randf_range(110, vs.x - 110), randf_range(vs.y * 0.55, vs.y * 0.80))
			_steer_to(_wander_target, delta)
		2:
			_finger_speed = 430.0
			_clumsy_t -= delta
			if _clumsy_t <= 0.0:
				_clumsy_t = 0.75   # slow reaction: re-aim only every 0.75 s
				var e := _nearest_enemy(ship)
				_clumsy_target_x = e.global_position.x if e != null else vs.x * 0.5
			_steer_to(Vector2(_clumsy_target_x, vs.y * 0.76), delta)
			_fire_cycle_t += delta
			var on := fmod(_fire_cycle_t, 4.7) < 3.5
			_set_fire(on)
		3:
			_finger_speed = 1700.0
			_set_fire(true)
			_steer_to(_competent_target(p, delta), delta)


func _competent_target(p: Node2D, delta: float) -> Vector2:
	var vs := _canvas_size()
	var ship := p.global_position
	var home_y := vs.y * 0.74
	# 1. Dodge: predict where each enemy shot crosses the ship's row.
	var push := 0.0
	var danger := false
	var seen := {}
	for b in get_tree().get_nodes_in_group(&"enemy_bullets"):
		var n := b as Node2D
		if n == null:
			continue
		var id := n.get_instance_id()
		seen[id] = true
		var bp := n.global_position
		var vel := Vector2.ZERO
		if _bullet_last.has(id):
			vel = (bp - _bullet_last[id]) / maxf(delta, 0.001)
		_bullet_last[id] = bp
		var rel := bp - ship
		if rel.length() < 95.0:
			danger = true
			push += -signf(rel.x if absf(rel.x) > 1 else randf() - 0.5) * 3.0
			continue
		if vel.y > 20.0 and rel.y < 0 and rel.y > -520:
			var t := -rel.y / vel.y
			if t < 1.1:
				var px := bp.x + vel.x * t
				if absf(px - ship.x) < 75.0:
					danger = true
					push += -signf(px - ship.x if absf(px - ship.x) > 1 else randf() - 0.5) * (1.3 - t)
	for id in _bullet_last.keys():
		if not seen.has(id):
			_bullet_last.erase(id)
	# Rams: keep off bodies.
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n := e as Node2D
		if n == null:
			continue
		var rel := n.global_position - ship
		if rel.length() < 170.0 and rel.y > -260:
			danger = true
			push += -signf(rel.x if absf(rel.x) > 1 else 1.0) * 2.0
	if danger:
		var tx := ship.x + signf(push if push != 0 else 1.0) * 170.0
		if tx < 70 or tx > vs.x - 70:
			tx = ship.x - signf(push if push != 0 else 1.0) * 170.0
		return Vector2(clampf(tx, 60, vs.x - 60), home_y)
	# 2. Pickups in reach.
	var best_pk: Node2D = null
	var bd := INF
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		var n := pk as Node2D
		if n == null or n.global_position.y < vs.y * 0.25 or n.global_position.y > vs.y - 40:
			continue
		var d := n.global_position.distance_to(ship)
		if d < bd:
			bd = d
			best_pk = n
	if best_pk != null:
		return Vector2(best_pk.global_position.x, clampf(best_pk.global_position.y, vs.y * 0.45, vs.y * 0.85))
	# 3. Shop.
	var sb := get_tree().get_first_node_in_group(&"starbases") as Node2D
	if sb != null and sb.global_position.y > 60:
		return sb.global_position
	# 4. Line up under the nearest enemy.
	var e := _nearest_enemy(ship)
	if e != null:
		return Vector2(e.global_position.x, home_y)
	return Vector2(vs.x * 0.5, home_y)


# ---------------------------------------------------------------- walk script

func _walk() -> void:
	EventBus.player_died.connect(_on_player_died)
	# Launch: let the splash play (no tap), wait for the start screen.
	await _until(func() -> bool: return _screen == "start" and _find_button("NEW GAME") != null, 60.0)
	await RenderingServer.frame_post_draw
	_log("start_screen_interactive")
	await _wait(3.0)
	_capture("start_screen_idle")
	for r in [1, 2, 3]:
		await _do_run(r)
	_log("walk_done", {"stats": _stats})
	await _wait(1.0)
	get_tree().quit()


func _do_run(r: int) -> void:
	_run = r
	_run_time = 0.0
	_last_score = -1
	_last_hp = -1.0
	_bullet_last.clear()
	_pause_wanted = false
	_naive_hold = false
	_naive_steer_to = Vector2.INF
	_log("run_begin", {"pilot": r})
	if _screen.begins_with("start"):
		await _tap_button("NEW GAME")
	elif _screen == "game_over":
		await _tap_button("PLAY AGAIN")
	await _until(func() -> bool: return _screen != "game_over" and not _screen.begins_with("start"), 20.0)
	_pilot = r
	var capped := false
	while true:
		await get_tree().process_frame
		if _screen == "game_over":
			break
		if _screen == "shop":
			await _handle_shop(r)
		if _resuming:
			await _until(func() -> bool: return not _resuming, 10.0)
		if _run_time >= RUN_CAP_SECS and _screen == "play":
			capped = true
			break
		if _screen.begins_with("start") and _run_time > 5.0:
			break
	_pilot = 0
	_release_all()
	if capped:
		_log("run_cap_reached", {"run_t": _run_time})
		# Quit like a player: pause button, then MAIN MENU.
		_pause_wanted = true
		var pb := _mc.get_node_or_null("PAUSE") if _mc != null and is_instance_valid(_mc) else null
		if pb != null:
			await _tap_at(_node_canvas_center(pb), "PAUSE button")
		await _until(func() -> bool: return _screen == "pause", 5.0)
		await _wait(2.0)
		await _tap_button("MAIN MENU")
		await _until(func() -> bool: return _screen.begins_with("start"), 20.0)
		await _wait(3.0)
		_capture("start_after_quit")
	else:
		_log("run_end", {"run_t": _run_time, "score": GameState.run_score, "sector": GameState.current_level})
		await _wait(3.0)
		_capture("game_over_read")
		if r == 3:
			await _tap_button("MAIN MENU")
			await _until(func() -> bool: return _screen.begins_with("start"), 20.0)
			await _wait(4.0)
			_capture("start_after_runs")
	_log("run_stats", {"run": r, "run_t": _run_time, "score": GameState.run_score, "sector": GameState.current_level,
		"deaths": _stats.get("%d:deaths" % r, 0), "pickups": _stats.get("%d:pickups" % r, 0),
		"damage_events": _stats.get("%d:damage_events" % r, 0), "kills": _stats.get("%d:kills" % r, 0), "focus_pauses": _stats.get("%d:focus_pauses" % r, 0),
		"guides": _stats.get("%d:guides" % r, 0), "naive_rehold": _stats.get("%d:naive_rehold" % r, 0),
		"money": GameState.money})


func _handle_shop(r: int) -> void:
	_log("shop_open", {"money": GameState.money})
	await _wait(2.5)
	_capture("shop_read")
	var shop: Node = _shop if _shop != null and is_instance_valid(_shop) else null
	if r == 1 and _guide_id == "shop_buy":
		# The naive pilot does what the shop's guide says (handled like the play guides).
		await _until(func() -> bool: return _guide_id != "shop_buy", 6.0)
		await _wait(1.0)
		_capture("shop_after_guide")
	if r == 3 and shop != null:
		var best: Control = null
		var bp := 1 << 30
		var best_kind := ""
		var lr: Rect2 = shop._scroll.get_global_rect() if shop.get("_scroll") != null else Rect2(Vector2.ZERO, _canvas_size())
		for row in shop._item_rows:
			var b: Control = row.get("button")
			if b == null or not b.is_visible_in_tree() or not lr.encloses(b.get_global_rect()):
				continue
			var price: int = int(shop._price_for(row["kind"]))
			if price < 0 or price > GameState.money:
				continue
			if price < bp:
				bp = price
				best = b
				best_kind = str(row["kind"])
		if best != null:
			_log("shop_buy_attempt", {"price": bp, "item": best_kind})
			await _tap_at(_node_canvas_center(best), "BUY %s (%d)" % [best_kind, bp])
			await _wait(2.0)
			_log("shop_after_buy", {"money": GameState.money})
			_capture("shop_after_buy")
		else:
			_log("shop_nothing_affordable", {"money": GameState.money})
	await _tap_button("LEAVE")
	await _until(func() -> bool: return _screen != "shop", 10.0)


# ---------------------------------------------------------------- launch

func _launch() -> void:
	await _until(func() -> bool: return _screen == "splash", 30.0)
	await RenderingServer.frame_post_draw
	var boot_frame := Time.get_unix_time_from_system()
	await _until(func() -> bool: return _screen == "start" and _find_button("NEW GAME") != null, 60.0)
	await RenderingServer.frame_post_draw
	var ready_unix := Time.get_unix_time_from_system()
	print("QLAUNCH ", JSON.stringify({"boot_first_frame_unix": boot_frame, "start_interactive_unix": ready_unix,
		"engine_t0_unix": _t0_unix, "ticks_ms": Time.get_ticks_msec()}))
	get_tree().quit()


# ---------------------------------------------------------------- menus

func _measure(label: String, secs: float) -> void:
	await _wait(1.0)   # settle
	_ft = PackedFloat32Array()
	_ft_cpu = PackedFloat32Array()
	_ft_rec = true
	await _wait(secs)
	_ft_rec = false
	var a := Array(_ft)
	a.sort()
	var n := a.size()
	var sum := 0.0
	var o16 := 0
	var o33 := 0
	for v in a:
		sum += v
		if v > 16.7:
			o16 += 1
		if v > 33.4:
			o33 += 1
	var cpu := 0.0
	for v in _ft_cpu:
		cpu += v
	var rec := {"screen": label, "seen_as": _screen, "frames": n, "avg_ms": snappedf(sum / maxf(n, 1), 0.01),
		"p95_ms": snappedf(a[int(n * 0.95)] if n > 0 else 0.0, 0.01),
		"p99_ms": snappedf(a[mini(n - 1, int(n * 0.99))] if n > 0 else 0.0, 0.01),
		"max_ms": snappedf(a[n - 1] if n > 0 else 0.0, 0.01), "over_16_7": o16, "over_33": o33,
		"cpu_process_avg_ms": snappedf(cpu / maxf(_ft_cpu.size(), 1), 0.01),
		"window": str(DisplayServer.window_get_size())}
	print("QMEASURE ", JSON.stringify(rec))


func _menus() -> void:
	await _until(func() -> bool: return _screen == "start" and _find_button("NEW GAME") != null, 60.0)
	await _measure("start", 10.0)
	await _tap_button("SETTINGS")
	await _until(func() -> bool: return _screen == "start_settings", 5.0)
	await _measure("settings", 10.0)
	await _tap_button("BACK")
	await _until(func() -> bool: return _screen == "start", 5.0)
	await _wait(0.5)
	await _tap_button("LEADERBOARD")
	await _until(func() -> bool: return _screen == "start_online", 5.0)
	await _measure("leaderboard", 10.0)
	await _tap_button("BACK")
	await _until(func() -> bool: return _screen == "start", 5.0)
	await _wait(0.5)
	if await _tap_button("CO-OP", 3.0):
		await _until(func() -> bool: return _screen == "start_coop", 5.0)
		await _measure("coop_lobby", 10.0)
		await _tap_button("BACK")
		await _until(func() -> bool: return _screen == "start", 5.0)
		await _wait(0.5)
	await _tap_button("NEW GAME")
	await _until(func() -> bool: return _screen == "cutscene", 20.0)
	await _wait(1.0)
	await _tap_button("SKIP")
	await _until(func() -> bool: return _screen == "play", 30.0)
	_pilot = 3
	await _wait(4.0)
	_pilot = 0
	_release_all()
	_pause_wanted = true
	var pb := _mc.get_node_or_null("PAUSE") if _mc != null and is_instance_valid(_mc) else null
	if pb != null:
		await _tap_at(_node_canvas_center(pb), "PAUSE")
	await _until(func() -> bool: return _screen == "pause", 5.0)
	await _measure("pause", 10.0)
	await _tap_button("RESUME")
	_pause_wanted = false
	await _until(func() -> bool: return _screen == "play" or _screen == "get_ready", 10.0)
	# Play (competent autopilot) until the sector 3 shop (always offered before boss 4).
	_pilot = 3
	var ok := await _until(func() -> bool: return _screen == "shop" or _screen == "game_over", 420.0)
	_pilot = 0
	_release_all()
	if ok and _screen == "shop":
		await _measure("shop", 10.0)
	else:
		print("QMEASURE ", JSON.stringify({"screen": "shop", "error": "shop not reached", "seen_as": _screen}))
	get_tree().quit()


## Frame times in the starbase shop only: NEW GAME, SKIP intro, competent
## autopilot until a shop opens (PLAY AGAIN after a game over, max 4 runs).
func _shop_only() -> void:
	await _until(func() -> bool: return _screen == "start" and _find_button("NEW GAME") != null, 60.0)
	await _tap_button("NEW GAME")
	await _until(func() -> bool: return _screen == "cutscene", 20.0)
	await _wait(1.0)
	await _tap_button("SKIP")
	for attempt in 8:
		await _until(func() -> bool: return _screen == "play", 30.0)
		_pilot = 3
		await _until(func() -> bool: return _screen == "shop" or _screen == "game_over", 600.0)
		_pilot = 0
		_release_all()
		if _screen == "shop":
			await _measure("shop", 10.0)
			break
		print("QMEASURE_NOTE game over before a shop, attempt ", attempt + 1)
		await _wait(2.0)
		await _tap_button("PLAY AGAIN")
	get_tree().quit()
