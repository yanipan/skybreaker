extends Node
## Display round 2 test (scenes/tools/QClarity2Test.tscn, 28/11/2026). Judged by two kid-panel questions: "do I
## understand each number and icon" and "do I know what to tap". Main is the real current scene; controls are
## pressed with REAL touch events (Input.parse_input_event); pickups are taken by flying into the ship.
##  1. Pickup tags: a new player sees a word under each floating pickup (REPAIR, +1 TORPEDO, the gun's name,
##     COIN, 1UP!); the tag never covers the ship; after two collects of a kind its tags stop. The torpedo
##     pickup carries "+1".
##  2. Score popups are the score's white and fly into SCORE; coin popups carry the coin and the money colour
##     and fly into the coin counter; amounts unchanged. No BEST on a first run.
##  3. Fire wheel names: once, sector 1, new player, after the first shot; fade; never again. The ship's
##     weapon badge is a gun picture (no letter) and is not drawn while the wheel shows the active gun.
##  4. Fire guide: up until the first shot with a ring on the wheel; in a fight it is capped, returns after
##     5 s without a shot while enemies are on screen, at most 3 returns; never once the player has fired.
##  5. One guide at a time; none under the boss warning, the boss name card or the starbase sign; a guide in
##     a fight goes after the cap.
##  6. SCORE / BEST never under a boss: moved under the left column, or hidden.
##  7. Run over after an offline run: kinder line, own best shown; leaderboard far down: a star, own best.
##  8. Cutscene SKIP: big, solid, inside the safe area at three sizes; a real tap skips.
##  9. No clipped or overlapping label (wheel names, pickup tags, run-over, leaderboard, SKIP) in en, de, he,
##     ja at 750x1334, 1290x2796, 2048x2732 canvases.
## 10. Seeded sectors 1 + 3 (recorded on HEAD before this round, docs/quality/after/clarity2/
##     seed_record_head.json): the same drops, score and coins. Needs --fixed-fps 60.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --fixed-fps 60 --path . res://scenes/tools/QClarity2Test.tscn [-- --only=t_a,t_b]

const MAIN := "res://scenes/main/Main.tscn"
const START := "res://scenes/main/StartScreen.tscn"
var _prefs := "user://q_clarity2_test_%d.cfg" % OS.get_process_id()
var _old_prefs := ""
const RECORD := "res://docs/quality/after/clarity2/seed_record_head.json"
const RECORD_FRAMES: int = 5400
const PACE_USEC: int = 16900
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const WINDOWS := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const LANGS: Array[String] = ["en", "de", "he", "ja"]
## The seeded sector runs first, on a fresh process like the HEAD record (no state left by other checks).
const TESTS: Array[String] = ["t_seeded_sector_unchanged", "t_pickup_tags", "t_popups_score_vs_coin", "t_wheel_names_and_badge", "t_fire_guide",
	"t_one_guide", "t_score_dodges_boss", "t_run_over_and_board", "t_skip_button", "t_layout_langs"]

var _old_net_mode: int
var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
var runner := false
var passed := 0
var failed := 0
var _old_controls := {}
var _old_sfx_volume := 1.0
var _only: PackedStringArray = []
var _record_mode := false
var _start_window := Vector2i.ZERO		## the window as the run started (the record was made in it)


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QClarity2TestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	_test_state.capture()
	_old_net_mode = Net.mode
	_start_window = get_window().size
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
		elif a == "--record":
			_record_mode = true
	SaveSystem.begin_coop_hold()
	_old_sfx_volume = AudioManager.get_sfx_volume()
	AudioManager.set_sfx_volume(1.0, false)
	_old_controls = {"side": GameState.controls_side, "joystick": GameState.joystick_enabled}
	GameState.controls_side = GameState.ControlsSide.LEFT
	GameState.joystick_enabled = true
	_old_prefs = SbPrefs.file_path
	SbPrefs.file_path = _prefs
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
	if _record_mode:
		var rec: Dictionary = await _record_both()
		print("RECORD_JSON ", JSON.stringify(rec))
		print("RECORDED %d drops, score %d, money %d" % [(rec["drops"] as Array).size(), int(rec["score"]), int(rec["money"])])
	else:
		for t in TESTS:
			if not _only.is_empty() and not _only.has(t):
				continue
			var ok: Variant = await call(t)
			if ok != true:
				_check(false, "%s finished (runtime error?)" % t)
	_finish()


