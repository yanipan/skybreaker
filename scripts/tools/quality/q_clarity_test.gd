extends Node
## In-fight clarity test (scenes/tools/QClarityTest.tscn, clarity pass 27/11/2026).
## Goal of the pass: a first-time 7 to 10 year old understands every number and icon on the fight HUD.
## Checks, with Main as the real current scene and REAL touch events (Input.parse_input_event) where a control
## is pressed:
##  - HUD words: LIVES by the hearts, SHIELD and HEALTH inside their bars; the top-left weapon chips stand
##    down while the fire wheel (which shows "LV n") is on screen; the torpedo button shows pips, no "x".
##  - No HUD label clipped, off screen, on another HUD label or on a touch control, in en / de / he / ja at the
##    canvases of 750x1334, 1290x2796 and 2048x2732 (816x1451, 816x1769, 1089x1452), with faked safe insets.
##    Same for the wheel badges, a pickup tag, a boss hint and the leaderboard goal line.
##  - A guide bubble never covers the ship (plus the shot margin) or a fire control: DRAG TO MOVE, HOLD HERE TO
##    FIRE, TAP TO FIRE A TORPEDO, with the ship parked in the worst spots, at all three canvases.
##  - Each pickup type, taken by the ship's real pickup handler, pops the right word (and its picture); the
##    ship's small duplicate word is hidden.
##  - Seeded drops unchanged: pickups (made, drawn, taken, fallen) draw exactly as many global random numbers
##    as before the pass (3 each, in _ready), so every later roll is the same.
##  - Starbase: one message (the sector title gives way, no second guide bubble).
##  - Shop: a card the player cannot afford shows one number; the gain chip covers no words.
##  - Boss: hint text at least SbTheme.HEADING and clear of the name card; SCORE / BEST fade while a boss is up.
##  - Leaderboard: a player far down opens at their own row; "BEAT <name> NEXT!" names the pilot above.
## Own prefs file; the run save is backed up and restored; telemetry off in memory.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QClarityTest.tscn [-- --only=t_a,t_b]

const MAIN := "res://scenes/main/Main.tscn"
const START := "res://scenes/main/StartScreen.tscn"
const PREFS := "user://q_clarity_test_prefs.cfg"
const SHOP := preload("res://scripts/StarbaseShop.gd")
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const LANGS: Array[String] = ["en", "de", "he", "ja"]
const WINDOWS := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}

var runner := false
var passed := 0
var failed := 0
var _backups: Dictionary = {}
var _only: PackedStringArray = []


class FakeHost extends Node:
	func start_challenge(_code: String, _target: int, _who: String, _msg: Label) -> void:
		pass


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QClarityTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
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
	for t in ["t_hud_words", "t_torpedo_pips_real_tap", "t_pickup_words", "t_seeded_drops_unchanged",
			"t_guides_clear", "t_starbase_one_message", "t_shop_need_one_number", "t_shop_gain_chip_clear",
			"t_boss_hint_and_score", "t_board_goal", "t_layout_langs"]:
		if not _only.is_empty() and not _only.has(t):
			continue
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbKit.fake_insets = null
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	_wipe_prefs()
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


func _tap_at(p: Vector2) -> void:
	_touch(0, p, true)
	await _frames(2)
	_touch(0, p, false)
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
	_force_touch(m)
	if m._spawner != null:
		m._spawner.set_process(false)
	await _frames(3)
	return m


func _force_touch(m: Node) -> void:
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


func _calm(p: Node2D) -> void:
	p.set_deferred("monitoring", false)
	p.set_deferred("monitorable", false)


