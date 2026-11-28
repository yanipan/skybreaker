extends Node
## Final fix round test (scenes/tools/QFinalTest.tscn, 28/11/2026). Real input through Input.parse_input_event.
##  A. (owner decision 28/11: no auto-fire) First-run controls guide: shown once to a new player on NEW GAME,
##     never to a player with a save, GOT IT closes it and NEW GAME goes on, back cancels, SETTINGS > HOW TO
##     PLAY reopens it, nothing clipped or overlapping in en de he ja at three sizes, display only (the run's
##     seed and the random generators come out the same with and without it).
##  B. No COIN tag; boss banner > guide > combo word > pickup tag: no two layers touch in a scripted busy
##     scene; the coin counter ticks when a coin is taken.
##  C. Each gun's name sits on its wheel slice, inside the screen, not overlapping another name or level,
##     at the kit's floor size, in en de he ja at 750x1334, 1290x2796, 2048x2732.
##  D. The game over card, the RUN OVER card and its best line show the same number the game saved.
##  E. The HUD layer is above the boss, with a dark backing while a boss is here; the score keeps one place;
##     no HUD text under SbTheme.SMALL.
##  F. Guides keep off the shop card words and off pickup tags.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QFinalTest.tscn [-- --only=t_a,t_b]

const MAIN := "res://scenes/main/Main.tscn"
const START := "res://scenes/main/StartScreen.tscn"
const SHOP := preload("res://scripts/StarbaseShop.gd")
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const LANGS: Array[String] = ["en", "de", "he", "ja"]
const TESTS: Array[String] = ["t_guide_first_run", "t_guide_existing_player", "t_guide_back", "t_guide_settings",
	"t_guide_layout", "t_guide_display_only", "t_busy_layers", "t_coin_tick", "t_wheel_names", "t_card_number", "t_boss_hud", "t_shop_guide",
	"t_guide_off_tags"]