func _finish() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbKit.fake_insets = null
	SaveSystem.end_coop_hold()
	AudioManager.set_sfx_volume(_old_sfx_volume, false)
	GameState.controls_side = _old_controls["side"]
	GameState.joystick_enabled = _old_controls["joystick"]
	_wipe_prefs()
	SbPrefs.file_path = _old_prefs
	SbPrefs.reread()
	get_tree().unload_current_scene()
	Net.mode = _old_net_mode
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
	for f in [_prefs, _prefs + ".tmp", _prefs + ".bak", _prefs + ".corrupt"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _until(cond: Callable, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if cond.call():
			return true
		await get_tree().process_frame
		t += maxf(get_process_delta_time(), 0.001)
	return cond.call()


func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


class FakeHost extends Node:
	func start_challenge(_code: String, _target: int, _who: String, _msg: Label) -> void:
		pass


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


func _tap_at(p: Vector2) -> void:
	_touch(0, p, true)
	await _frames(2)
	_touch(0, p, false)
	await _frames(2)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


## A finger held on the wheel's top wedge for `sec`, then lifted (the first shot).
func _hold_wheel(mc: MobileControls, sec: float, idx: int = 1) -> void:
	var wc: Vector2 = mc._pad.get_global_rect().get_center() + Vector2(0, -mc._pad.radius * 0.6)
	_touch(idx, wc, true)
	await _wait(sec)
	_touch(idx, wc, false)
	await _frames(2)


# ---------------------------------------------------------------- game setup

func _start(level: int = 1, fresh: bool = true) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
	if fresh:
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
	if fresh:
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
	_force_touch(m)
	if m._spawner != null:
		m._spawner.set_process(false)
	await _frames(3)
	return m


func _calm(p: Node2D) -> void:
	p.set_deferred("monitoring", false)
	p.set_deferred("monitorable", false)


func _ship_rect(p: Node2D) -> Rect2:
	var half: float = 0.5 * float(p.get("ship_size"))
	var c: Vector2 = p.get_global_transform_with_canvas().origin
	return Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)


func _pickup(m: Node, t: int, at: Vector2, value: int = 12) -> Pickup:
	var pk: Pickup = load("res://scripts/Pickup.gd").new()
	pk.type = t
	pk.money_value = value
	pk.fall_speed = 0.0
	pk.position = at
	m.add_child(pk)
	return pk


## Plain nodes in the enemies group on screen near the top (no sprite, no fire).
func _dummy_enemies(m: Node, n: int) -> void:
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	for i in n:
		var e := Node2D.new()
		e.name = "DummyEnemy%d" % i
		e.add_to_group(&"enemies")
		e.position = Vector2(vs.x * (0.2 + 0.08 * i), vs.y * 0.2)
		m.add_child(e)


func _clear_dummies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if str(e.name).begins_with("DummyEnemy"):
			e.free()


func _ink(l: Label) -> Rect2:
	var r := l.get_global_rect()
	var px: int = l.get_theme_font_size(&"font_size")
	var f: Font = l.get_theme_font(&"font")
	var w: float = minf(r.size.x, f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var x: float = r.position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (r.size.x - w) * 0.5
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += r.size.x - w
	var lines: int = maxi(1, l.get_line_count())
	var h: float = float(px) * 1.15 * float(lines)
	return Rect2(x, r.get_center().y - h * 0.5, w, h)


func _force_touch(m: Node) -> void:
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()


# ---------------------------------------------------------------- seeded sector

## A real sector 1 (spawner on, a new player: guides, tags and names all allowed to show), the ship held in
## fire through the touch layer and swept left and right on a fixed path so it collects drops, its hull kept
## full by the harness. Records every drop (frame, type, value, place), the score and the coins.
func _record_sector(level: int = 1) -> Dictionary:
	get_window().size = _start_window		# the same field as the record (other checks resize the window)
	SbKit.fake_insets = null
	Lang.apply("en")
	SbKit.motion_override = 0.0
	await _frames(3)
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbPrefs.reset_seen()
	SbPrefs.set_tips_on(true)
	SbCoach.reset_session()
	GameState.begin_run(4242)
	GameState.clear_carry()
	GameState.clear_respawn()
	GameState.total_score = 0
	GameState.current_level = level
	GameState.lives = 3
	GameState.money = 0
	GameState.high_score = 0
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	get_tree().change_scene_to_file(MAIN)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree(), 5.0)
	var m := _main()
	_force_touch(m)
	seed(86420)
	var mc: Variant = m._mobile_controls
	mc._set_weapon(0, true)
	var drops: Array = []
	var seen := {}
	var odd_delta := 0
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var start_main: Variant = m
	var frames_run := 0
	var t0: int = Time.get_ticks_usec()
	for f in RECORD_FRAMES:
		await get_tree().physics_frame
		# Some game systems draw from the global stream behind wall-clock gates (popup and sound caps, combo
		# windows). The harness makes the wall clock follow the game clock: every step starts exactly
		# PACE_USEC after the last (a pace that keeps every gate a few ms away from a frame boundary), and
		# the stream is re-seeded at the start of every step. A drop then changes only if code adds or
		# removes a draw.
		var wait: int = t0 + f * PACE_USEC - Time.get_ticks_usec()
		if wait > 0:
			OS.delay_usec(wait)
		seed(86420 + f * 7919)
		if _main() != start_main:
			break		# the sector ended (warp): the record covers this one sector
		frames_run = f + 1
		if absf(get_process_delta_time() - 1.0 / 60.0) > 0.0005:
			odd_delta += 1
		var pp: Variant = get_tree().get_first_node_in_group(&"player")
		if pp == null or not is_instance_valid(pp):
			continue
		pp.hp = pp.max_hp
		var x: float = vs.x * 0.5 + sin(float(f) * 0.021) * vs.x * 0.32
		pp.position = Vector2(x, vs.y * 0.74)
		if "_target_position" in pp:
			pp._target_position = pp.position
		for pk in get_tree().get_nodes_in_group(&"pickups"):
			if not is_instance_valid(pk) or pk.is_queued_for_deletion():
				continue
			var id: int = pk.get_instance_id()
			if seen.has(id):
				continue
			seen[id] = true
			drops.append("%d:%d:%d:%d:%d" % [f, int(pk.get("type")), int(pk.get("money_value")), int(round(pk.position.x)), int(round(pk.position.y))])
	if is_instance_valid(mc):
		mc._set_weapon(0, false)
	return {"drops": drops, "score": GameState.run_score, "money": GameState.money, "odd_delta": odd_delta, "frames": frames_run}


## Sectors 1 and 3, one after the other (sector 1 alone drops too few pickups to mean much).
func _record_both() -> Dictionary:
	# Match a fresh process, including saved settings and fields begin_run does not reset.
	var defaults = load("res://scripts/autoloads/GameState.gd").new()
	for p in defaults.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			GameState.set(p.name, defaults.get(p.name))
	defaults.free()
	Net.mode = Net.Mode.OFF
	SbPrefs.reread()
	var a: Dictionary = await _record_sector(1)
	var b: Dictionary = await _record_sector(3)
	# the sector ended into the starbase: close what it opened over the root, as the player leaving would
	for n in get_tree().root.get_children():
		if n is StarbaseShop or n is Cutscene:
			n.queue_free()
	get_tree().paused = false
	get_tree().change_scene_to_file(START)
	await _frames(4)
	get_tree().unload_current_scene()
	await _frames(4)
	SbCoach.reset_session()
	var drops: Array = []
	for d in a["drops"]:
		drops.append("s1:" + str(d))
	for d in b["drops"]:
		drops.append("s3:" + str(d))
	return {"drops": drops, "score": int(a["score"]) + int(b["score"]), "money": int(a["money"]) + int(b["money"]),
		"odd_delta": int(a["odd_delta"]) + int(b["odd_delta"]), "frames": int(a["frames"]) + int(b["frames"])}


func t_seeded_sector_unchanged() -> bool:
	if not FileAccess.file_exists(RECORD):
		_check(false, "seeded record from HEAD exists", RECORD)
		return true
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECORD))
	var now: Dictionary = await _record_both()
	_check(int(now["odd_delta"]) == 0, "the recorded sector ran at a fixed 1/60 s step (run with --fixed-fps 60)", "%d odd frames" % int(now["odd_delta"]))
	var hd: Array = head["drops"]
	var nd: Array = now["drops"]
	var first_diff := -1
	for i in mini(hd.size(), nd.size()):
		if str(hd[i]) != str(nd[i]):
			first_diff = i
			break
	_check(hd.size() >= 8 and hd.size() == nd.size() and first_diff < 0, "seeded sectors 1 + 3: the same %d drops (frame, type, value, place) as HEAD" % hd.size(),
		"head %d now %d first diff %d: %s vs %s" % [hd.size(), nd.size(), first_diff, hd[first_diff] if first_diff >= 0 else "", nd[first_diff] if first_diff >= 0 else ""])
	_check(int(now["score"]) == int(head["score"]) and int(head["score"]) > 0, "seeded sectors 1 + 3: score %d as HEAD" % int(head["score"]), "now %d" % int(now["score"]))
	_check(int(now["money"]) == int(head["money"]) and int(head["money"]) > 0, "seeded sectors 1 + 3: coins %d as HEAD" % int(head["money"]), "now %d" % int(now["money"]))
	return true