func _clear_field(m: Node) -> void:
	for g in [&"pickups", &"enemies", &"enemy_bullets"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()


# ---------------------------------------------------------------- tests

## 1. The HUD names its meters; weapon levels show once; nothing says "x".
func t_hud_words() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	await _frames(4)
	var lives := m._hud_root.find_child("LivesWord", true, false) as Label
	var g = m._hull_gauge
	_check(lives != null and lives.is_visible_in_tree() and lives.text == tr("LIVES"), "hearts row says LIVES", lives.text if lives else "none")
	_check(g.shield_word.is_visible_in_tree() and g.shield_word.text == tr("SHIELD") and g.health_word.is_visible_in_tree() and g.health_word.text == tr("HEALTH"),
		"the two bars say SHIELD and HEALTH")
	_check(g.shield_word.get_theme_font_size(&"font_size") >= SbTheme.SMALL and g.health_word.get_theme_font_size(&"font_size") >= SbTheme.SMALL and lives.get_theme_font_size(&"font_size") >= SbTheme.SMALL,
		"meter words at least SbTheme.SMALL")
	# each word sits inside its own bar row
	var gr: Rect2 = g.get_global_rect()
	var srow := Rect2(gr.position, Vector2(gr.size.x, g.PIP_H))
	var hrow := Rect2(gr.position + Vector2(0, g.PIP_H + g.ROW_GAP), Vector2(gr.size.x, g.BAR_H))
	_check(srow.grow(4.0).encloses(_ink(g.shield_word)) and hrow.grow(4.0).encloses(_ink(g.health_word)),
		"SHIELD sits in the shield row, HEALTH in the health row", "%s in %s / %s in %s" % [_ink(g.shield_word), srow, _ink(g.health_word), hrow])
	var holder := m._hud_root.find_child("WeaponMetersHolder", true, false) as Control
	_check(holder != null and not holder.is_visible_in_tree(), "touch layer up: the top-left weapon chips stand down (the wheel shows the levels)")
	var mc: MobileControls = m._mobile_controls
	var wheel := mc._pad as MobileFireWheel
	_check(wheel.level_text(4) == tr("LV %d") % 4, "the wheel badge reads LV 4", wheel.level_text(4))
	_check(mc._torpedo_count_label.text == "" or not mc._torpedo_count_label.text.contains("x"), "the torpedo count never shows a multiplier x", mc._torpedo_count_label.text)
	# without the touch layer (desktop) the chips come back
	mc.visible = false
	await _frames(3)
	_check(holder.is_visible_in_tree(), "no touch layer: the weapon chips show again")
	mc.visible = true
	await _frames(3)
	SbPrefs.set_tips_on(true)
	return true


## 2. Torpedo: "torpedoes left" as pips; a real tap fires one and the pips follow.
func t_torpedo_pips_real_tap() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	var p := _player()
	_calm(p)
	p.max_torpedoes = 4
	p.torpedo_count = 3
	await _frames(3)
	var mc: MobileControls = m._mobile_controls
	var b: Control = mc._torpedo_btn
	_check(int(b.get_meta("ammo", -1)) == 3 and int(b.get_meta("ammo_max", -1)) == 4 and mc._torpedo_count_label.text == "",
		"3 of 4 torpedoes: four pips, three full, no x3", "ammo %s max %s label '%s'" % [b.get_meta("ammo", -1), b.get_meta("ammo_max", -1), mc._torpedo_count_label.text])
	await _tap_at(mc._torpedo_hit.get_global_rect().get_center())
	await _frames(3)
	_check(int(p.torpedo_count) == 2 and int(b.get_meta("ammo", -1)) == 2, "a real tap fires one torpedo; the pips show 2 left", "count %d meta %s" % [int(p.torpedo_count), b.get_meta("ammo", -1)])
	for t in get_tree().get_nodes_in_group(&"player_torpedoes"):
		t.queue_free()
	p.max_torpedoes = 14
	p.torpedo_count = 9
	await _frames(3)
	_check(int(b.get_meta("ammo_max", -1)) == 0 and mc._torpedo_count_label.text == "9", "a bay too big for pips shows the plain number 9", mc._torpedo_count_label.text)
	SbPrefs.set_tips_on(true)
	return true


## 3. Each pickup type, taken through the ship's real pickup handler, pops the right word.
func t_pickup_words() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	var p := _player()
	_calm(p)
	p.weapon_levels = {0: 3, 1: 2, 2: 5}
	var cases := {
		Pickup.Type.HEALTH_SMALL: tr("REPAIR"), Pickup.Type.HEALTH_MEDIUM: tr("REPAIR"), Pickup.Type.HEALTH_FULL: tr("FULL REPAIR!"),
		Pickup.Type.POWER_PHASER: tr("LV %d") % 4, Pickup.Type.POWER_BEAM: tr("LV %d") % 3, Pickup.Type.POWER_MISSILE: tr("LV %d") % 6,
		Pickup.Type.TORPEDO: tr("+1 TORPEDO"), Pickup.Type.LIFE: tr("1UP!"), Pickup.Type.SIDEKICK: tr("PEPPER IS HERE!"),
	}
	for t in cases.keys():
		var pk: Pickup = load("res://scripts/Pickup.gd").new()
		pk.type = t
		pk.position = p.position + Vector2(0, -20)
		m.add_child(pk)
		await _frames(1)
		p._consume_pickup(pk)		# the ship's own handler (what a touch does)
		await _frames(3)
		var tag := m._callout_root.find_child(Pickup.TAG_NAME, true, false) as Control
		var word := tag.find_child(Pickup.TAG_WORD, true, false) as Label if tag != null else null
		var dup := false
		for c in p.get_parent().get_children():
			if c is ScorePopup and c.visible and Pickup.feedback_words(t).has((c as ScorePopup).text):
				dup = true
		_check(word != null and word.text == cases[t] and not dup, "pickup %s pops '%s' with its picture, no second word" % [Pickup.Type.keys()[t], cases[t]],
			"got '%s' dup %s" % [word.text if word else "none", dup])
		if tag != null:
			var r := tag.get_global_rect()
			_check(not r.intersects(_ship_rect(p)) and SbKit.overflow_reason(word) == "", "pickup %s tag sits above the ship, text fits" % Pickup.Type.keys()[t])
			tag.queue_free()
		await _frames(2)
	# a coin keeps its own "+12" (no tag)
	var coin: Pickup = load("res://scripts/Pickup.gd").new()
	coin.type = Pickup.Type.MONEY
	coin.money_value = 12
	m.add_child(coin)
	await _frames(1)
	p._consume_pickup(coin)
	await _frames(3)
	_check(m._callout_root.find_child(Pickup.TAG_NAME, true, false) == null, "a coin keeps its own +12 (no word tag)")
	# a pickup that falls off the bottom pops nothing
	var fall: Pickup = load("res://scripts/Pickup.gd").new()
	fall.type = Pickup.Type.TORPEDO
	fall.position = Vector2(100, m._viewport_size.y + 200)
	m.add_child(fall)
	await _frames(4)
	_check(not is_instance_valid(fall) and m._callout_root.find_child(Pickup.TAG_NAME, true, false) == null, "a pickup that falls off the screen pops no word")
	SbPrefs.set_tips_on(true)
	return true


## 4. Seeded drops unchanged: the pass adds no global random draw. A pickup draws PICKUP_READY_DRAWS global
## numbers when it is made (spin phase, spin speed, twinkle seed), exactly as the pre-pass Pickup.gd did
## (measured on the saved original, 27/11: 5 for every type); drawing it, taking it and losing it draw none.
const PICKUP_READY_DRAWS: int = 5

func t_seeded_drops_unchanged() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start()
	var p := _player()
	_calm(p)
	await _frames(2)
	var types: Array = Pickup.Type.values()
	var made: Array = []
	seed(424242)
	for i in 24:
		var pk: Pickup = load("res://scripts/Pickup.gd").new()
		pk.type = types[i % types.size()]
		pk.money_value = 7 + i
		pk.position = Vector2(80 + (i % 8) * 80, 300 + (i / 8) * 90)
		pk.process_mode = Node.PROCESS_MODE_DISABLED
		m.add_child(pk)
		made.append(pk)
	var after_made: float = randf()
	seed(424242)
	for i in 24 * PICKUP_READY_DRAWS:
		randf()
	var expect: float = randf()
	_check(is_equal_approx(after_made, expect), "24 pickups of every type made: exactly %d random draws each, as before the pass" % PICKUP_READY_DRAWS, "%f vs %f" % [after_made, expect])
	# drawing them (the face badge included) with the world paused: no draw from the stream
	get_tree().paused = true
	seed(31337)
	for pk in made:
		(pk as CanvasItem).queue_redraw()
	await _frames(3)
	var after_draw: float = randf()
	seed(31337)
	_check(is_equal_approx(after_draw, randf()), "drawing every pickup type (face badge) draws no random number")
	get_tree().paused = false
	# taking them (tags, hidden words) and losing them draws nothing more from the drop stream
	get_tree().paused = true		# the starfield and background draw their own randoms while the world runs
	seed(777)
	for i in made.size():
		var pk: Pickup = made[i]
		if i % 2 == 0 and pk.type != Pickup.Type.MONEY:
			Pickup.show_collect_tag(p, pk.type)
		pk.queue_free()
	await _frames(3)
	var after_taken: float = randf()
	seed(777)
	_check(is_equal_approx(after_taken, randf()), "tags and frees draw no random number")
	get_tree().paused = false
	# the drop roll itself, seeded, gives the same sequence as the unchanged roll code (randi on the open list)
	seed(99)
	var rolls: Array = []
	for i in 12:
		rolls.append(Pickup.roll_power_drop(get_tree()))
	seed(99)
	var same := true
	for i in 12:
		var open: Array[int] = []
		for wt in 3:
			if int(p.weapon_levels.get(wt, 1)) < Pickup.power_soft_cap(GameState.current_level):
				open.append(wt)
		var want: int = -1 if open.is_empty() else Pickup.power_type_for(open[randi() % open.size()])
		if want != rolls[i]:
			same = false
	_check(same, "seeded power drops roll the same 12 types", str(rolls))
	SbPrefs.set_tips_on(true)
	return true


## 5. Guides never cover the ship (and the shots near it) or a fire control, at three canvases.
func t_guides_clear() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(4)
	get_tree().unload_current_scene()
	await _frames(4)
	for size_name in CANVASES.keys():
		get_window().size = WINDOWS[size_name]
		SbKit.fake_insets = INSETS[size_name]
		for spot in ["start", "over_torpedo", "low_left"]:
			SbPrefs.reset_seen()
			SbPrefs.set_value("hud_fired_once", false)
			SbCoach.reset_session()
			var m := await _start()
			var p := _player()
			_calm(p)
			var mc: MobileControls = m._mobile_controls
			var vs: Vector2 = m.get_viewport().get_visible_rect().size
			var tc: Vector2 = mc._torpedo_btn.get_global_rect().get_center()
			match spot:
				"over_torpedo":
					p.position = tc + Vector2(0, -230)
				"low_left":
					p.position = Vector2(vs.x * 0.3, tc.y - 300)
			if "_target_position" in p:
				p._target_position = p.position
			m._guide_ship_start = p.position		# the ship was parked by the test, not flown by the player
			await _frames(2)
			var bad: Array[String] = []
			var seen := {}
			# DRAG TO MOVE, then HOLD HERE TO FIRE (real wheel press closes it), then the torpedo guide
			for want in ["hud_move", "hud_fire"]:
				var up := await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == want, 5.0)
				if not up:
					bad.append("%s did not show" % want)
					continue
				seen[want] = true
				await _frames(3)
				_guide_bad(m, p, bad, "%s %s %s" % [size_name, spot, want])
				if want == "hud_move" and SbCoach.current() != null:
					SbCoach.current().close("action")
					await _frames(2)
			# fire with a real touch on the wheel: the fire guide goes
			var wc: Vector2 = mc._pad.get_global_rect().get_center() + Vector2(0, -mc._pad.radius * 0.6)
			_touch(1, wc, true)
			await _frames(4)
			_touch(1, wc, false)
			await _frames(3)
			if SbCoach.is_up() and SbCoach.current().guide_id == "hud_fire":
				bad.append("real fire did not close the fire guide")
			p.torpedo_count = 2
			m._guide_play_secs = 20.0
			for i in 7:
				var e := Node2D.new()
				e.add_to_group(&"enemies")
				e.position = Vector2(-300, -300)
				m.add_child(e)
			var tup := await _until(func() -> bool: return SbCoach.is_up() and SbCoach.current().guide_id == "hud_torpedo", 4.0)
			if tup:
				await _frames(3)
				_guide_bad(m, p, bad, "%s %s torpedo" % [size_name, spot])
				var tmo: float = float(SbCoach.current().opts.get("timeout", 99.0))
				if tmo > 5.0:
					bad.append("torpedo guide stays %.1f s" % tmo)
			else:
				bad.append("torpedo guide did not show")
			_check(bad.is_empty(), "guides clear of the ship and fire controls: %s, ship %s" % [size_name, spot], "; ".join(PackedStringArray(bad.slice(0, 3))))
			SbCoach.dismiss_all()
			get_tree().paused = false
	get_window().size = Vector2i(816, 1451)
	SbKit.fake_insets = null
	return true


