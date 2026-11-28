extends Node
## In-play screens real-input test (scenes/tools/QHudTest.tscn, hud screen pass 27/11/2026).
## Covers the HUD, pause, game over, victory, co-op end card, the touch controls' drawing changes, the
## first-run guides, the shake cap and the popup cap. Every press is a REAL event through
## Input.parse_input_event (finger touch, which the engine also turns into the emulated mouse click; Escape
## and the OS back notification for back). Main runs as the real current scene.
## Own prefs file (user://q_hud_test_prefs.cfg). Run it under a private HOME: it saves a run like the game does.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QHudTest.tscn

const MAIN := "res://scenes/main/Main.tscn"
const START := "res://scenes/main/StartScreen.tscn"
const PREFS := "user://q_hud_test_prefs.cfg"
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const FakeClient := preload("res://scripts/tools/quality/q_hud_fake_client.gd")

var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
var runner := false
var passed := 0
var failed := 0
var _backups: Dictionary = {}


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QHudTestRunner"
	get_tree().root.add_child.call_deferred(r)


## `-- --only=t_a,t_b` runs just those tests (mutation checks).
var _only: PackedStringArray = []

func _run() -> void:
	_test_state.capture()
	var old_net_mode = Net.mode
	var old_net_peer = Net.my_peer
	var old_net_client = Net.client
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbKit.motion_override = 0.0
	SbKit.fake_insets = null
	Online.name_asked = true
	GameState.app_can_quit = true
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	Lang.apply("en")
	for t in ["t_hud_layer", "t_guides_first_run", "t_guides_tips_off", "t_pause_button_once", "t_pause_back_and_x",
			"t_pause_main_menu", "t_torpedo_once", "t_game_over_play_again", "t_game_over_menu_and_back",
			"t_victory_continue", "t_coop_continue", "t_shake_cap", "t_popup_cap", "t_quit_button",
			"t_fire_pref_once", "t_hud_cached", "t_warp_rumble", "t_game_over_new_best", "t_low_hull_redraws", "t_no_clipping",
			"t_score_clear_of_pause", "t_game_over_best_matches"]:
		if not _only.is_empty() and not _only.has(t):
			continue
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	Engine.time_scale = 1.0
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	_wipe_prefs()
	get_tree().unload_current_scene()
	Net.mode = old_net_mode
	Net.my_peer = old_net_peer
	Net.client = old_net_client
	_test_state.restore()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