# ---------------------------------------------------------------- 1. pickup tags

func t_pickup_tags() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	var p := _player()
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	p.position = Vector2(vs.x * 0.5, vs.y * 0.75)
	p._target_position = p.position
	p.weapon_levels = {0: 1, 1: 1, 2: 1}
	_calm(p)		# no collecting while the tags are flown at the ship
	await _frames(2)
	var cases := {
		Pickup.Type.HEALTH_MEDIUM: [tr("REPAIR"), "repair"], Pickup.Type.TORPEDO: [tr("+1 TORPEDO"), "torpedo"],
		Pickup.Type.MONEY: ["", "coin"], Pickup.Type.LIFE: [tr("1UP!"), "life"],		# final round 28/11: no COIN tag
		Pickup.Type.POWER_PHASER: [tr("PHASER"), "power0"], Pickup.Type.POWER_BEAM: [tr("BEAM"), "power1"],
		Pickup.Type.POWER_MISSILE: [tr("MISSILE"), "power2"],
	}
	_check(Pickup.badge_text(Pickup.Type.TORPEDO) == "+1" and Pickup.badge_text(Pickup.Type.HEALTH_SMALL) == "", "the torpedo pickup carries a +1 chip (an item, not a second torpedo button)")
	# A new player: every floating kind shows its word, upright, on screen, never on the ship.
	var bad: Array[String] = []
	for t in cases.keys():
		var pk := _pickup(m, t, Vector2(vs.x * 0.5, vs.y * 0.3))
		await _frames(3)
		if pk.flight_tag_text() != cases[t][0]:
			bad.append("%s says '%s'" % [Pickup.Type.keys()[t], pk.flight_tag_text()])
		# fly it toward the ship in steps: the tag moves above, then goes; it never covers the ship
		var ship := _ship_rect(p)
		for k in 24:
			pk.position = Vector2(vs.x * 0.5 + (40.0 if k % 2 == 0 else -40.0), lerpf(vs.y * 0.3, p.position.y + 30.0, float(k) / 23.0))
			await _frames(1)
			var tr_rect: Rect2 = pk.flight_tag_canvas_rect()
			if tr_rect.size.x > 0.0 and tr_rect.intersects(ship):
				bad.append("%s tag on the ship at step %d" % [Pickup.Type.keys()[t], k])
				break
			if tr_rect.size.x > 0.0 and not Rect2(Vector2.ZERO, vs).encloses(tr_rect):
				bad.append("%s tag off screen" % Pickup.Type.keys()[t])
				break
		pk.free()
	_check(bad.is_empty(), "new player: each floating pickup shows its word (REPAIR, +1 TORPEDO, COIN, 1UP!, the gun's name), on screen, never on the ship", "; ".join(PackedStringArray(bad.slice(0, 3))))
	# A pickup at the screen edge keeps its whole tag on screen.
	var edge := _pickup(m, Pickup.Type.TORPEDO, Vector2(6, vs.y * 0.3))
	await _frames(3)
	_check(Rect2(Vector2.ZERO, vs).encloses(edge.flight_tag_canvas_rect()) and edge.flight_tag_text() != "", "a pickup at the left edge keeps its whole tag on screen", str(edge.flight_tag_canvas_rect()))
	edge.free()
	# Taken twice by flying into the ship (the ship's own pickup handler): then the tags stop.
	p.set_deferred("monitoring", true)
	p.set_deferred("monitorable", true)
	await _frames(2)
	for t in cases.keys():
		for n in 2:
			var before_money: int = GameState.money
			var pid: int = _pickup(m, t, p.position).get_instance_id()
			await _until(func() -> bool: return not is_instance_id_valid(pid), 2.0)
			if t == Pickup.Type.MONEY and GameState.money != before_money + 12:
				bad.append("coin worth %d" % (GameState.money - before_money))
		var after := _pickup(m, t, Vector2(vs.x * 0.5, vs.y * 0.3))
		await _frames(3)
		if after.flight_tag_text() != "" or Pickup.collects(cases[t][1]) != 2:
			bad.append("%s still tagged after 2 collects (count %d)" % [Pickup.Type.keys()[t], Pickup.collects(cases[t][1])])
		after.free()
	_check(bad.is_empty(), "after two collects of a kind (taken by the ship), its tags stop; a coin still adds exactly its value", "; ".join(PackedStringArray(bad.slice(0, 3))))
	# Other kinds still tagged while the collected ones are clean.
	var hf := _pickup(m, Pickup.Type.SIDEKICK, Vector2(vs.x * 0.5, vs.y * 0.3))
	await _frames(3)
	_check(hf.flight_tag_text() == tr("PEPPER IS HERE!"), "a kind never collected keeps its word", hf.flight_tag_text())
	hf.free()
	SbPrefs.set_tips_on(true)
	return true