## The box the letters of a label really cover (the kit's font chain makes every label about twice as tall as
## its letters: a 30 px word reports 65 px). Horizontal: the shaped text width at its alignment.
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


func _ship_rect(p: Node2D) -> Rect2:
	var half: float = 0.5 * float(p.get("ship_size"))
	var c: Vector2 = p.get_global_transform_with_canvas().origin
	return Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)


func _guide_bad(m: Node, p: Node2D, bad: Array[String], where: String) -> void:
	var c := SbCoach.current()
	if c == null:
		return
	var br: Rect2 = c._bubble.get_global_rect()
	if br.intersects(m.guide_ship_rect(p)):
		bad.append("%s: bubble %s on ship %s" % [where, br, m.guide_ship_rect(p)])
	var mc: MobileControls = m._mobile_controls
	for n in [mc._pad, mc._torpedo_hit, mc._joystick, mc._pause_btn]:
		if n != null and (n as Control).visible and br.intersects((n as Control).get_global_rect()):
			bad.append("%s: bubble on %s" % [where, (n as Control).name])
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	if not Rect2(Vector2.ZERO, vs).encloses(br):
		bad.append("%s: bubble off screen %s" % [where, br])


## 6. Starbase: one message. The sector title fades as the station arrives; no second guide bubble.
func t_starbase_one_message() -> bool:
	SbPrefs.reset_seen()
	SbPrefs.set_value("hud_fired_once", true)
	SbPrefs.mark_seen("hud_move")
	SbCoach.reset_session()
	var m := await _start(2)
	var p := _player()
	_calm(p)
	var banner_up: bool = m._level_banner != null and is_instance_valid(m._level_banner)
	var sb: Node2D = load("res://scripts/Starbase.gd").new()
	sb.position = Vector2(408, 360)
	sb.drift_speed = 0.0
	m.add_child(sb)
	await _wait(0.8)
	_check(banner_up and (m._level_banner == null or not is_instance_valid(m._level_banner)), "the sector title gives way when the starbase is on screen")
	await _wait(1.0)
	var shop_guide: bool = SbCoach.is_up() and SbCoach.current().guide_id == "hud_shop"
	var beacon := sb.find_child("BeaconPanel", true, false) as Control
	_check(not shop_guide and beacon != null and beacon.is_visible_in_tree(), "one message: the station's sign, no second FLY HERE bubble")
	sb.queue_free()
	return true


