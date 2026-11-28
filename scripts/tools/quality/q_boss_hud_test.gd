extends Node
## Boss HUD mode test (scenes/tools/QBossHudTest.tscn, 28/11/2026). Owner, TestFlight 43: "the bosses are hidden
## behind the top info / bars". While a boss is on screen the top HUD steps out of its way (display only).
##  1. Coverage: each of the 8 bosses and a mini-boss, at the left drift end, the centre and the right drift end
##     (at the top of its bob), at 750x1334, 1290x2796, 2048x2732 canvases, in en and he: the share of the
##     boss sprite's visible rect under any lasting HUD element is at most MAX_COVER. The boss's parts (weak
##     points, plates) and the finale's live locks are never under a HUD element. Prints every number.
##  2. The compact lives / shield / health show the right values and follow a lost life and a hit; the low
##     hull warning still shows; the HUD returns to normal when the boss is gone.
##  3. A seeded boss fight (QBossSeq recorder, run twice as its own process) is the same line for line with
##     boss mode on and off (boss HP timeline, drops, score, GameRng).
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QBossHudTest.tscn [-- --only=t_a,t_b] [-- --baseline]

const MAIN := "res://scenes/main/Main.tscn"
const MAIN_SCRIPT := preload("res://scripts/Main.gd")
const STATE := preload("res://scripts/tools/BossTestState.gd")
const MAX_COVER: float = 0.03
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const LANGS: Array[String] = ["en", "he"]
const TESTS: Array[String] = ["t_coverage", "t_values", "t_seeded_same"]