# ---------------------------------------------------------------- 2. score vs coin popups

func t_popups_score_vs_coin() -> bool:
	SbPrefs.set_tips_on(false)
	SbKit.motion_override = 1.0
	var m := await _start()
	var p := _player()
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	p.position = Vector2(vs.x * 0.5, vs.y * 0.75)
	p._target_position = p.position
	await _frames(3)
	_check(not m._high_score_label.visible, "first run (no saved record): no BEST under SCORE")
	GameState.high_score = 300
	m._write_score()
	_check(m._high_score_label.visible, "with a saved record: BEST shows")
	GameState.high_score = 0
	m._write_score()
	var sp: ScorePopup = ScorePopup.new()
	sp.amount = 10
	sp.position = Vector2(vs.x * 0.4, vs.y * 0.5)
	m.add_child(sp)
	await _frames(2)
	_check(sp.kind == "score" and sp._label.text == "+10" and sp._label.get_theme_color(&"font_color") == SbTheme.TEXT and sp._label.find_child("CoinIcon", true, false) == null,
		"a kill's +10 is the score's white, no coin", "kind %s text %s" % [sp.kind, sp._label.text])
	var sp_big: ScorePopup = ScorePopup.new()
	sp_big.amount = 80
	sp_big.position = Vector2(vs.x * 0.6, vs.y * 0.5)
	m.add_child(sp_big)
	await _frames(2)
	_check(sp_big._label.get_theme_color(&"font_color") == SbTheme.TEXT and sp_big._label.get_theme_color(&"font_color") != SbTheme.MONEY, "a big kill's +80 is white too (gold is the coins' colour)")
	var target: Vector2 = ScorePopup.score_target
	var sr: Rect2 = m._score_label.get_global_rect()
	_check(target != Vector2.INF and sr.grow(40.0).has_point(target), "score popups aim at SCORE", "%s vs %s" % [target, sr])
	var d0: float = sp.canvas_pos().distance_to(target)
	await _wait(sp.lifetime * 0.9)
	var d1: float = sp.canvas_pos().distance_to(target) if is_instance_valid(sp) else 0.0
	_check(d1 < d0 * 0.3, "the +10 flies into SCORE", "%.0f -> %.0f" % [d0, d1])
	# a coin taken by the ship: coin icon, money colour, flies to the coin counter, adds exactly 12
	var before: int = GameState.money
	var cid: int = _pickup(m, Pickup.Type.MONEY, p.position, 12).get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(cid), 2.0)
	await _frames(1)
	var cp: ScorePopup = null
	for c in m.get_children():
		if c is ScorePopup and (c as ScorePopup).kind == "coin":
			cp = c
	_check(GameState.money == before + 12, "the coin adds exactly 12", str(GameState.money - before))
	_check(cp != null and cp._label.text == "+12" and cp._label.find_child("CoinIcon", true, false) != null and cp._label.get_theme_color(&"font_color") == SbTheme.MONEY,
		"the coin's +12 carries the coin and the money colour")
	if cp != null:
		var ct: Vector2 = ScorePopup.coin_target
		var cr: Rect2 = m._money_counter.get_global_rect()
		var c0: float = cp.canvas_pos().distance_to(ct)
		await _wait(cp.lifetime * 0.9)
		var c1: float = cp.canvas_pos().distance_to(ct) if is_instance_valid(cp) else 0.0
		_check(cr.grow(30.0).has_point(ct) and c1 < c0 * 0.3, "the +12 flies into the coin counter", "%.0f -> %.0f, target %s in %s" % [c0, c1, ct, cr])
	# reduce motion: no flight (the old rise), same amount
	SbKit.motion_override = 0.0
	var sp2: ScorePopup = ScorePopup.new()
	sp2.amount = 25
	sp2.position = Vector2(vs.x * 0.4, vs.y * 0.5)
	m.add_child(sp2)
	await _frames(2)
	_check(sp2._fly_target == Vector2.INF and sp2._label.text == "+25", "reduce motion: the popup does not fly, the amount is the same")
	SbPrefs.set_tips_on(true)
	return true


# ---------------------------------------------------------------- 3. wheel names + weapon badge