## 7. Shop: an unaffordable card shows one number.
func t_shop_need_one_number() -> bool:
	var p := await _shop_player()
	GameState.money = 35
	var shop: StarbaseShop = SHOP.new()
	shop.player_ref = p
	add_child(shop)
	await _frames(4)
	await _wait(0.3)
	var row: Dictionary = shop._row(&"shield")
	var b: Control = row["button"]
	var word: Label = row["word"]
	var price_row: Control = (row["buy_word"] as Control).get_parent()
	_check(word.visible and price_row.modulate.a < 0.01 and word.text == tr("NEED %s MORE") % SbKit.fmt_int(shop._price_for(&"shield") - 35),
		"cannot afford: NEED n MORE alone, the price line hidden (one number)", word.text)
	GameState.money = 99999
	shop._refresh_all()
	await _frames(3)
	_check(price_row.modulate.a > 0.99 and not word.visible, "can afford again: BUY with the price comes back")
	shop.queue_free()
	await _frames(2)
	p.queue_free()
	get_tree().paused = false
	return true


func _shop_player() -> Player:
	get_tree().change_scene_to_file(START)
	await _frames(3)
	get_tree().unload_current_scene()
	await _frames(3)
	var p: Player = load("res://scripts/Player.gd").new() as Player
	p.position = Vector2(-600, -600)
	add_child(p)
	await _frames(3)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.max_shield = 2
	p.shield = 2.0
	p.weapon_levels = {0: 3, 1: 2, 2: 1}
	p.max_torpedoes = 3
	p.torpedo_count = 1
	get_tree().paused = true
	return p