var _prefs := "user://q_final_test_%d.cfg" % OS.get_process_id()
var _old_prefs := ""
var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
var runner := false
var passed := 0
var failed := 0
var _only: PackedStringArray = []


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QFinalTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	_test_state.capture()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
	SaveSystem.begin_coop_hold()
	_old_prefs = SbPrefs.file_path
	SbPrefs.file_path = _prefs
	_wipe_prefs()
	SbPrefs.reread()
	SbKit.motion_override = 0.0
	SbKit.fake_insets = null
	Online.name_asked = true
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	Lang.apply("en")
	for t in TESTS:
		if not _only.is_empty() and not _only.has(t):
			continue
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbKit.fake_insets = null
	SbKit.motion_override = -1.0
	SaveSystem.end_coop_hold()
	_wipe_prefs()
	SbPrefs.file_path = _old_prefs
	SbPrefs.reread()
	get_tree().unload_current_scene()
	_test_state.restore()
	print("QFinalTest: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


func _wipe_prefs() -> void:
	for f in [_prefs, _prefs + ".tmp", _prefs + ".bak", _prefs + ".corrupt"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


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


# ---------------------------------------------------------------- real input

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


func _tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_touch(0, at, true)
	await _frames(2)
	_touch(0, at, false)
	await _frames(3)


# ---------------------------------------------------------------- game setup

func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


func _start(level: int = 1) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
	SbPrefs.reset_seen()
	for k in ["hud_fired_once", "hud_fire_capped", "hud_fire_returns", "hud_wheel_names"]:
		SbPrefs.set_value(k, null)
	for k in ["repair", "torpedo", "coin", "life", "sidekick", "power0", "power1", "power2"]:
		SbPrefs.set_value(Pickup.PREF_COLLECTS + k, null)
	SbCoach.reset_session()
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = 3
	GameState.money = 0
	GameState.run_score = 0
	GameState.high_score = 0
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
		m._spawner.set_process(false)
	await _frames(3)
	return m


func _calm(p: Node2D) -> void:
	p.set_deferred("monitoring", false)
	p.set_deferred("monitorable", false)


func _pickup(m: Node, t: int, at: Vector2, value: int = 12) -> Pickup:
	var pk: Pickup = load("res://scripts/Pickup.gd").new()
	pk.type = t
	pk.money_value = value
	pk.fall_speed = 0.0
	pk.position = at
	m.add_child(pk)
	return pk


func _dummy_enemies(m: Node, n: int) -> void:
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	for i in n:
		var e := Node2D.new()
		e.name = "DummyEnemy%d" % i
		e.add_to_group(&"enemies")
		e.position = Vector2(vs.x * (0.2 + 0.08 * i), vs.y * 0.2)
		m.add_child(e)


func _bullets_now() -> int:
	return get_tree().get_nodes_in_group(&"player_bullets").size()


# ================================================================ A. controls guide

func _start_screen(new_player: bool, seen: bool) -> Node:
	get_tree().paused = false
	SbCoach.dismiss_all()
	SbPrefs.reset_seen()
	if seen:
		SbPrefs.mark_seen(ControlsGuide.SEEN_ID)
	GameState.intro_seen = not new_player
	GameState.high_score = 0 if new_player else 1200
	GameState.has_active_run = false
	GameState.won_once = false
	GameState.last_run = {}
	Online.name_asked = true
	get_tree().change_scene_to_file(START)
	await _frames(8)
	await _wait(0.6)
	return get_tree().current_scene


func _guide(ss) -> ControlsGuide:
	if ss == null or not is_instance_valid(ss):
		return null
	return (ss as Node).get_node_or_null(^"ControlsGuide") as ControlsGuide


func _key_escape() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		_send(e)
	await _frames(3)


func t_guide_first_run() -> bool:
	var ss := await _start_screen(true, false)
	var seed0: int = GameState.run_seed
	await _tap(ss.find_child("NewGameButton", true, false) as Control)
	var g := _guide(ss)
	_check(g != null and g.got_it != null, "new player, NEW GAME: the controls guide shows first")
	_check(not bool(ss.get("_transitioning")) and GameState.run_seed == seed0, "the guide does not start the run")
	if g == null:
		return true
	var words: Array[String] = []
	for k in g.chips:
		for l in g.chip_labels(g.chips[k]):
			words.append(l.text)
	var want: Array[String] = [tr("DRAG TO MOVE"), tr("HOLD HERE TO FIRE"), tr("SLIDE TO SWITCH GUNS"), tr("TAP TO FIRE A TORPEDO")]
	var all_there := true
	for w in want:
		all_there = all_there and words.has(w)
	_check(all_there and not words.has(tr("KEEP THESE FULL")) and not words.has(tr("COINS BUY UPGRADES")),
		"controls only: move, fire, switch, torpedo (no HUD callouts)", str(words))
	_check(g.chips.size() <= 4, "at most four callouts (%d)" % g.chips.size())
	var wheel_box: Array = g.chip_labels(g.chips.get("wheel")) if g.chips.has("wheel") else []
	var wtexts: Array[String] = []
	for l in wheel_box:
		wtexts.append((l as Label).text)
	_check(wtexts == [tr("HOLD HERE TO FIRE"), tr("SLIDE TO SWITCH GUNS")] and g.chips["wheel"].find_child("Hint_hold", true, false) != null
		and g.chips["wheel"].find_child("Hint_slide", true, false) != null, "the wheel has ONE box: hold, then slide, each with its drawn hint", str(wtexts))
	var torp := g.find_child("FakeTorpedo", true, false)
	_check(torp != null and torp.get_script() == preload("res://scripts/MobileControlsButton.gd") and int(torp.get_meta("ammo_max", 0)) > 0,
		"the torpedo button is drawn by the fight's own button script, with its ammo pips")
	var hud := g.find_child("FakeHud", true, false) as Control
	var boxed := false
	for r in g.ring_rects():
		if hud != null and r.intersects(Rect2(hud.position, hud.size)):
			boxed = true
	_check(hud != null and hud.modulate.a < 0.6 and not boxed, "the HUD is drawn dimmed and has no box")
	_check(g.find_child("Hand", true, false) != null, "a hand shows press-and-hold on the wheel")
	var stick := g.find_child("FakeStick", true, false)
	_check((stick != null) == GameState.joystick_enabled and (not GameState.joystick_enabled or words.has(tr("OR USE THE STICK"))), "the stick is shown and named when it is on")
	var long: Array[String] = []
	for w in words:
		if w.split(" ", false).size() > 5:
			long.append(w)
	_check(long.is_empty(), "every label is at most 5 words", str(long))
	await _tap(g.got_it)
	await _frames(2)
	_check(_guide(ss) == null and SbPrefs.is_seen(ControlsGuide.SEEN_ID), "GOT IT closes it and remembers it (SbPrefs)")
	_check(not is_instance_valid(ss) or bool(ss.get("_transitioning")) or GameState.run_seed != seed0, "GOT IT goes on with NEW GAME")
	await _wait(0.5)
	# the same new player, second time: no guide
	ss = await _start_screen(true, true)
	await _tap(ss.find_child("NewGameButton", true, false) as Control)
	_check(_guide(ss) == null, "shown once: the next NEW GAME goes straight on")
	await _wait(0.5)
	return true


func t_guide_existing_player() -> bool:
	var ss := await _start_screen(false, false)
	await _tap(ss.find_child("NewGameButton", true, false) as Control)
	_check(_guide(ss) == null and not SbPrefs.is_seen(ControlsGuide.SEEN_ID), "a player who has played before never gets it on NEW GAME")
	await _wait(0.5)
	GameState.intro_seen = false
	GameState.high_score = 0
	GameState.has_active_run = true		# a saved run
	ss = await _start_screen(true, false)
	GameState.has_active_run = true
	await _tap(ss.find_child("NewGameButton", true, false) as Control)
	_check(_guide(ss) == null and ss.find_child("NewGameConfirm", true, false) != null, "a player with a saved run: no guide, the usual confirm")
	GameState.has_active_run = false
	return true


func t_guide_back() -> bool:
	var ss := await _start_screen(true, false)
	await _tap(ss.find_child("NewGameButton", true, false) as Control)
	_check(_guide(ss) != null, "guide up")
	await _key_escape()
	_check(_guide(ss) == null and not bool(ss.get("_transitioning")), "back closes the guide and does not start a run")
	return true


func t_guide_settings() -> bool:
	var ss := await _start_screen(false, true)
	await _tap(ss.find_child("SettingsButton", true, false) as Control)
	await _wait(0.4)
	var row := ss.find_child("HowToPlayButton", true, false) as Button
	_check(row != null and row.text == tr("HOW TO PLAY"), "SETTINGS has a HOW TO PLAY row")
	if row == null:
		return true
	var scroll := ss.find_child("SettingsScroll", true, false) as ScrollContainer
	if scroll != null and not scroll.get_global_rect().encloses(row.get_global_rect()):
		scroll.scroll_vertical += int(row.get_global_rect().position.y - scroll.get_global_rect().position.y - 40.0)
		await _frames(3)
	await _tap(row)
	await _wait(0.4)
	var g := _guide(ss)
	_check(g != null, "HOW TO PLAY opens the controls guide")
	if g != null:
		await _tap(g.got_it)
		await _wait(0.5)
	_check(_guide(ss) == null and ss.find_child("SettingsPopup", true, false) != null, "GOT IT goes back to SETTINGS")
	await _tap(ss.find_child("HowToPlayButton", true, false) as Control)
	await _wait(0.4)
	await _key_escape()
	await _wait(0.5)
	_check(_guide(ss) == null and ss.find_child("SettingsPopup", true, false) != null, "back from the guide also goes back to SETTINGS")
	return true


func t_guide_layout() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(4)
	get_tree().unload_current_scene()
	await _frames(4)
	for side in [0, 1]:
		GameState.controls_side = side
		for size_name in CANVASES.keys():
			var vp := SubViewport.new()
			vp.size = CANVASES[size_name]
			vp.gui_disable_input = true
			add_child(vp)
			SbKit.fake_insets = INSETS[size_name]
			for code in LANGS:
				if side == 1 and code != "en":
					continue
				Lang.apply(code)
				var host := Node.new()
				vp.add_child(host)
				var g := ControlsGuide.open(host)
				await _frames(5)
				var bad: Array[String] = []
				var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
				var rects: Array[Rect2] = g.text_rects()
				for i in rects.size():
					if not screen.encloses(rects[i]):
						bad.append("text %d off screen %s" % [i, rects[i]])
					for j in range(i + 1, rects.size()):
						if rects[i].intersects(rects[j]):
							bad.append("text %d %s over %d %s" % [i, rects[i], j, rects[j]])
					for r in g.ring_rects():
						if rects[i].intersects(r):
							bad.append("text %d over a control %s" % [i, r])
				for k in g.chips:
					for l in g.chip_labels(g.chips[k]):
						if SbKit.overflow_reason(l) != "":
							bad.append("%s: %s" % [k, SbKit.overflow_reason(l)])
						if l.get_theme_font_size(&"font_size") < SbTheme.SMALL:
							bad.append("%s under SMALL" % k)
				if SbKit.overflow_reason(g.title) != "" or SbKit.overflow_reason(g.got_it) != "":
					bad.append("title or GOT IT clipped")
				if g.got_it.size.x < SbTheme.MIN_TOUCH.x or g.got_it.size.y < SbTheme.MIN_TOUCH.y:
					bad.append("GOT IT too small")
				_check(bad.is_empty(), "%s %s%s: the guide's words fit, on screen, apart, off the controls" % [size_name, code, " (controls right)" if side == 1 else ""], str(bad.slice(0, 3)))
				g.queue_free()
				host.queue_free()
				await _frames(2)
			vp.queue_free()
			await _frames(2)
	GameState.controls_side = 0
	SbKit.fake_insets = null
	Lang.apply("en")
	return true


func t_guide_display_only() -> bool:
	# the random generators and the run state come out the same with and without the guide shown
	var ss := await _start_screen(false, true)
	var before := {"lives": GameState.lives, "money": GameState.money, "level": GameState.current_level, "seed": GameState.run_seed, "paused": get_tree().paused}
	seed(4242)
	GameRng.seed_sector(99, 3)
	var g := ControlsGuide.open(ss)
	await _frames(6)
	await _tap(g.got_it)
	var with_guide := [randi(), GameRng.randi()]
	seed(4242)
	GameRng.seed_sector(99, 3)
	await _frames(8)
	var without := [randi(), GameRng.randi()]
	var after := {"lives": GameState.lives, "money": GameState.money, "level": GameState.current_level, "seed": GameState.run_seed, "paused": get_tree().paused}
	_check(with_guide == without, "showing the guide draws no random number (global and GameRng)", "%s vs %s" % [with_guide, without])
	_check(before == after, "showing the guide changes no run state and does not pause", "%s vs %s" % [before, after])
	return true


# ================================================================ B. text layers, coins

func _layers_overlap(m: Node) -> String:
	var L: Dictionary = m.text_layer_rects()
	var order := ["boss", "guide", "combo", "tags"]
	for i in order.size():
		for j in range(i + 1, order.size()):
			for a in L[order[i]]:
				for b in L[order[j]]:
					if (a as Rect2).intersects(b as Rect2):
						return "%s %s over %s %s" % [order[i], a, order[j], b]
	return ""


func t_busy_layers() -> bool:
	var m := await _start(1)
	var p := _player()
	_calm(p)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var coin := _pickup(m, Pickup.Type.MONEY, Vector2(vs.x * 0.5, vs.y * 0.30))
	await _frames(3)
	_check(coin.flight_tag_text() == "", "no COIN tag on a coin")
	var kinds := [Pickup.Type.HEALTH_SMALL, Pickup.Type.TORPEDO, Pickup.Type.POWER_BEAM, Pickup.Type.POWER_PHASER, Pickup.Type.MONEY, Pickup.Type.LIFE]
	for i in 12:
		_pickup(m, kinds[i % kinds.size()], Vector2(vs.x * (0.15 + 0.07 * (i % 10)), vs.y * (0.25 + 0.05 * (i % 6))))
	_dummy_enemies(m, 6)
	await _frames(4)
	var rep: Pickup = null
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		if pk.type == Pickup.Type.HEALTH_SMALL and pk.flight_tag_text() != "":
			rep = pk
	_check(rep != null, "the other pickups keep their tag for a new player (REPAIR)")
	var bad: Array[String] = []
	var seen := {"boss": false, "guide": false, "combo": false, "tags": false}
	for step in 200:
		if step == 5:
			m._offer(m.GUIDE_TORPEDO, tr("TAP TO FIRE A TORPEDO"), Vector2(vs.x * 0.5, vs.y * 0.36), {"timeout": 30.0, "budget": false})
		if step % 25 == 10:
			Juice.callout(m, Vector2(vs.x * 0.5, vs.y * 0.32), tr("GREAT!"), Color.YELLOW, SbTheme.HEADING, 1.2)
		if step == 120:
			m._feel_boss_name_card(tr("HORNET QUEEN"))
		if step % 20 == 15:
			Pickup.show_collect_tag(p, Pickup.Type.TORPEDO)
		await get_tree().process_frame
		var L: Dictionary = m.text_layer_rects()
		for k in seen.keys():
			if not (L[k] as Array).is_empty():
				seen[k] = true
		var o := _layers_overlap(m)
		if o != "" and bad.size() < 4:
			bad.append("step %d: %s" % [step, o])
	_check(seen.boss and seen.guide and seen.combo and seen.tags, "busy scene really had all four layers", str(seen))
	_check(bad.is_empty(), "boss > guide > combo > tags: no two text layers touch (200 busy frames)", str(bad))
	SbCoach.dismiss_all()
	return true


func t_coin_tick() -> bool:
	var m := await _start(1)
	var p := _player()
	var t0: int = m.coin_ticks
	var money0: int = GameState.money
	_pickup(m, Pickup.Type.MONEY, p.global_position, 12)
	var got := await _until(func() -> bool: return GameState.money > money0, 3.0)
	await _frames(1)
	var lit: bool = m._money_label.self_modulate.r > 1.2
	_check(got and m.coin_ticks == t0 + 1 and lit, "a coin flown into: the coin counter ticks (lights up) once", "money %d -> %d ticks %d lit %s" % [money0, GameState.money, m.coin_ticks - t0, lit])
	await _wait(0.6)
	_check(lit and m._money_label.self_modulate.is_equal_approx(Color.WHITE), "the tick lit, then fades back")
	return true


# ================================================================ C. wheel names

func t_wheel_names() -> bool:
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
		for code in LANGS:
			Lang.apply(code)
			GameState.begin_run(777)
			GameState.current_level = 1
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
			await _frames(3)
			var mc: MobileControls = m._mobile_controls
			var w := mc._pad as MobileFireWheel
			var bad: Array[String] = []
			var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
			var rects: Array[Rect2] = []
			var origin: Vector2 = w.get_global_rect().position
			for s in 3:
				var lay: Dictionary = w.slot_labels(s)
				var nr: Rect2 = lay.name_rect
				nr.position += origin
				var lr: Rect2 = lay.lv_rect
				lr.position += origin
				if String(lay.name) != tr(String(MobileFireWheel.NAMES[s])):
					bad.append("slot %d name %s" % [s, lay.name])
				if not screen.encloses(nr):
					bad.append("%s off screen %s" % [lay.name, nr])
				if int(lay.px) < SbTheme.SMALL:
					bad.append("%s %d px" % [lay.name, lay.px])
				if float(lay.squeeze) < 0.8:
					bad.append("%s squeezed %.2f" % [lay.name, lay.squeeze])
				if float(lay.name_w) > nr.size.x - 8.0:
					bad.append("%s wider than its pill" % lay.name)
				if nr.intersects(mc._torpedo_btn.get_global_rect()):
					bad.append("%s under the torpedo" % lay.name)
				rects.append(nr)
				rects.append(lr.grow(-2.0))
			for i in rects.size():
				for j in range(i + 1, rects.size()):
					if rects[i].intersects(rects[j]):
						bad.append("overlap %d/%d" % [i, j])
			_check(bad.is_empty(), "%s %s: PHASER / BEAM / MISSILE on their slices with LV, nothing clipped" % [size_name, code], str(bad))
			m.queue_free()
			await _frames(3)
		vp.queue_free()
		await _frames(2)
	SbKit.fake_insets = null
	Lang.apply("en")
	SbPrefs.set_tips_on(true)
	return true


# ================================================================ D. run over number

func t_card_number() -> bool:
	var m := await _start(3)
	GameState.high_score = 50000
	GameState.run_score = 84251
	GameState.run_token = ""
	Online.finish_run(false)		# offline: what is sent, at the death
	GameState.run_score += 2		# the death dwell's survival points
	GameState.commit_high_score()	# what is saved
	var saved: int = GameState.high_score
	var shown: int = m._final_score()
	_check(saved == 84253 and shown == saved, "game over card number = the saved record", "card %d saved %d" % [shown, saved])
	var ui: Node = load("res://scripts/OnlineUI.gd").new()
	var host := Node.new()
	add_child(host)
	ui.set("host", host)
	add_child(ui)
	await _frames(2)
	ui.call("open_last_run")
	await _frames(4)
	var root: Node = ui.get("_root")
	var sc := root.find_child("RunScore", true, false) as Label
	var bl := root.find_child("BestLine", true, false) as Label
	var want: String = SbKit.fmt_int(saved)
	_check(sc != null and sc.text == tr("SCORE  %s") % want and bl != null and bl.text.ends_with(want),
		"RUN OVER card: SCORE and the best line both read the saved %s" % want, "%s / %s" % [sc.text if sc else "-", bl.text if bl else "-"])
	ui.call("close")
	ui.queue_free()
	host.queue_free()
	# a run that is not the record keeps the number it sent
	GameState.high_score = 90000
	GameState.run_score = 1200
	Online.finish_run(false)
	GameState.run_score += 2
	GameState.commit_high_score()
	_check(m._final_score() == 1200, "no record: the card keeps the run's sent score (guard: the fix applies to record runs only)")
	GameState.last_run = {}
	return true


# ================================================================ E. boss HUD

func t_boss_hud() -> bool:
	var m := await _start(4)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var home: Vector2 = m._hud_right.position
	_calm(_player())
	var boss := Boss.new()
	boss.type = Boss.Type.BOSS2
	boss.position = Vector2(vs.x * 0.5, -120.0)
	m.add_child(boss)
	EventBus.boss_spawned.emit(boss)
	boss.position.y = boss._target_y - 1.0
	await _until(func() -> bool: return boss.shown_arrived, 3.0)
	boss.position = Vector2(vs.x * 0.22, 150.0)		# over LIVES / SHIELD, as in frame 89
	await _wait(0.8)
	boss.position = Vector2(vs.x * 0.22, 150.0)
	await _frames(2)
	var hud_layer: int = m._hud_layer.layer
	var boss_layer: int = boss.get_canvas_layer_node().layer if boss.get_canvas_layer_node() != null else 0
	_check(hud_layer > boss_layer, "the HUD layer draws above the boss (%d > %d; structural, true before this round too)" % [hud_layer, boss_layer])
	var backs: Array = m.hud_backing()
	var ok_back: bool = backs.size() == 2
	if ok_back:
		ok_back = (backs[0] as Panel).visible and (backs[0] as Panel).modulate.a > 0.9 \
			and Rect2((backs[0] as Panel).position, (backs[0] as Panel).size).encloses(Rect2(m._hud_left.position, m._hud_left.size))
		ok_back = ok_back and (backs[1] as Panel).visible and Rect2((backs[1] as Panel).position, (backs[1] as Panel).size).encloses(m.score_rect(false))
	_check(ok_back, "a boss is here: dark backing behind LIVES / SHIELD / coins and behind SCORE")
	_check(not m.score_dodged and m._hud_right.position.is_equal_approx(home) and m._hud_right.modulate.a > 0.99, "the score keeps its one place during the boss fight", "%s vs %s" % [m._hud_right.position, home])
	_check(boss._hp_label != null and boss._hp_label.z_index >= 20 and boss._hp_label.z_index > boss.z_index, "the boss name sits above the boss sprite")
	var small: Array[String] = []
	for n in m._hud_root.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and l.text != "" and l.get_theme_font_size(&"font_size") < SbTheme.SMALL:
			small.append("%s %d" % [l.name, l.get_theme_font_size(&"font_size")])
	_check(small.is_empty(), "no HUD text under SbTheme.SMALL", str(small))
	if is_instance_valid(boss):
		boss.queue_free()
	await _wait(0.6)
	_check(not (backs[0] as Panel).visible, "boss gone: the backing goes")
	return true


# ================================================================ F. guides off words

func t_shop_guide() -> bool:
	for size_name in ["tall", "small"]:
		get_window().size = {"tall": Vector2i(1290, 2796), "small": Vector2i(750, 1334)}[size_name]
		for code in ["en", "de"]:
			Lang.apply(code)
			var m := await _start(2)
			var p := _player()
			_calm(p)
			SbPrefs.set_tips_on(true)
			SbCoach.reset_session()
			GameState.money = 18450
			p.weapon_levels = {0: 3, 1: 2, 2: 1}
			p.hp = int(p.max_hp * 0.5)
			var shop: StarbaseShop = SHOP.new()
			shop.player_ref = p
			m.add_child(shop)
			var up := await _until(func() -> bool: return SbCoach.is_up(), 3.0)
			await _frames(4)
			var c := SbCoach.current()
			if not up or c == null:
				_check(false, "%s %s: the shop guide shows" % [size_name, code])
			else:
				var b: Rect2 = c._bubble.get_global_rect()
				var words: Array[Rect2] = m.guide_text_keep_out(c)
				var hit: Array[String] = []
				for w in words:
					if w.intersects(b):
						hit.append(str(w))
				var lo: float = minf(c._tail.y, c._tip.y)
				var arrow := Rect2(Vector2(c._tip.x - 12.0, lo), Vector2(24.0, absf(c._tip.y - c._tail.y)))
				for w in words:
					if w.intersects(arrow):
						hit.append("arrow " + str(w))
				_check(hit.is_empty() and not b.intersects(c.target.get_global_rect()), "%s %s: TAP BUY guide covers no card words and not its button" % [size_name, code], str(hit))
				var tr_: Rect2 = c.target.get_global_rect()
				_check(absf(c._tip.y - tr_.position.y) < 12.0 or absf(c._tip.y - tr_.end.y) < 12.0, "%s %s: the arrow still points at the BUY button" % [size_name, code])
			SbCoach.dismiss_all()
			get_tree().paused = false
			shop.queue_free()
			await _frames(3)
	Lang.apply("en")
	return true


func t_guide_off_tags() -> bool:
	get_window().size = Vector2i(2048, 2732)
	var m := await _start(1)
	var p := _player()
	_calm(p)
	var mc: MobileControls = m._mobile_controls
	var tb: Vector2 = mc._torpedo_btn.get_global_rect().get_center()
	# pickups where the torpedo guide would land (frame tablet 121)
	var field_xf: Transform2D = m.get_viewport().get_canvas_transform()
	for i in 4:
		_pickup(m, [Pickup.Type.TORPEDO, Pickup.Type.HEALTH_SMALL][i % 2], field_xf.affine_inverse() * (tb + Vector2(-60.0 + 120.0 * (i % 2), -260.0 - 90.0 * float(i / 2))))
	await _frames(4)
	m._offer(m.GUIDE_TORPEDO, tr("TAP TO FIRE A TORPEDO"), mc._torpedo_btn, {"timeout": 30.0, "budget": false})
	await _frames(4)
	var c := SbCoach.current()
	var hit: Array[String] = []
	if c != null:
		var b: Rect2 = c._bubble.get_global_rect()
		for pk in get_tree().get_nodes_in_group(&"pickups"):
			var pkr: Rect2 = pk.flight_tag_canvas_rect()
			if pkr.size.x > 0.0 and pkr.intersects(b):
				hit.append(pk.flight_tag_text())
	var shown := 0
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		if pk.flight_tag_text() != "":
			shown += 1
	_check(c != null and hit.is_empty() and shown >= 3, "tablet: the torpedo guide sits clear of the pickup tags (they stay readable)", "hit %s shown %d" % [hit, shown])
	SbCoach.dismiss_all()
	get_window().size = Vector2i(750, 1334)
	return true