var runner := false
var passed := 0
var failed := 0
var _only: PackedStringArray = []
var _baseline := false
var _state = null
var _used_cache: Dictionary = {}


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QBossHudTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
		elif a == "--baseline":
			_baseline = true
	_state = STATE.new()
	_state.capture()
	SaveSystem.begin_coop_hold()
	SbKit.motion_override = 0.0
	Online.name_asked = true
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	for t in TESTS:
		if not _only.is_empty() and not _only.has(t):
			continue
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	get_tree().unload_current_scene()
	await _frames(3)
	SaveSystem.end_coop_hold()
	_state.restore()
	print("QBossHudTest: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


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


func _setup_run(level: int) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
	SbPrefs.set_tips_on(false)
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = 3
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false


func _force_touch(m: Node) -> void:
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()


func _calm(m: Node) -> Node2D:
	var p: Node2D = null
	for c in m.get_children():
		if c is Player:
			p = c
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
	return p


func _boss(m: Node, type: int, mini_b: bool) -> Boss:
	var b := Boss.new()
	b.type = type
	b.mini = mini_b
	b.position = Vector2(400, -300)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	return b


## The opaque part of the boss sprite, canvas coordinates (falls back to the boss_size box).
func _sprite_rect(b: Boss) -> Rect2:
	var s: Sprite2D = b._sprite
	if s == null or s.texture == null:
		var h: float = b.boss_size * 0.5
		return Rect2(b.get_global_transform_with_canvas().origin - Vector2(h, h), Vector2(h, h) * 2.0)
	var key: String = s.texture.resource_path
	if not _used_cache.has(key):
		var img: Image = s.texture.get_image()
		if img != null and img.is_compressed():
			img = img.duplicate()
			img.decompress()
		_used_cache[key] = img.get_used_rect() if img != null else Rect2i(Vector2i.ZERO, Vector2i(s.texture.get_size()))
	var ur: Rect2i = _used_cache[key]
	var ts: Vector2 = s.texture.get_size()
	var xf: Transform2D = s.get_global_transform_with_canvas()
	var a: Vector2 = xf * (Vector2(ur.position) - ts * 0.5)
	var c: Vector2 = xf * (Vector2(ur.end) - ts * 0.5)
	return Rect2(Vector2(minf(a.x, c.x), minf(a.y, c.y)), (c - a).abs())


func _coverage(sprite: Rect2, hud: Array[Rect2]) -> float:
	var step: float = 4.0
	var total := 0
	var hit := 0
	var y: float = sprite.position.y + step * 0.5
	while y < sprite.end.y:
		var x: float = sprite.position.x + step * 0.5
		while x < sprite.end.x:
			total += 1
			var pnt := Vector2(x, y)
			for r in hud:
				if r.has_point(pnt):
					hit += 1
					break
			x += step
		y += step
	return float(hit) / float(maxi(1, total))


func _part_rects(b: Boss) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in b._parts:
		if is_instance_valid(p) and p.is_inside_tree() and bool(p.get("alive")):
			var xf: Transform2D = (p as Node2D).get_global_transform_with_canvas()
			var h: Vector2 = (p.hit_half as Vector2) * absf(xf.get_scale().x)
			out.append(Rect2(xf.origin - h, h * 2.0))
	for r in b.live_lock_canvas_rects():
		out.append(r)
	return out


# ---------------------------------------------------------------- 1. coverage

func t_coverage() -> bool:
	var cases: Array = []
	for t in Boss.Type.values():
		cases.append([t, false])
	cases.append([Boss.Type.BOSS1, true])
	var worst := {}
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		for code in LANGS:
			Lang.apply(code)
			_setup_run(1)
			var m: Node = load(MAIN).instantiate()
			vp.add_child(m)
			await _frames(4)
			_force_touch(m)
			if m._spawner != null:
				m._spawner.set_process(false)
			_calm(m)
			await _frames(3)
			for cs in cases:
				var b := _boss(m, cs[0], cs[1])
				await _frames(2)
				b.set_process(false)
				b.set_physics_process(false)
				var vw: float = float(vp.size.x)
				var margin: float = b.boss_size * 0.5 + 20.0
				var label: String = ("MINI " if cs[1] else "") + String(Boss.Type.keys()[cs[0]])
				for spot in [["left", margin], ["centre", vw * 0.5], ["right", vw - margin]]:
					b.position = Vector2(spot[1], b._target_y - 18.0)
					await _frames(3)
					var hud: Array[Rect2] = m.hud_element_rects()
					var cov: float = _coverage(_sprite_rect(b), hud)
					var key: String = "%s %s %s %s" % [label, size_name, code, spot[0]]
					print("COVER %s %.1f%% sprite %s" % [key, cov * 100.0, _sprite_rect(b)])
					var wkey: String = label
					if not worst.has(wkey) or cov > float(worst[wkey][0]):
						worst[wkey] = [cov, "%s %s %s" % [size_name, code, spot[0]]]
					var under: Array[String] = []
					for pr in _part_rects(b):
						for hr in hud:
							if pr.intersects(hr):
								under.append(str(pr))
								break
					if not _baseline:
						_check(cov <= MAX_COVER and under.is_empty(), "%s: boss under HUD %.1f%% (max %.0f%%), parts and locks clear" % [key, cov * 100.0, MAX_COVER * 100.0], str(under))
				b.queue_free()
				await _frames(3)
			# the boss is gone: the HUD is back to normal
			await _frames(4)
			if not _baseline:
				var normal: bool = not bool(m.get("boss_mode")) and m._hud_left.is_visible_in_tree() and m._hud_left.modulate.a > 0.99
				_check(normal, "%s %s: no boss, the normal HUD is back" % [size_name, code])
			m.queue_free()
			await _frames(3)
		vp.queue_free()
		await _frames(2)
	for k in worst:
		print("WORST %s %.1f%% (%s)" % [k, float(worst[k][0]) * 100.0, worst[k][1]])
	SbKit.fake_insets = null
	Lang.apply("en")
	return true


# ---------------------------------------------------------------- 2. values

func t_values() -> bool:
	_setup_run(4)
	get_tree().change_scene_to_file(MAIN)
	await _until(func() -> bool: return get_tree().current_scene != null and "_hud_root" in get_tree().current_scene, 5.0)
	await _frames(3)
	var m: Node = get_tree().current_scene
	_force_touch(m)
	if m._spawner != null:
		m._spawner.set_process(false)
	var p := _calm(m)
	await _frames(2)
	var b := _boss(m, Boss.Type.BOSS2, false)
	await _frames(4)
	var cmp: Control = m.get("_hud_compact")
	_check(bool(m.get("boss_mode")) and cmp != null and cmp.is_visible_in_tree() and not m._hud_left.is_visible_in_tree(), "a boss is here: boss mode, the compact column shows, the wide one goes")
	if cmp == null:
		return true
	_check(cmp.size.x <= 96.0 + 0.5, "the compact column is at most 96 wide (%.0f)" % cmp.size.x)
	_check(not m._money_counter.is_visible_in_tree() and not m._score_label.is_visible_in_tree(), "coins and score step away during the boss")
	_check(int(m.compact_lives()) == GameState.lives, "compact lives = %d" % GameState.lives)
	GameState.lives -= 1
	m._refresh_hud()
	await _frames(2)
	_check(int(m.compact_lives()) == GameState.lives, "a life lost: compact lives = %d" % GameState.lives, str(m.compact_lives()))
	var hp0: int = int(p.hp)
	p.hp = int(p.max_hp * 0.55)
	p.max_shield = 3
	p.shield = 2.0
	await _frames(1)
	var v: Dictionary = m.compact_values()
	_check(absf(float(v.hp) - 0.55) < 0.02 and absf(float(v.shield) - float(p.shield)) < 0.05 and float(v.shield) > 1.5, "a hit: compact health %.2f and shield %.1f follow (ship %.1f)" % [float(v.hp), float(v.shield), float(p.shield)])
	p.hp = int(p.max_hp * 0.2)
	await _frames(3)
	_check(bool(m.compact_values().low) and m._vignette.is_low(), "low hull: the compact health bar warns, the edge glow too")
	p.hp = hp0
	b.queue_free()
	await _frames(4)
	_check(not bool(m.get("boss_mode")) and m._hud_left.is_visible_in_tree() and m._hud_left.modulate.a > 0.99 and not cmp.is_visible_in_tree()
		and m._money_counter.is_visible_in_tree() and m._score_label.is_visible_in_tree(), "boss gone: the normal HUD with coins and score is back")
	return true


# ---------------------------------------------------------------- 3. seeded fight on and off

func _seq(on: bool) -> PackedStringArray:
	var out_path: String = ProjectSettings.globalize_path("user://q_boss_hud_seq_%s.txt" % ("on" if on else "off"))
	var args := PackedStringArray(["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
		"res://scenes/tools/quality/QBossHudSeq.tscn", "--", "--boss_seq_out=" + out_path, "--boss_hud=" + ("on" if on else "off")])
	var log: Array = []
	OS.execute(OS.get_executable_path(), args, log, true)
	var keep := PackedStringArray()
	if FileAccess.file_exists(out_path):
		for line in FileAccess.get_file_as_string(out_path).split("\n"):
			if line != "" and not line.begins_with("~"):
				keep.append(line)
		DirAccess.remove_absolute(out_path)
	return keep


func t_seeded_same() -> bool:
	var on := _seq(true)
	var off := _seq(false)
	var first := -1
	for i in mini(on.size(), off.size()):
		if on[i] != off[i]:
			first = i
			break
	_check(on.size() > 20 and on.size() == off.size() and first < 0, "seeded boss fight: the same boss HP timeline, drops, score and GameRng with boss mode on and off (%d lines)" % on.size(),
		"first diff %d: %s / %s" % [first, on[first] if first >= 0 else "", off[first] if first >= 0 else ""])
	return true