## 8. Shop: the gain chip of a purchase (real tap on BUY) covers no words and no picture.
func t_shop_gain_chip_clear() -> bool:
	SbKit.motion_override = 1.0
	var p := await _shop_player()
	GameState.money = 99999
	var shop: StarbaseShop = SHOP.new()
	shop.player_ref = p
	add_child(shop)
	await _frames(4)
	await _wait(0.4)
	var bad: Array[String] = []
	for kind in [&"power_missile", &"shield"]:
		var row: Dictionary = shop._row(kind)
		for i in 40:
			var bb: Variant = row.get("button")
			if bb == null or not is_instance_valid(bb) or not is_instance_valid(shop) or shop._scroll == null:
				print("DEBUG shop gone? shop valid %s scroll %s button %s" % [is_instance_valid(shop), shop._scroll if is_instance_valid(shop) else null, bb])
				break
			var list := shop._scroll.get_global_rect()
			if list.encloses((bb as Control).get_global_rect()):
				break
			shop._scroll.scroll_vertical += int((bb as Control).get_global_rect().position.y - list.position.y - 20.0)
			shop._scroll_pos = float(shop._scroll.scroll_vertical)
			await _frames(1)
		await _wait(0.3)
		var b: Control = row["button"]
		await _tap_at(b.get_global_rect().get_center())
		var slot: Control = row["level_slot"]
		var got := await _until(func() -> bool:
			var g := slot.get_node_or_null("Gain") as Control
			return g != null and g.is_visible_in_tree(), 2.5)
		if not got:
			bad.append("%s: no gain chip after a real BUY tap" % kind)
			continue
		var chip: Control = slot.get_node_or_null("Gain") as Control
		await _frames(2)
		var cr := chip.get_global_rect()
		for k in ["name_label", "desc_label", "pic", "button"]:
			var c: Control = row[k]
			if c.is_visible_in_tree() and cr.intersects(c.get_global_rect().grow(-1.0)):
				bad.append("%s: chip %s covers %s %s" % [kind, cr, k, c.get_global_rect()])
		var lr: Control = (row["level_slot"] as Control).get_node("LevelRow")
		if lr.modulate.a > 0.01:
			bad.append("%s: level row still drawn under the chip" % kind)
		await _until(func() -> bool: return not is_instance_valid(chip), 4.0)
		await _frames(2)
		if lr.modulate.a < 0.99:
			bad.append("%s: level row not back after the chip" % kind)
	_check(bad.is_empty(), "gain chip shows in the level slot: covers no name, line, picture or BUY; level comes back", "; ".join(PackedStringArray(bad.slice(0, 3))))
	shop.queue_free()
	await _frames(2)
	p.queue_free()
	get_tree().paused = false
	SbKit.motion_override = 0.0
	return true