func t_wheel_names_and_badge() -> bool:
	var m := await _start()
	var p := _player()
	_calm(p)
	var mc: MobileControls = m._mobile_controls
	SbPrefs.mark_seen("hud_move")
	await _frames(2)
	# Final round 28/11: the names are drawn on the wheel's slices all the time (q_final_test t_wheel_names
	# checks their fit); the one-time name boxes beside the wheel are no longer shown.
	await _hold_wheel(mc, 0.4)		# the first shot, a real finger on the wheel
	var texts: Array = []
	for si in 3:
		texts.append(String((mc._pad as MobileFireWheel).slot_labels(si).name))
	_check(texts == [tr("PHASER"), tr("BEAM"), tr("MISSILE")], "the names read PHASER, BEAM, MISSILE", str(texts))
	await _hold_wheel(mc, 0.3)
	await _wait(2.0)
	_check(not mc.wheel_names_up(), "the names show only once")
	# sector 2 for a new player: no names
	var m2 := await _start(2)
	var mc2: MobileControls = m2._mobile_controls
	_calm(_player())
	SbPrefs.mark_seen("hud_move")
	await _hold_wheel(mc2, 0.4)
	await _wait(2.0)
	_check(not mc2.wheel_names_up(), "sector 2: no wheel names")
	# the badge by the ship shows the lit wedge's gun: slide a real finger to the beam wedge
	var p2 := _player()
	var wheel := mc2._pad as MobileFireWheel
	var c: Vector2 = wheel.get_global_rect().get_center()
	var top: Vector2 = c + MobileFireWheel.slot_dir(0, wheel.right_side) * wheel.radius * 0.6
	var beam: Vector2 = c + MobileFireWheel.slot_dir(1, wheel.right_side) * wheel.radius * 0.6
	_touch(1, top, true)
	await _frames(3)
	_drag(1, beam, beam - top)
	await _frames(4)
	var on_beam: bool = int(p2.weapon_type) == 1 and p2.weapon_mark_slot() == 1
	_touch(1, beam, false)
	await _frames(2)
	_check(on_beam, "the ship's badge follows the gun of the wedge under the finger (beam), as a picture", "weapon %d mark %d" % [int(p2.weapon_type), p2.weapon_mark_slot()])
	_check(p2.weapon_mark_hidden, "with the fire wheel on screen the ship's badge is not drawn (the wheel lights the gun)")
	mc2.visible = false
	await _frames(3)
	_check(not p2.weapon_mark_hidden, "without the touch layer (desktop) the badge shows again")
	mc2.visible = true
	await _frames(2)
	return true


# ---------------------------------------------------------------- 4. fire guide