func _wipe_prefs() -> void:
	for f in [PREFS, PREFS + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


# ---------------------------------------------------------------- real input (same as kit_test.gd)

func _pt(canvas: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * canvas


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _touch(idx: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _pt(at)
	e.pressed = down
	_send(e)


func _drag(idx: int, at: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = _pt(at)
	e.relative = rel
	_send(e)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		_send(e)
		await _frames(1)


func _tap(c: Control) -> void:
	await _tap_at(c.get_global_rect().get_center())


func _tap_at(p: Vector2) -> void:
	_touch(0, p, true)
	await _frames(2)
	_touch(0, p, false)
	await _frames(2)


func _os_back() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if cond.call():
			return true
		await get_tree().process_frame
		t += maxf(get_process_delta_time(), 0.001)
	return cond.call()


# ---------------------------------------------------------------- game setup

func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _start(level: int = 1, lives: int = 3, money: int = 0) -> Node:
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
	get_tree().change_scene_to_file(MAIN)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree(), 5.0)
	await _frames(3)
	var m := _main()
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	if m._spawner != null:
		m._spawner.set_process(false)		# a quiet field: nothing shoots the test ship
	await _frames(3)
	return m


func _scene_is_start() -> bool:
	var cs := get_tree().current_scene
	return cs != null and cs.scene_file_path == START


func _clear_popups() -> void:
	while SbKit.top_popup() != null:
		var p := SbKit.top_popup()
		SbKit._forget_popup(p)
		p.queue_free()


# ---------------------------------------------------------------- tests

## The HUD lives on its own CanvasLayer (no camera shake), with the names tools read.
func t_hud_layer() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	_check(m._hud_layer is CanvasLayer and m._hud_layer.layer > 0, "HUD is on a CanvasLayer above the play field")
	_check(m._score_label is Label and m._high_score_label is Label and m._money_label is Label, "tools' HUD names still work (_score_label, _high_score_label, _money_label)")
	_check(m._lives_hearts.size() == GameState.MAX_LIVES and m._lives_hearts[2].visible and not m._lives_hearts[3].visible, "hearts show the lives (3 of %d)" % GameState.MAX_LIVES)
	var before: Vector2 = m._score_label.get_global_rect().position
	m._shake(20.0, 0.5)
	await _frames(3)
	_check(m._camera.offset != Vector2.ZERO and m._score_label.get_global_rect().position == before, "camera shakes, the score does not move")
	GameState.add_money(1234)
	await _wait(0.1)
	_check(m._money_label.text == "1,234" and not m._money_label.text.contains("$"), "coins shown with grouping and no $", m._money_label.text)
	GameState.add_score(12345)
	await _frames(2)
	_check(m._score_label.text.contains("12,345") or m._score_label.text.contains("12,34"), "score grouped", m._score_label.text)
	var mc: MobileControls = m._mobile_controls
	var sr: Rect2 = m._score_label.get_global_rect()
	_check(not sr.intersects(mc._pause_btn.get_global_rect()), "score clear of the pause button")
	_check(mc._torpedo_label.text == "" and mc._torpedo_btn.get_meta("icon", "") == "torpedo", "torpedo shows a drawn picture, not TORP")
	SbPrefs.set_tips_on(true)
	return true


## Q-000: first run guides. DRAG TO MOVE, then HOLD HERE TO FIRE that survives a stray tap and closes on the first shot.
func t_guides_first_run() -> bool:
	SbPrefs.reset_seen()
	SbPrefs.set_value("hud_fired_once", false)
	SbCoach.reset_session()
	SbCoach.session_new = SbCoach.MAX_NEW_PER_SESSION		# another screen used the session's two: fire must still show
	var m := await _start()
	var mc: MobileControls = m._mobile_controls
	var got := await _until(func() -> bool: return SbCoach.is_up(), 4.0)
	# The move guide waits for the budget; the fire guide is exempt and comes up first then.
	_check(got and SbCoach.current().guide_id == "hud_fire", "fire guide shows in the first run even with the session's two used", str(SbCoach.current().guide_id if SbCoach.is_up() else "none"))
	SbCoach.dismiss_all()
	await _frames(2)
	SbCoach.reset_session()
	SbPrefs.reset_seen()
	SbPrefs.set_value("hud_fired_once", false)
	m = await _start()
	mc = m._mobile_controls
	got = await _until(func() -> bool: return SbCoach.is_up(), 4.0)
	_check(got and SbCoach.current().guide_id == "hud_move", "DRAG TO MOVE comes first")
	var p: Node2D = get_tree().get_first_node_in_group(&"player")
	var from: Vector2 = p.get_global_transform_with_canvas().origin + Vector2(0, 60)
	_touch(0, from, true)
	await _frames(2)
	for i in 10:
		_drag(0, from + Vector2(16.0 * (i + 1), -6.0 * (i + 1)), Vector2(16, -6))
		await _frames(2)
	_touch(0, from + Vector2(160, -60), false)
	got = await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", 3.0)
	_check(got, "dragging closes DRAG TO MOVE, then HOLD HERE TO FIRE shows")
	_check(got and SbCoach.current().target == mc._pad, "the fire guide points at the fire wheel")
	await _wait(0.8)
	var guide_id_before: int = SbCoach.current().get_instance_id() if SbCoach.is_up() else 0
	await _tap_at(Vector2(m._viewport_size.x * 0.5, m._viewport_size.y * 0.4))
	await _frames(3)
	_check(SbCoach.is_up() and SbCoach.current().get_instance_id() == guide_id_before, "a stray tap does not close the fire guide (same bubble stays)")
	m._open_pause()
	await _frames(3)
	_check(not SbCoach.is_up(), "no guide on screen while paused")
	m._close_pause()
	got = await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", 3.0)
	_check(got, "the fire guide comes back after the pause (not remembered without a shot)")
	var c: Vector2 = mc._pad.get_global_rect().get_center() + Vector2(0, -mc._pad.radius * 0.6)
	_touch(0, c, true)
	await _frames(4)
	var fired: bool = bool(p.get("_is_firing"))
	_touch(0, c, false)
	await _frames(3)
	_check(fired, "holding the wheel fires (fire mode unchanged: HOLD)")
	_check(not SbCoach.is_up() and SbPrefs.is_seen("hud_fire") and bool(SbPrefs.get_value("hud_fired_once", false)), "first shot closes the fire guide and it is remembered")
	return true


func t_guides_tips_off() -> bool:
	SbPrefs.reset_seen()
	SbPrefs.set_value("hud_fired_once", false)
	SbCoach.reset_session()
	SbPrefs.set_tips_on(false)
	var _m := await _start()
	await _wait(2.5)
	_check(not SbCoach.is_up(), "TIPS off: no guide at all")
	SbPrefs.set_tips_on(true)
	SbPrefs.set_value("hud_fired_once", true)
	SbPrefs.mark_seen("hud_move")
	return true


## Review row 7: one tap on the pause button (touch + emulated mouse) toggles once.
func t_pause_button_once() -> bool:
	var m := await _start()
	var mc: MobileControls = m._mobile_controls
	await _tap(mc._pause_btn)
	await _frames(4)
	_check(m._pause_layer != null and get_tree().paused, "one tap on PAUSE opens pause and it stays open")
	var resume := m._pause_layer.find_child("ResumeButton", true, false) as Button
	_check(resume != null and m._pause_layer.find_child("MainMenuButton", true, false) != null, "pause has RESUME and MAIN MENU (kit buttons)")
	_check(resume != null and resume.text == "RESUME", "RESUME keeps its text")
	var n := [0]
	resume.pressed.connect(func() -> void: n[0] += 1)
	await _tap(resume)
	await _frames(3)
	_check(n[0] == 1 and m._pause_layer == null and not get_tree().paused, "RESUME pressed once by one tap, game runs again", "presses %d" % n[0])
	# Review row 7: the same tap while the game refuses to pause (nothing on top
	# swallows the emulated mouse click) must still reach the button once.
	m._entry_active = true
	var t0: int = mc.pause_taps
	await _tap(mc._pause_btn)
	await _frames(3)
	m._entry_active = false
	_check(mc.pause_taps - t0 == 1 and m._pause_layer == null, "touch + emulated mouse = one pause toggle", "%d toggles" % (mc.pause_taps - t0))
	return true


func t_pause_back_and_x() -> bool:
	var m := await _start()
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(m._pause_layer != null, "Escape (back) opens pause")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(m._pause_layer == null and not get_tree().paused, "Escape (back) closes pause")
	await _os_back()
	await _frames(2)
	_check(m._pause_layer != null, "Android back opens pause")
	await _os_back()
	await _frames(2)
	_check(m._pause_layer == null and not get_tree().paused, "Android back closes pause")
	m._open_pause()
	await _frames(3)
	_check_kai(m._pause_layer, "PausePopup", "neutral", "pause")
	var x := m._pause_layer.find_child("PauseCloseButton", true, false) as Control
	await _tap(x)
	await _frames(3)
	_check(m._pause_layer == null and not get_tree().paused, "the X closes pause like RESUME")
	m._on_player_died()
	await _frames(2)
	await _os_back()
	_check(m._pause_layer == null, "back during the death sequence does not open pause")
	return true


func t_pause_main_menu() -> bool:
	var m := await _start(3, 2, 500)
	m._open_pause()
	await _frames(3)
	var b := m._pause_layer.find_child("MainMenuButton", true, false) as Control
	await _tap(b)
	var ok := await _until(_scene_is_start, 4.0)
	_check(ok and GameState.has_active_run and GameState.current_level == 3 and GameState.money == 500, "MAIN MENU leaves to the start screen with the run kept")
	return true


func t_torpedo_once() -> bool:
	var m := await _start()
	var mc: MobileControls = m._mobile_controls
	var p: Node = get_tree().get_first_node_in_group(&"player")
	p.torpedo_count = 2
	await _frames(2)
	await _tap(mc._torpedo_hit)
	await _frames(3)
	_check(int(p.torpedo_count) == 1, "one tap on the torpedo fires exactly one", "left %d" % int(p.torpedo_count))
	return true


func _to_game_over(m: Node) -> void:
	GameState.lives = 1
	GameState.run_score = 4321
	m._on_player_died()
	m._death_time_left = 0.05
	await _until(func() -> bool: return m._game_over_layer != null, 5.0)
	await _frames(3)


func t_game_over_play_again() -> bool:
	var m := await _start(5, 1, 800)
	await _to_game_over(m)
	_check(m._game_over_layer != null and get_tree().paused, "game over card up, world frozen")
	var veil := m._game_over_layer.find_child("GameOverPopup", true, false) as ColorRect
	_check(veil != null and is_equal_approx(veil.color.a, 1.0), "the world behind the card is fully hidden")
	var sc := m._game_over_layer.find_child("GameOverScore", true, false) as Label
	_check(sc != null and sc.text.contains("4,321"), "one score: the RUN OVER number", sc.text if sc != null else "")
	var tip := m._game_over_layer.find_child("TipText", true, false) as Label
	_check(tip != null and tip.text.begins_with("TIP"), "a tip is shown", tip.text if tip != null else "")
	var again := m._game_over_layer.find_child("PlayAgainButton", true, false) as Button
	_check(again != null and again.text == "PLAY AGAIN", "PLAY AGAIN keeps its text and name")
	_check_kai(m._game_over_layer, "GameOverPopup", "", "game over")		# mood by record: t_game_over_new_best
	var vr := get_viewport().get_visible_rect()
	_check(again != null and vr.encloses(again.get_global_rect()), "art pass: PLAY AGAIN stays on screen with Kai on the card", str(again.get_global_rect()) if again != null else "")
	var n := [0]
	again.pressed.connect(func() -> void: n[0] += 1)
	var old_id := m.get_instance_id()
	await _tap(again)
	var ok := await _until(func() -> bool: return _main() != null and _main().get_instance_id() != old_id, 4.0)
	_check(ok and n[0] == 1 and GameState.has_active_run and GameState.current_level == 1 and GameState.lives == GameState.STARTING_LIVES and not get_tree().paused,
		"PLAY AGAIN once: a fresh run in sector 1", "presses %d" % n[0])
	return true


func t_game_over_menu_and_back() -> bool:
	var m := await _start(2, 1, 100)
	await _to_game_over(m)
	var b := m._game_over_layer.find_child("MainMenuButton", true, false) as Control
	await _tap(b)
	var ok := await _until(_scene_is_start, 4.0)
	_check(ok and not GameState.has_active_run, "game over MAIN MENU goes to the start screen")
	m = await _start(2, 1, 100)
	await _to_game_over(m)
	await _os_back()
	ok = await _until(_scene_is_start, 4.0)
	_check(ok, "back on the game over card = MAIN MENU")
	return true


func t_victory_continue() -> bool:
	var m := await _start(24)
	m._show_victory({"score": 346993, "best": true, "secs": 3014.0, "deaths": 2})
	await _frames(4)
	var b := m.find_child("VictoryContinue", true, false) as Button
	_check(b != null and b.text == "CONTINUE", "victory CONTINUE (kit primary)")
	var bonus := m.find_child("VeteranBonus", true, false)
	_check(bonus != null and int(bonus.value) == GameState.VETERAN_BONUS, "veteran bonus shown in coins")
	_check_kai(m, "VictoryPopup", "happy", "victory")
	await _tap(b)
	var ok := await _until(_scene_is_start, 4.0)
	_check(ok and not get_tree().paused, "victory CONTINUE goes to the start screen")
	m = await _start(24)
	m._show_victory({"score": 1, "best": false, "secs": 1.0, "deaths": 0})
	await _frames(3)
	await _os_back()
	ok = await _until(_scene_is_start, 4.0)
	_check(ok, "back on the victory card = CONTINUE")
	return true


func t_coop_continue() -> bool:
	var m := await _start(7)
	var fake: Node = FakeClient.new()
	add_child(fake)
	Net.client = fake
	Net.my_peer = 2
	m._coop_end("RUN OVER")
	await _frames(4)
	var b := m.find_child("Continue", true, false) as Button
	_check(b != null and b.text == "CONTINUE", "co-op end card CONTINUE (kit primary)")
	_check_kai(m, "CoopResultPopup", "sad", "co-op run over")
	await _wait(0.9)
	var rows := m.find_child("CoopResultPopup", true, false)
	var txt := ""
	for l in rows.find_children("*", "Label", true, false):
		txt += (l as Label).text + "|"
	_check(txt.contains("VIPER") and txt.contains("21,430") and txt.contains("TEAM"), "co-op rows counted up to the real numbers", txt)
	await _tap(b)
	var ok := await _until(_scene_is_start, 4.0)
	_check(ok and Net.client == null, "co-op CONTINUE leaves to the start screen and ends the session")
	Net.my_peer = 0
	return true


## Q-043 / Q-094: shakes are capped per second and shrink with reduce-motion.
func t_shake_cap() -> bool:
	var m := await _start()
	m._shake_starts.clear()
	m._shake_time_left = 0.0
	for i in 20:
		EventBus.screen_shake_requested.emit(6.0, 0.4)
	_check(m._shake_starts.size() <= m.SHAKE_STARTS_PER_SEC and m._shake_intensity <= m.SHAKE_CAP, "20 kill shakes in one frame: at most %d start, capped" % m.SHAKE_STARTS_PER_SEC, "%d starts, %.1f" % [m._shake_starts.size(), m._shake_intensity])
	m._shake_time_left = 0.0
	m._shake_starts.clear()
	SbPrefs.set_reduce_motion(true)
	EventBus.screen_shake_requested.emit(20.0, 0.4)
	_check(m._shake_intensity <= 20.0 * m.SHAKE_REDUCED + 0.01, "reduce-motion: a shake keeps a quarter", "%.2f" % m._shake_intensity)
	SbPrefs.set_reduce_motion(false)
	return true


## Bug pass 27/11: the first shot (real touch on the wheel) writes the fired pref once; holding on writes
## nothing more (no prefs save from the per-frame HUD tick).
func t_fire_pref_once() -> bool:
	SbPrefs.set_tips_on(false)
	SbPrefs.set_value("hud_fired_once", false)
	var m := await _start()
	var mc: MobileControls = m._mobile_controls
	var p: Node2D = get_tree().get_first_node_in_group(&"player")
	var w0: int = SbPrefs.writes
	var c: Vector2 = mc._pad.get_global_rect().get_center() + Vector2(0, -mc._pad.radius * 0.6)
	_touch(0, c, true)
	await _frames(4)
	var fired: bool = bool(p.get("_is_firing"))
	var w1: int = SbPrefs.writes
	await _frames(30)
	var w2: int = SbPrefs.writes
	_touch(0, c, false)
	await _frames(2)
	_check(fired and bool(SbPrefs.get_value("hud_fired_once", false)) and w1 - w0 == 1, "first shot writes the fired pref once", "%d writes" % (w1 - w0))
	_check(w2 == w1, "30 more frames of firing: no prefs write", "%d writes" % (w2 - w1))
	SbPrefs.set_tips_on(true)
	return true


## Bug pass 27/11: the HUD tick keeps no per-frame group arrays and writes the score labels only when the
## number changes; a boss phase step is still felt, and a gone boss is dropped.
func t_hud_cached() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	await _frames(2)
	_check(m._hud_bosses.is_empty(), "no boss: no boss list kept")
	var boss := Node2D.new()
	var gd := GDScript.new()
	gd.source_code = "extends Node2D\nvar _phase: int = 0\n"
	gd.reload()
	boss.set_script(gd)
	boss.add_to_group(&"bosses")
	m.add_child(boss)
	await _frames(2)
	m._vignette._flash = 0.0
	boss.set("_phase", 1)
	await _frames(1)
	_check(m._hud_bosses.size() == 1 and m._vignette._flash > 0.0, "a boss phase step still flashes the edge (boss looked up once)")
	boss.queue_free()
	await _frames(3)
	_check(m._hud_bosses.is_empty(), "a freed boss is dropped from the list")
	SbKit.motion_override = 1.0
	GameState.add_score(5000)
	var done := await _until(func() -> bool: return m._score_label.text == tr("SCORE  %s") % SbKit.fmt_int(GameState.run_score), 3.0)
	_check(done, "score counts up to the exact number", m._score_label.text)
	m._score_label.text = "UNCHANGED"
	await _frames(3)
	m._write_score()
	_check(m._score_label.text == "UNCHANGED", "same number: the score label is not written again")
	SbKit.motion_override = 0.0
	SbPrefs.set_tips_on(true)
	return true


## Bug pass 27/11: the warp rumble pins a full-strength shake every frame (pre-27/11 feel), never weaker
## than a shake already running; reduce-motion keeps a quarter of the ramp.
func t_warp_rumble() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	m._shake_intensity = 18.0		# a boss death shake still running
	m._shake_time_left = 0.6
	m._shake_duration = 0.8
	m._begin_warp_transition()
	await _frames(2)
	var amp: float = m._shake_intensity * m._shake_time_left / maxf(m._shake_duration, 0.0001)
	_check(m._warp_active and m._shake_intensity >= 18.0 and is_equal_approx(m._shake_duration, 0.15) and amp > 15.0,
		"warp rumble holds the running shake at full strength", "int %.1f left %.3f dur %.3f amp %.1f" % [m._shake_intensity, m._shake_time_left, m._shake_duration, amp])
	var m2 := await _start()
	SbPrefs.set_reduce_motion(true)
	m2._shake_intensity = 0.0
	m2._shake_time_left = 0.0
	m2._begin_warp_transition()
	await _frames(2)
	_check(m2._shake_intensity > 0.0 and m2._shake_intensity <= 9.0 * m2.SHAKE_REDUCED + 0.01 and is_equal_approx(m2._shake_duration, 0.15),
		"reduce-motion: the warp rumble keeps a quarter", "%.2f" % m2._shake_intensity)
	SbPrefs.set_reduce_motion(false)
	await _start()		# leave the warp before it reloads into the next sector
	SbPrefs.set_tips_on(true)
	return true


## Bug pass 27/11: a record run says NEW BEST even when the death dwell added survival points after the
## RUN OVER number was taken (the same rule commit_high_score uses); a run under the best does not.
func t_game_over_new_best() -> bool:
	SbPrefs.set_tips_on(false)
	for rec in [true, false]:
		var m := await _start(5, 1, 800)
		GameState.high_score = 4000 if rec else 999999
		GameState.lives = 1
		GameState.run_score = 4321
		m._on_player_died()
		GameState.run_score += 3		# survival ticks during the dwell
		m._death_time_left = 0.05
		await _until(func() -> bool: return m._game_over_layer != null, 5.0)
		await _frames(3)
		var sc := m._game_over_layer.find_child("GameOverScore", true, false) as Label
		var txt: String = sc.text if sc != null else ""
		_check_kai(m._game_over_layer, "GameOverPopup", "happy" if rec else "sad", "game over, new best" if rec else "game over, no record")
		if rec:
			# final round 28/11 (item D): the card shows the number the game saved (the record with the dwell's
			# survival points), the same one RUN OVER and its best line now show. Was "4,321".
			_check(txt.begins_with("NEW BEST") and txt.contains(SbKit.fmt_int(GameState.high_score)) and GameState.high_score >= 4324, "record run: NEW BEST with the RUN OVER number", txt)
		else:
			_check(txt.begins_with("SCORE") and GameState.high_score == 999999, "run under the best: SCORE, not NEW BEST", txt)
		m._on_game_over_menu()
		await _until(_scene_is_start, 3.0)
	SbPrefs.set_tips_on(true)
	return true


## Art pass 27/11: Kai's portrait sits inside the card with the right mood and is at most about 22% of the card.
func _check_kai(host: Node, popup_name: String, mood: String, where: String) -> void:
	var pop := host.find_child(popup_name, true, false) as Control
	var kai := pop.find_child("KaiPortrait", true, false) as Control if pop != null else null
	var panel: Control = pop.get("panel_box") if pop != null else null
	var ok := kai != null and panel != null and (mood == "" or str(kai.get_meta(&"mood", "")) == mood)
	var ratio := 0.0
	if ok:
		ratio = kai.size.y / maxf(1.0, panel.size.y)
		ok = ratio <= 0.22 and panel.get_global_rect().grow(1.0).encloses(kai.get_global_rect())
	_check(ok, "art pass: %s card shows Kai %s inside the card, %d%% of its height" % [where, mood, int(ratio * 100.0)],
			"kai %s panel %s" % [kai.get_global_rect() if kai != null else "none", panel.get_global_rect() if panel != null else "none"])


## Bug pass 27/11: low hull. The edge glow pulses through its alpha and is drawn once, not every frame; with
## reduce-motion the health gauge does not redraw while nothing changes.
func t_low_hull_redraws() -> bool:
	SbPrefs.set_tips_on(false)
	SbKit.motion_override = 1.0
	var m := await _start()
	var p: Node2D = get_tree().get_first_node_in_group(&"player")
	p.set_deferred("monitoring", false)
	p.hp = p.max_hp * 0.2
	await _frames(3)
	var draws := {"v": 0, "g": 0}
	var cv := func() -> void: draws["v"] += 1
	var cg := func() -> void: draws["g"] += 1
	m._vignette._flash = 0.0
	await _frames(2)
	m._vignette.draw.connect(cv)
	m._hull_gauge.draw.connect(cg)
	var lo := 9.0
	var hi := -1.0
	var glo := 9.0
	var ghi := -1.0
	for i in 20:
		await _frames(1)
		lo = minf(lo, m._vignette.self_modulate.a)
		hi = maxf(hi, m._vignette.self_modulate.a)
		glo = minf(glo, m._hull_gauge._pulse.self_modulate.a)
		ghi = maxf(ghi, m._hull_gauge._pulse.self_modulate.a)
	_check(m._hud_low and m._vignette.is_low() and draws["v"] == 0 and hi - lo > 0.05,
		"low hull: the edge glow pulses without a redraw per frame", "%d draws, alpha %.2f..%.2f" % [draws["v"], lo, hi])
	_check(m._hull_gauge._pulse.visible and draws["g"] == 0 and ghi - glo > 0.05 and ghi <= m._hull_gauge.PULSE_CROSS + 0.001,
		"low hull: the health gauge pulses without a redraw per frame", "%d draws, alpha %.2f..%.2f" % [draws["g"], glo, ghi])
	SbKit.motion_override = 0.0
	await _frames(3)
	draws["g"] = 0
	draws["v"] = 0
	await _frames(20)
	_check(draws["g"] == 0 and draws["v"] == 0 and is_equal_approx(m._vignette.self_modulate.a * m._vignette.LOW_REF, 0.40) and is_equal_approx(m._hull_gauge._pulse.self_modulate.a, m._hull_gauge.PULSE_CROSS),
		"reduce-motion low hull: steady, no redraws", "gauge %d, glow %d" % [draws["g"], draws["v"]])
	m._vignette.draw.disconnect(cv)
	m._hull_gauge.draw.disconnect(cg)
	p.hp = p.max_hp
	await _frames(3)
	_check(not m._hud_low and not m._hull_gauge._pulse.visible and is_equal_approx(m._vignette.self_modulate.a, 1.0), "hull back up: no pulse, no red edge left")
	SbPrefs.set_tips_on(true)
	return true


## Q-050: coin popups capped, look different from score.
func t_popup_cap() -> bool:
	var m := await _start()
	var p: Node2D = get_tree().get_first_node_in_group(&"player")
	for i in 10:
		Juice.pickup_feedback(p, Pickup.Type.MONEY, 12, Color.WHITE)
	await _frames(2)
	var coins := 0
	for n in m.get_children():
		if n is ScorePopup and (n as ScorePopup).kind == "coin" and not n.is_queued_for_deletion() and n.visible:
			coins += 1
	_check(coins <= ScorePopup.MAX_ALIVE and coins >= 1, "coin popups capped at %d" % ScorePopup.MAX_ALIVE, "%d" % coins)
	var one: ScorePopup = null
	for n in m.get_children():
		if n is ScorePopup and (n as ScorePopup).kind == "coin" and n.visible:
			one = n
	_check(one != null and one._coin != null, "a coin popup carries the coin icon")
	var hb: float = ScorePopup.hud_bottom
	var sp := ScorePopup.new()
	sp.amount = 10
	sp.position = Vector2(200, 10)
	m.add_child(sp)
	await _frames(1)
	_check(hb > 0.0 and sp.position.y > hb, "a popup born in the HUD band is moved under it")
	return true


## QUIT is on the pause card when the platform can quit; its one tap reaches _on_quit_app once.
func t_quit_button() -> bool:
	GameState.app_can_quit = true
	var m := await _start()
	m._open_pause()
	await _frames(3)
	var q := m._pause_layer.find_child("QuitButton", true, false) as Button
	_check(q != null and q.text == "QUIT", "QUIT is there with its text")
	if q == null:
		return true
	_check(q.pressed.is_connected(m._on_quit_app), "QUIT is wired to _on_quit_app")
	q.pressed.disconnect(m._on_quit_app)		# the real handler would end this test process
	var n := [0]
	q.pressed.connect(func() -> void: n[0] += 1)
	await _tap(q)
	_check(n[0] == 1, "one tap = one QUIT press", "%d" % n[0])
	m._close_pause()
	GameState.app_can_quit = false
	m._open_pause()
	await _frames(3)
	_check(m._pause_layer.find_child("QuitButton", true, false) == null, "no QUIT where the app cannot quit (iOS)")
	m._close_pause()
	GameState.app_can_quit = true
	return true


## Every label and button of the HUD, banners, death text, pause, game over, victory and co-op card, in
## en / de / he / ja at the three canvases (with insets): nothing clipped, on screen, buttons big enough,
## nothing overlapping the touch controls.
func t_no_clipping() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(4)
	get_tree().unload_current_scene()
	await _frames(4)
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		for code in ["en", "de", "he", "ja"]:
			Lang.apply(code)
			GameState.begin_run(777)
			GameState.current_level = 4
			GameState.lives = 3
			GameState.money = 123456
			GameState.run_score = 1234567
			GameState.high_score = 2345678
			GameState.has_active_run = true
			GameState.pending_warp_entry = false
			GameState.resume_pending = false
			var m: Node = load(MAIN).instantiate()
			vp.add_child(m)
			await _frames(4)
			for c in m.get_children():
				if c is MobileControls and not c.visible:
					c.force_visible = true
					c._ready()
			if m._spawner != null:
				m._spawner.set_process(false)
			await _frames(4)
			var bad: Array[String] = []
			var seen := [0]
			_scan(vp, m, bad, seen, "hud")
			m._open_pause()
			await _frames(4)
			_scan(vp, m, bad, seen, "pause")
			m._close_pause()
			m._on_player_died()
			m._death_time_left = 99.0
			await _frames(4)
			m._death_label.modulate.a = 1.0
			_scan(vp, m, bad, seen, "death")
			m._death_active = false
			m._game_over = true
			m._go_sector = 17
			m._go_kept = 98765
			m._show_game_over()
			await _frames(4)
			_scan(vp, m, bad, seen, "game over")
			m._game_over_layer.queue_free()
			m._game_over_layer = null
			_clear_popups()
			m._show_victory({"score": 3469930, "best": true, "secs": 3014.0, "deaths": 2})
			await _frames(4)
			_scan(vp, m, bad, seen, "victory")
			_clear_popups()
			var fake: Node = FakeClient.new()
			add_child(fake)
			Net.client = fake
			Net.my_peer = 2
			m._coop_end("RUN OVER")
			await _frames(4)
			_scan(vp, m, bad, seen, "co-op")
			Net.client = null
			Net.my_peer = 0
			fake.queue_free()
			_clear_popups()
			get_tree().paused = false
			Engine.time_scale = 1.0
			m.queue_free()
			await _frames(3)
			_check(bad.is_empty() and seen[0] > 40, "no text clipped or off screen, buttons big enough: %s %s (%d controls)" % [size_name, code, seen[0]], "; ".join(PackedStringArray(bad.slice(0, 3))))
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	Lang.apply("en")
	return true


func _scan(vp: SubViewport, m: Node, bad: Array[String], seen: Array, where: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
	var nodes := vp.find_children("*", "Label", true, false)
	nodes.append_array(vp.find_children("*", "Button", true, false))
	var mc: MobileControls = m._mobile_controls
	var controls: Array[Rect2] = []
	if mc != null and mc.visible:
		for c in [mc._pad, mc._torpedo_btn, mc._pause_btn, mc._joystick]:
			if c != null and is_instance_valid(c) and (c as Control).visible:
				controls.append((c as Control).get_global_rect())
	for n in nodes:
		var c := n as Control
		if not c.is_visible_in_tree() or c.is_ancestor_of(mc) or mc.is_ancestor_of(c):
			continue
		if c.get_parent() is MobileFireWheel or (mc != null and mc.is_ancestor_of(c)):
			continue
		if c is Label and (c as Label).text.strip_edges() == "":
			continue
		seen[0] += 1
		var why := SbKit.overflow_reason(c)
		if why != "":
			bad.append("%s %s: %s" % [where, c.name, why])
		var r := c.get_global_rect()
		if not screen.grow(1.0).encloses(r):
			bad.append("%s %s off screen %s" % [where, c.name, r])
		if c is Button and (r.size.x < SbTheme.MIN_TOUCH.x - 0.5 or r.size.y < SbTheme.MIN_TOUCH.y - 0.5):
			bad.append("%s %s small %s" % [where, c.name, r.size])
		# HUD text must not sit on a touch control (popups cover the controls on purpose).
		if where == "hud":
			for cr in controls:
				if cr.intersects(r):
					bad.append("hud %s overlaps a touch control" % c.name)


## Sim pass r1, finding 1: in a sector that opens with a cutscene (the first after NEW GAME) the pause button
## covered SCORE. At 750x1334, 1290x2796 and 2048x2732 (canvases with insets): the score column never meets
## the pause button's rect before, during and right after the intro, after a language change to German with
## a 7-digit score (still fits on one line), and after the safe area changes.
func t_score_clear_of_pause() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(4)
	get_tree().unload_current_scene()
	await _frames(4)
	SbPrefs.set_tips_on(false)
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		Lang.apply("en")
		GameState.begin_run(777)
		GameState.current_level = 1
		GameState.lives = 3
		GameState.intro_seen = false
		GameState.has_active_run = true
		GameState.pending_warp_entry = false
		GameState.pending_story_key = &""
		GameState.resume_pending = false
		var m: Node = load(MAIN).instantiate()
		vp.add_child(m)
		await _frames(2)
		for c in m.get_children():
			if c is MobileControls and not c.visible:
				c.force_visible = true
				c._ready()
				if m._cutscene_active:
					c._on_cutscene_started()		# on a phone the layer was up before the intro began
		await _frames(4)
		var bad: Array[String] = []
		var mc: MobileControls = m._mobile_controls
		var clear := func(where: String) -> void:
			var pr: Rect2 = mc._pause_btn.get_global_rect()
			for l in [m._score_label, m._high_score_label]:
				var r: Rect2 = (l as Control).get_global_rect()
				if r.intersects(pr):
					bad.append("%s: %s %s meets pause %s" % [where, (l as Control).name, r, pr])
			var why := SbKit.overflow_reason(m._score_label)
			if why != "":
				bad.append("%s: score %s" % [where, why])
		_check(m._cutscene_active and not mc._pause_btn.visible, "%s: NEW GAME sector 1 opens with the intro, pause hidden" % size_name)
		clear.call("during the intro")
		var cs: Node = null
		for c in m.get_children():
			if c is Cutscene:
				cs = c
		if cs != null:
			cs._finish()
		await _wait(0.75)
		await _frames(3)
		_check(not m._cutscene_active and mc._pause_btn.visible, "%s: intro over, pause button back" % size_name)
		clear.call("right after the intro")
		if m._spawner != null:
			m._spawner.set_process(false)
		GameState.add_score(1234567)
		m._score_shown = float(GameState.run_score)
		m._write_score()
		await _frames(3)
		clear.call("7-digit score")
		Lang.apply("de")
		await _frames(4)
		clear.call("German, 7-digit score")
		SbKit.fake_insets = {"top": 150.0, "bottom": 40.0, "left": 30.0, "right": 30.0}
		SbKit.refresh_safe(get_tree())
		m._layout_hud()
		await _frames(3)
		clear.call("safe area changed")
		_check(bad.is_empty(), "score clear of the pause button: %s, intro + language + safe area" % size_name, "; ".join(PackedStringArray(bad.slice(0, 3))))
		get_tree().paused = false
		m.queue_free()
		await _frames(3)
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	Lang.apply("en")
	SbPrefs.set_tips_on(true)
	return true


## Sim pass r1, finding 5 (BEST 396 above SCORE 394): on a record run, survival points added during the death
## dwell included, the card shows NEW BEST and no BEST line with another number; under the record it shows
## SCORE plus BEST of the saved record.
func t_game_over_best_matches() -> bool:
	SbPrefs.set_tips_on(false)
	for case in [{"old": 300, "rec": true}, {"old": 395, "rec": true}, {"old": 999, "rec": false}]:
		var m := await _start(2, 1, 50)
		GameState.high_score = int(case["old"])
		GameState.lives = 1
		GameState.run_score = 394
		m._on_player_died()
		GameState.run_score += 2		# survival ticks during the dwell (the simulator's 394 -> 396)
		m._death_time_left = 0.05
		await _until(func() -> bool: return m._game_over_layer != null, 5.0)
		await _wait(2.5)		# count-up finished
		var texts: Array[String] = []
		for l in m._game_over_layer.find_children("*", "Label", true, false):
			if (l as Label).is_visible_in_tree():
				texts.append((l as Label).text)
		var sc := m._game_over_layer.find_child("GameOverScore", true, false) as Label
		var shown: String = sc.text if sc != null else ""
		var best_lines: Array[String] = []
		for t in texts:
			if t.begins_with("BEST ") and not t.begins_with("BEST COMBO"):
				best_lines.append(t)
		if bool(case["rec"]):
			_check(shown.begins_with("NEW BEST") and best_lines.is_empty() and GameState.high_score >= 394,
				"record run over %d: NEW BEST, no second BEST number" % int(case["old"]), "%s | %s" % [shown, ", ".join(best_lines)])
		else:
			_check(shown.begins_with("SCORE") and best_lines.size() == 1 and best_lines[0] == "BEST 999",
				"run under the record: SCORE and BEST of the saved record", "%s | %s" % [shown, ", ".join(best_lines)])
		m._on_game_over_menu()
		await _until(_scene_is_start, 3.0)
	SbPrefs.set_tips_on(true)
	return true