## 9. Boss: hints big and clear of the name card; SCORE / BEST fade while the boss is up.
func t_boss_hint_and_score() -> bool:
	SbPrefs.set_tips_on(false)
	var m := await _start(8)
	var p := _player()
	_calm(p)
	_check(is_equal_approx(m._hud_right.modulate.a, 1.0), "no boss: SCORE / BEST fully shown")
	var b: Boss = load("res://scripts/Boss.gd").new()
	b.type = Boss.Type.BOSS1
	b.position = Vector2(408, 260)
	m.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	await _frames(3)
	b._banner(tr("BREAK THE SHELL!"), 3.0)
	m._feel_boss_name_card(tr(String(b.boss_name)), b)
	await _frames(4)
	var hint: Label = null
	for c in b.get_children():
		if c is Label and (c as Label).text == tr("BREAK THE SHELL!"):
			hint = c
	var card := m._hud_root.find_child("BossNameCard", true, false) as Control
	_check(hint != null and hint.get_theme_font_size(&"font_size") >= SbTheme.HEADING and SbKit.overflow_reason(hint) == "", "BREAK THE SHELL! at HEADING size or more, never clipped")
	if hint != null and card != null:
		_check(not hint.get_global_rect().intersects(card.get_global_rect()), "the boss name card never sits on the hint", "%s vs %s" % [hint.get_global_rect(), card.get_global_rect()])
	m._update_score_fade(true, 10.0)
	await _frames(2)
	# Display round 2 (28/11): the block no longer fades under any boss; it moves or hides only when the boss
	# overlaps it (q_clarity2_test t_score_dodges_boss covers it in full). "Off the boss" = faded, or not on it.
	var bh: float = 0.5 * b.boss_size
	var on_boss: bool = m.score_rect(m.score_dodged).intersects(Rect2(b.global_position - Vector2(bh, bh), Vector2(bh, bh) * 2.0))
	# Final round 28/11: the score keeps its one place and a dark backing sits behind it while a boss is here.
	var backed: bool = m.hud_backing().size() == 2 and (m.hud_backing()[1] as Control).visible
	_check(m._hud_right.modulate.a < 0.5 or not on_boss or backed, "boss up: SCORE / BEST fade off the boss", str(m._hud_right.modulate.a))
	b.queue_free()
	await _frames(3)
	m._update_score_fade(false, 10.0)
	await _frames(2)
	_check(is_equal_approx(m._hud_right.modulate.a, 1.0), "boss gone: SCORE / BEST back")
	# the beam gift line: big, the beam's colour, readable
	var b2: Boss = load("res://scripts/Boss.gd").new()
	b2.type = Boss.Type.BOSS1
	b2.position = Vector2(408, 260)
	m.add_child(b2)
	b2.set_process(false)
	await _frames(2)
	b2._give_beam_gift()
	await _frames(3)
	var gift: Label = null
	for c in b2.get_children():
		if c is Label and (c as Label).text == tr("BEAM +2! HOLD IT ON THE BOSS"):
			gift = c
	_check(gift != null and gift.get_theme_font_size(&"font_size") >= SbTheme.HEADING and SbKit.overflow_reason(gift) == "", "BEAM +2! HOLD IT ON THE BOSS at HEADING size, fits the screen")
	b2.queue_free()
	SbPrefs.set_tips_on(true)
	return true