func t_fire_guide() -> bool:
	var m := await _start()
	var p := _player()
	_calm(p)
	var mc: MobileControls = m._mobile_controls
	SbPrefs.mark_seen("hud_move")
	var up := await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", 4.0)
	await _frames(2)
	_check(up and (mc._pad as MobileFireWheel).teach, "new player: HOLD HERE TO FIRE with a pulsing ring on the wheel")
	# no enemies: it stays (no cap outside a fight)
	await _wait(8.0)
	_check(SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", "no fight: the fire guide stays until the first shot")
	# a fight starts and the player still does not fire: cap, then up to 3 returns, 5 s apart
	_dummy_enemies(m, 3)
	Engine.time_scale = 4.0
	var shows_at_cap: int = m.fire_guide_shows
	var log: Array = []
	var was_up := true
	var t := 0.0
	var gap_ok := true
	var down_at := -1.0
	while t < 90.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var now_up: bool = SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire"
		if was_up and not now_up:
			log.append("down %.1f" % t)
			down_at = t
		elif not was_up and now_up:
			log.append("up %.1f" % t)
			if down_at >= 0.0 and t - down_at < float(m.FIRE_RETURN_SECS) - 0.3:
				gap_ok = false
		was_up = now_up
	Engine.time_scale = 1.0
	var returns: int = m.fire_guide_shows - shows_at_cap
	_check(int(SbPrefs.get_value("hud_fire_returns", 0)) == 3 and returns == 3, "in a fight: the fire guide is capped and returns at most 3 times", "returns %d (pref %d) %s" % [returns, int(SbPrefs.get_value("hud_fire_returns", 0)), str(log)])
	_check(gap_ok, "each return comes after %.0f s without a shot" % float(m.FIRE_RETURN_SECS), str(log))
	# a fresh new player: fires with a real finger; the guide goes and never comes back
	var m2 := await _start()
	var p2 := _player()
	_calm(p2)
	var mc2: MobileControls = m2._mobile_controls
	SbPrefs.mark_seen("hud_move")
	await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire", 4.0)
	await _hold_wheel(mc2, 0.3)
	await _frames(3)
	_check(not (SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire") and not (mc2._pad as MobileFireWheel).teach, "the first real shot closes the fire guide and its ring")
	_dummy_enemies(m2, 3)
	var shows: int = m2.fire_guide_shows
	Engine.time_scale = 4.0
	var seen_again := false
	t = 0.0
	while t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire":
			seen_again = true
	Engine.time_scale = 1.0
	_check(not seen_again and m2.fire_guide_shows == shows, "once the player has fired, the fire guide never appears again (40 s of fight without a shot)")
	# and not in a later scene either
	var m3 := await _start(1, false)
	_calm(_player())
	await _wait(4.0)
	_check(m3.fire_guide_shows == 0, "a later run of a player who has fired: no fire guide")
	_clear_dummies()
	return true


# ---------------------------------------------------------------- 5. one guide at a time

func t_one_guide() -> bool:
	var m := await _start()
	var p := _player()
	_calm(p)
	SbPrefs.set_value("hud_fired_once", true)
	SbPrefs.mark_seen("hud_move")
	p.torpedo_count = 2
	m._guide_play_secs = 20.0
	_dummy_enemies(m, 7)
	var up := await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_torpedo", 4.0)
	_check(up, "torpedo guide shows in a fight")
	var most := 0
	var secs := 0.0
	while SbCoach.is_up() and secs < 12.0:
		await get_tree().process_frame
		secs += get_process_delta_time()
		most = maxi(most, _coach_count(m))
	_check(secs <= float(m.GUIDE_COMBAT_CAP_SECS) + 0.3, "a guide in a fight goes within %.0f s" % float(m.GUIDE_COMBAT_CAP_SECS), "%.1f s" % secs)
	_check(most <= 1, "never two guide boxes at once", str(most))
	_clear_dummies()
	# boss warning: an open guide gives way and none shows under it
	var m2 := await _start()
	_calm(_player())
	await _until(func() -> bool: return SbCoach.is_up(), 4.0)
	var had := SbCoach.is_up()
	m2._feel_boss_warning(3.0)
	await _frames(3)
	var shown_under := false
	for i in 120:
		await get_tree().process_frame
		if SbCoach.is_up() and m2._boss_warning != null:
			shown_under = true
	_check(had and not shown_under, "under the boss warning: the guide gives way, none shows")
	m2._feel_boss_warning_end()
	await _frames(3)
	# boss name card
	m2._feel_boss_name_card("IRON TORTOISE")
	await _frames(2)
	var under_card := false
	for i in 60:
		await get_tree().process_frame
		if SbCoach.is_up() and m2._hud_root.get_node_or_null(^"BossNameCard") != null:
			under_card = true
	_check(not under_card, "under the boss name card: no guide")
	# starbase: the drag guide never stacks on the shop sign
	var m3 := await _start(2)
	_calm(_player())
	var sb: Node2D = load("res://scripts/Starbase.gd").new()
	var vs: Vector2 = m3.get_viewport().get_visible_rect().size
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.33)
	sb.drift_speed = 0.0
	m3.add_child(sb)
	var stacked := false
	for i in 240:
		await get_tree().process_frame
		if SbCoach.is_up():
			stacked = true
	_check(not stacked, "at the starbase: no guide box next to the shop sign")
	sb.queue_free()
	return true


func _coach_count(m: Node) -> int:
	var n := 0
	for c in m._guide_root.get_children():
		if c is SbCoach and not c.is_queued_for_deletion():
			n += 1
	return n


# ---------------------------------------------------------------- 6. score block vs boss

func t_score_dodges_boss() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start(4)
	_calm(_player())
	GameState.run_score = 1240
	GameState.high_score = 5300
	m._snap_hud()
	await _frames(3)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var b: Boss = load("res://scripts/Boss.gd").new()
	b.type = Boss.Type.BOSS2
	m.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	var bad: Array[String] = []
	for x in [0.15, 0.3, 0.5, 0.7, 0.85]:
		for y in [140.0, 220.0, 320.0]:
			b.position = Vector2(vs.x * x, y)
			for i in 4:
				await get_tree().process_frame
				m._update_score_fade(true, 10.0)
			var half: float = 0.5 * b.boss_size
			var br := Rect2(b.global_position - Vector2(half, half), Vector2(half, half) * 2.0)
			var shown: bool = m._hud_right.modulate.a > 0.05
			var sr: Rect2 = m.score_rect(m.score_dodged)
			# final round 28/11: the score keeps its place on a dark backing (Main._update_hud_backing)
			var backed: bool = m.hud_backing().size() == 2 and (m.hud_backing()[1] as Control).visible \
				and Rect2((m.hud_backing()[1] as Control).position, (m.hud_backing()[1] as Control).size).encloses(sr)
			if shown and sr.intersects(br) and not backed:
				bad.append("boss at %.2f,%d: score block %s on the boss %s" % [x, int(y), sr, br])
	_check(bad.is_empty(), "SCORE / BEST never drawn on a boss (moved under the left column or hidden)", "; ".join(PackedStringArray(bad.slice(0, 2))))
	b.position = Vector2(vs.x * 0.74, 200.0)
	for i in 4:
		await get_tree().process_frame
		m._update_score_fade(true, 10.0)
	# final round 28/11 (owner brief): one stable place for the score in boss fights, on its backing
	# boss HUD mode (28/11): during a boss fight the score steps away and the compact column shows
	var moved_ok: bool = (bool(m.boss_mode) and not m._hud_right.is_visible_in_tree()) or (not m.score_dodged and m._hud_right.modulate.a > 0.95 and m._hud_right.position.x > vs.x * 0.4 and (m.hud_backing()[1] as Control).visible)
	_check(moved_ok, "a boss over the top right: the score stays top right on its dark backing, fully shown", "dodged %s a %.2f x %.0f" % [m.score_dodged, m._hud_right.modulate.a, m._hud_right.position.x])
	# moved score labels stay clear of the left column's words
	var lefts: Array = []
	for l in m._hud_left.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text != "":
			lefts.append(_ink(l))
	var over := false
	for l in [m._score_label, m._high_score_label]:
		for r in lefts:
			if _ink(l).intersects(r):
				over = true
	_check(not over, "the moved score sits under the left column, on none of its words")
	b.queue_free()
	await _frames(2)
	for i in 3:
		await get_tree().process_frame
		m._update_score_fade(false, 10.0)
	_check(not m.score_dodged and is_equal_approx(m._hud_right.modulate.a, 1.0) and m._hud_right.position.x > vs.x * 0.4, "boss gone: SCORE / BEST back at the top right")
	SbPrefs.set_tips_on(true)
	return true


# ---------------------------------------------------------------- 7. run over + leaderboard

func t_run_over_and_board() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(3)
	get_tree().unload_current_scene()
	await _frames(3)
	var ui: Node = load("res://scripts/OnlineUI.gd").new()
	var host := FakeHost.new()
	add_child(host)
	ui.set("host", host)
	add_child(ui)
	GameState.high_score = 90000
	GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
	ui.call("open_last_run")
	await _frames(6)
	var root: Control = ui.get("_root")
	var rank := root.find_child("RankLine", true, false) as Label
	var best := root.find_child("BestLine", true, false) as Label
	_check(rank != null and rank.text == tr("Your score is saved on this phone. Play online to get on the board.") and rank.text != tr("Not ranked: this run started offline."),
		"run over after an offline run: the kind line, not 'Not ranked'", rank.text if rank else "none")
	_check(best != null and best.is_visible_in_tree() and best.text == tr("BEST RUN: %s") % SbKit.fmt_int(90000) and best.get_theme_font_size(&"font_size") >= SbTheme.HEADING,
		"the player's own best shows big on the card", best.text if best else "none")
	# same card, ranked: the rank line unchanged
	GameState.last_run = {"score": 412300, "sector": 15, "won": false, "ranked": true, "token": "x", "rank_all": 4, "rank_week": 1}
	ui.call("open_last_run")
	await _frames(6)
	root = ui.get("_root")
	rank = root.find_child("RankLine", true, false) as Label
	best = root.find_child("BestLine", true, false) as Label
	_check(rank.text == tr("Rank #%d all time  ·  #%d this week") % [4, 1] and best != null and best.text == tr("NEW BEST!  %s") % SbKit.fmt_int(412300), "a ranked run keeps its rank line; a record says NEW BEST!")
	GameState.last_run = {}
	ui.call("close")
	await _frames(3)
	# leaderboard: own row far down
	ui.call("open_leaderboard")
	await _frames(4)
	var rows: Array = []
	for i in 8:
		rows.append({"rank": i + 1, "name": "Wing_%02d" % i, "score": 900000 - i * 9000, "sector": 3})
	ui.call("_board_result", "week", {"success": true, "rows": rows, "me": {"rank": 1500, "name": "ACE_PILOT", "score": 840}})
	await _frames(6)
	root = ui.get("_root")
	var pinned := root.find_child("MyPinnedRow", true, false)
	var medal: Variant = null
	if pinned != null:
		for c in pinned.get_children():
			if c.has_method("shows_star"):
				medal = c
	var mb := root.find_child("MyBestLine", true, false) as Label
	_check(medal != null and medal.shows_star(), "far down the board: your row shows a star, not 999+")
	_check(mb != null and mb.is_visible_in_tree() and mb.text == tr("BEST RUN: %s") % SbKit.fmt_int(840) and SbKit.overflow_reason(mb) == "", "far down the board: your best shows big", mb.text if mb else "none")
	# own row in the list: no extra line, ranks under 1000 still show their number
	var rows2: Array = rows.duplicate(true)
	rows2[5]["me"] = true
	ui.call("_board_result", "week", {"success": true, "rows": rows2, "me": {"rank": 6, "name": "Wing_05", "score": 855000}})
	await _frames(6)
	_check(not mb.visible, "your own row on the list: no extra best line")
	ui.call("close")
	await _frames(3)
	ui.queue_free()
	host.queue_free()
	return true


# ---------------------------------------------------------------- 8. SKIP

func t_skip_button() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(3)
	get_tree().unload_current_scene()
	await _frames(3)
	var bad: Array[String] = []
	for size_name in CANVASES.keys():
		get_window().size = WINDOWS[size_name]
		SbKit.fake_insets = INSETS[size_name]
		SbKit.refresh_safe(get_tree())
		await _frames(3)
		var cs: Cutscene = load("res://scripts/Cutscene.gd").new()
		get_tree().root.add_child(cs)
		cs.play(CutsceneData.beats_for(CutsceneData.ALL_KEYS[0]))
		await _frames(6)
		var skip := cs.find_child("SkipButton", true, false) as Button
		var r: Rect2 = skip.get_global_rect()
		var safe: Rect2 = SbKit.safe_rect(get_viewport())
		if skip.get("kind") != "secondary":
			bad.append("%s kind %s" % [size_name, skip.get("kind")])
		if r.size.x < 240.0 or r.size.y < 100.0:
			bad.append("%s small %s" % [size_name, r.size])
		if not safe.encloses(r):
			bad.append("%s outside the safe area" % size_name)
		if SbKit.overflow_reason(skip) != "":
			bad.append("%s text: %s" % [size_name, SbKit.overflow_reason(skip)])
		var done := [false]
		cs.finished.connect(func() -> void: done[0] = true)
		await _wait(0.6)
		await _tap_at(r.get_center())
		await _until(func() -> bool: return done[0], 3.0)
		if not done[0]:
			bad.append("%s: a real tap on SKIP did not skip" % size_name)
		if is_instance_valid(cs):
			cs.queue_free()
		AudioManager.end_cutscene_music()
		get_tree().paused = false
		await _frames(3)
	_check(bad.is_empty(), "SKIP: a solid button at least 240x100, inside the safe area, a real tap skips, at three sizes", "; ".join(PackedStringArray(bad.slice(0, 3))))
	get_window().size = Vector2i(816, 1451)
	SbKit.fake_insets = null
	return true


# ---------------------------------------------------------------- 9. layout in four languages

func t_layout_langs() -> bool:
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
			var bad: Array[String] = []
			var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
			# --- the fight: wheel names, pickup tags
			GameState.begin_run(777)
			GameState.current_level = 1
			GameState.has_active_run = true
			GameState.pending_warp_entry = false
			GameState.resume_pending = false
			var m: Node = load(MAIN).instantiate()
			vp.add_child(m)
			await _frames(4)
			_force_touch(m)
			if m._spawner != null:
				m._spawner.set_process(false)
			var p: Node2D = null
			for c in m.get_children():
				if c is Player:
					p = c
			if p != null:
				_calm(p)
			var mc: MobileControls = m._mobile_controls
			mc.show_wheel_names(30.0)
			await _frames(4)
			var boxes: Array = mc.wheel_name_boxes()
			var keep: Array[Rect2] = [mc._torpedo_btn.get_global_rect(), mc._pause_btn.get_global_rect()]
			if mc._joystick != null and mc._joystick.visible:
				keep.append(mc._joystick.get_global_rect())
			for i in boxes.size():
				var b := boxes[i] as Control
				var r: Rect2 = b.get_global_rect()
				var w := b.find_child("Word", true, false) as Label
				if SbKit.overflow_reason(w) != "":
					bad.append("name %d: %s" % [i, SbKit.overflow_reason(w)])
				if not screen.encloses(r):
					bad.append("name %d off screen" % i)
				for k in keep:
					if r.intersects(k):
						bad.append("name %d on a control" % i)
				for j in boxes.size():
					if j != i and r.intersects((boxes[j] as Control).get_global_rect()):
						bad.append("names %d and %d overlap" % [i, j])
				if w.get_theme_font_size(&"font_size") < SbTheme.SMALL:
					bad.append("name %d below SMALL" % i)
			mc.hide_wheel_names()
			var xs := [8.0, vp.size.x * 0.5, vp.size.x - 8.0]
			for t in [Pickup.Type.HEALTH_FULL, Pickup.Type.POWER_MISSILE, Pickup.Type.SIDEKICK, Pickup.Type.MONEY, Pickup.Type.TORPEDO]:
				for x in xs:
					var pk: Pickup = load("res://scripts/Pickup.gd").new()
					pk.type = t
					pk.fall_speed = 0.0
					pk.position = Vector2(x, vp.size.y * 0.3)
					m.add_child(pk)
					await _frames(2)
					var tr_r: Rect2 = pk.flight_tag_canvas_rect()
					if (pk.flight_tag_text() == "") != (t == Pickup.Type.MONEY) or (t != Pickup.Type.MONEY and not screen.encloses(tr_r)):		# final round: no COIN tag
						bad.append("tag %s at x %.0f: '%s' %s" % [Pickup.Type.keys()[t], x, pk.flight_tag_text(), tr_r])
					pk.free()
			m.queue_free()
			await _frames(3)
			# --- run over + leaderboard + skip, in the same canvas
			var ui: Node = load("res://scripts/OnlineUI.gd").new()
			var host := FakeHost.new()
			vp.add_child(host)
			ui.set("host", host)
			vp.add_child(ui)
			GameState.high_score = 1284500
			GameState.last_run = {"score": 84251, "sector": 6, "won": false, "ranked": false, "token": ""}
			ui.call("open_last_run")
			await _frames(6)
			for l in (ui.get("_root") as Node).find_children("*", "Label", true, false):
				if (l as Label).is_visible_in_tree() and SbKit.overflow_reason(l) != "":
					bad.append("run over '%s': %s" % [(l as Label).text.left(20), SbKit.overflow_reason(l)])
			GameState.last_run = {}
			ui.call("close")
			await _frames(2)
			ui.call("open_leaderboard")
			await _frames(3)
			var rows: Array = []
			for i in 8:
				rows.append({"rank": i + 1, "name": "Wing_%02d" % i, "score": 900000 - i * 9000, "sector": 3})
			ui.call("_board_result", "week", {"success": true, "rows": rows, "me": {"rank": 1500, "name": "ACE_PILOT", "score": 1284500}})
			await _frames(6)
			var mb := (ui.get("_root") as Node).find_child("MyBestLine", true, false) as Label
			if mb == null or SbKit.overflow_reason(mb) != "" or not screen.encloses(mb.get_global_rect()):
				bad.append("my best line: %s" % (SbKit.overflow_reason(mb) if mb else "none"))
			ui.call("close")
			await _frames(2)
			ui.queue_free()
			host.queue_free()
			GameState.high_score = 0
			_check(bad.is_empty(), "no clipped or overlapping new text: %s %s" % [size_name, code], "; ".join(PackedStringArray(bad.slice(0, 3))))
			await _frames(2)
		vp.queue_free()
		await _frames(1)
	# SKIP label in the four languages (the real window, three sizes)
	var sk_bad: Array[String] = []
	for size_name in CANVASES.keys():
		get_window().size = WINDOWS[size_name]
		SbKit.fake_insets = INSETS[size_name]
		for code in LANGS:
			Lang.apply(code)
			var cs: Cutscene = load("res://scripts/Cutscene.gd").new()
			get_tree().root.add_child(cs)
			cs.play(CutsceneData.beats_for(CutsceneData.ALL_KEYS[0]))
			await _frames(4)
			var skip := cs.find_child("SkipButton", true, false) as Control
			if SbKit.overflow_reason(skip) != "" or not SbKit.safe_rect(get_viewport()).encloses(skip.get_global_rect()):
				sk_bad.append("%s %s" % [size_name, code])
			cs.queue_free()
			AudioManager.end_cutscene_music()
			get_tree().paused = false
			await _frames(2)
	_check(sk_bad.is_empty(), "SKIP fits and stays in the safe area: en de he ja at three sizes", ", ".join(PackedStringArray(sk_bad)))
	get_window().size = Vector2i(816, 1451)
	SbKit.fake_insets = null
	Lang.apply("en")
	SbPrefs.set_tips_on(true)
	return true