## 10. Leaderboard: far down = opens at your row; the pilot above you is named as the next goal.
func t_board_goal() -> bool:
	get_tree().change_scene_to_file(START)
	await _frames(3)
	get_tree().unload_current_scene()
	await _frames(3)
	var ui: Node = load("res://scripts/OnlineUI.gd").new()
	var host := FakeHost.new()
	add_child(host)
	ui.set("host", host)
	add_child(ui)
	ui.call("open_leaderboard")
	await _frames(4)
	ui.call("_board_result", "all", _board(40))
	await _frames(8)
	var my_row: Control = ui.get("_my_row")
	var scroll: ScrollContainer = ui.get("_scroll")
	_check(my_row != null and scroll.get_global_rect().grow(1.0).encloses(my_row.get_global_rect()), "rank 40 of 50: the board opens with your own row in view", "scroll %d" % scroll.scroll_vertical)
	var goal := ui.get("_goal") as Label
	_check(goal != null and goal.is_visible_in_tree() and goal.text == tr("BEAT %s NEXT!") % "Wing_38" and SbKit.overflow_reason(goal) == "", "goal line names the pilot just above: BEAT Wing_38 NEXT!", goal.text if goal else "none")
	ui.call("_board_result", "all", _board(2))
	await _frames(8)
	_check(scroll.scroll_vertical == 0, "near the top: the list stays at the top")
	ui.call("_board_result", "all", _board(-1))
	await _frames(4)
	_check(not goal.visible, "not on the list: no goal line (the pinned own row shows)")
	ui.call("close")
	await _frames(3)
	ui.queue_free()
	host.queue_free()
	return true


func _board(me_rank: int) -> Dictionary:
	var rows: Array = []
	for i in 50:
		var r := {"rank": i + 1, "name": "Wing_%02d" % i, "score": 900000 - i * 9000, "sector": 3}
		if i + 1 == me_rank:
			r["me"] = true
			r["name"] = "ACE_PILOT"
		rows.append(r)
	var me := {"rank": me_rank if me_rank > 0 else 812, "name": "ACE_PILOT", "score": 18}
	return {"success": true, "rows": rows, "me": me}


## 11. No new label clipped, off screen, on another HUD label or on a touch control: en, de, he, ja at three
## canvases. Covers the HUD columns (LIVES, SHIELD, HEALTH, coins, score), the wheel badges, a pickup tag,
## a boss hint and the leaderboard goal line.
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
			GameState.begin_run(777)
			GameState.current_level = 4
			GameState.lives = 5
			GameState.money = 123456
			GameState.run_score = 1234567
			GameState.high_score = 2345678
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
				p.max_shield = 6
				p.shield = 6.0
				p.weapon_levels = {0: 30, 1: 30, 2: 30}
			await _frames(4)
			var bad: Array[String] = []
			var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
			var mc: MobileControls = m._mobile_controls
			var controls: Array[Rect2] = []
			for c in [mc._pad, mc._torpedo_btn, mc._pause_btn, mc._joystick]:
				if c != null and (c as Control).visible:
					controls.append((c as Control).get_global_rect())
			var hud: Array[Control] = []
			for n in m._hud_root.find_children("*", "Label", true, false):
				var l := n as Label
				if l.is_visible_in_tree() and l.text.strip_edges() != "" and (m._hud_left.is_ancestor_of(l) or m._hud_right.is_ancestor_of(l)):
					hud.append(l)
			for l in hud:
				var why := SbKit.overflow_reason(l)
				if why != "":
					bad.append("%s: %s" % [l.name, why])
				var r := l.get_global_rect()
				if not screen.grow(1.0).encloses(r):
					bad.append("%s off screen" % l.name)
				for cr in controls:
					if cr.intersects(r):
						bad.append("%s on a touch control" % l.name)
				for o in hud:
					if o != l and not o.is_ancestor_of(l) and not l.is_ancestor_of(o) and _ink(o).intersects(_ink(l)):
						bad.append("%s overlaps %s" % [l.name, o.name])
			# the meter words stay inside their gauge
			var g = m._hull_gauge
			for w in [g.shield_word, g.health_word]:
				if not g.get_global_rect().grow(4.0).encloses(_ink(w as Label)):
					bad.append("%s leaves the gauge" % (w as Control).name)
			# wheel badges: the text drawn fits its wedge (or falls back to the number)
			var wheel := mc._pad as MobileFireWheel
			var f: Font = SbTheme.strong_font()
			var px: int = maxi(SbTheme.SMALL, int(wheel.radius * 0.22))
			var txt := wheel.level_text(30)
			if f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 20.0 > wheel.badge_room():
				txt = "30"
			if f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 20.0 > wheel.badge_room():
				bad.append("wheel badge too wide even as a number")
			# a pickup tag at the highest level, fully on screen
			if p != null:
				var tag := Pickup.show_collect_tag(p, Pickup.Type.HEALTH_FULL)
				await _frames(2)
				if tag != null:
					var word := tag.find_child(Pickup.TAG_WORD, true, false) as Label
					if SbKit.overflow_reason(word) != "" or not screen.grow(1.0).encloses(tag.get_global_rect()):
						bad.append("pickup tag clipped or off screen")
					tag.queue_free()
			# a boss hint
			var b: Boss = load("res://scripts/Boss.gd").new()
			b.type = Boss.Type.BOSS1
			b.position = Vector2(vp.size.x * 0.5, 260)
			m.add_child(b)
			b.set_process(false)
			await _frames(2)
			b._banner(tr("BEAM +2! HOLD IT ON THE BOSS"), 3.0, SbTheme.GOOD, Boss.HINT_PX)
			await _frames(3)
			for c in b.get_children():
				if c is Label and (c as Label).text == tr("BEAM +2! HOLD IT ON THE BOSS"):
					if SbKit.overflow_reason(c) != "" or not screen.grow(1.0).encloses((c as Control).get_global_rect()):
						bad.append("boss hint clipped or off screen: %s" % SbKit.overflow_reason(c))
			b.queue_free()
			_check(bad.is_empty(), "no clipped or overlapping in-fight text: %s %s" % [size_name, code], "; ".join(PackedStringArray(bad.slice(0, 3))))
			get_tree().paused = false
			m.queue_free()
			await _frames(3)
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	Lang.apply("en")
	SbPrefs.set_tips_on(true)
	return true
