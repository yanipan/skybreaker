extends Node
## Finale locks (28/11): THE SKYBREAKER's four gold locks shield the giant (Tortoise rule).
## Modes (user args after --):
##   --baseline      print the fight numbers for the FINAL boss (works on HEAD) and exit 0
##   --record=PATH   write other bosses' HP / parts / pattern signatures (run on HEAD) and exit 0
##   --view=small|tall  (windowed) frames of the fight into docs/quality/after/locks/<size>/
##   (none)          the full check list; final line "N passed, M failed", exit code = failures
## Run: HOME=<private> godot --headless --path . res://scenes/tools/FinaleLocksTest.tscn [-- --baseline]

var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
const HEAD_FILE := "res://docs/quality/after/locks/head_bosses.txt"
const DT: float = 1.0 / 60.0
const Main_FINALE_HOLD: float = 2.8   ## Main.FINALE_HOLD_SECS

var passed: int = 0
var failed: int = 0
var _host: Node2D = null
var _bullets: Array = []
var _cur_boss = null   ## untyped: the HEAD copy used for negative records is not a Boss
var _markers: int = 0


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", label, "" if detail == "" else "  (" + detail + ")"])


var runner: bool = false


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	# the save check changes the scene: run from a node under the root
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "FinaleLocksRunner"
	get_tree().root.add_child.call_deferred(r)


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


func _run() -> void:
	_test_state.capture()
	GameState.sector_deaths = 0
	GameState.coop_players = 1
	var a := _args()
	if a.has("baseline"):
		for build in ["phaser", "beam"]:
			for coop in [1, 2]:
				for mode in ["locks", "core"]:
					var r: Dictionary = await _sim(coop, mode, 0, build)
					print("SIM build=%s coop=%d mode=%s %s" % [build, coop, mode, _fmt(r)])
		var rm: Dictionary = await _sim(1, "locks", 2, "phaser")
		print("SIM build=phaser coop=1 mode=locks deaths=2 %s" % _fmt(rm))
		_finish(0)
		return
	if a.has("view"):
		await _view(String(a["view"]))
		_finish(0)
		return
	if a.has("record_neg"):
		# run once with scripts/tools/_head_boss_tmp.gd = HEAD's Boss.gd minus its class_name line (then deleted)
		var lines_n: PackedStringArray = await _record_bosses(NEG, load("res://scripts/tools/_head_boss_tmp.gd"))
		var fn := FileAccess.open(String(a["record_neg"]), FileAccess.WRITE)
		fn.store_string("\n".join(lines_n) + "\n")
		fn.close()
		print("recorded %d negative lines" % lines_n.size())
		_finish(0)
		return
	if a.has("record"):
		var lines: PackedStringArray = await _record_bosses()
		var f := FileAccess.open(String(a["record"]), FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
		f.close()
		print("recorded %d lines" % lines.size())
		_finish(0)
		return
	await _all_checks()
	print("%d passed, %d failed" % [passed, failed])
	_finish(failed)


func _finish(code: int) -> void:
	if _host != null and is_instance_valid(_host):
		_host.free()
	# a Main left running (save resume, ending, frames) saves on its way out: take it down BEFORE the restore
	var cs: Node = get_tree().current_scene
	if cs != null and cs != self and "_hud_root" in cs:
		get_tree().paused = false
		get_tree().current_scene = null
		cs.free()
	# Stop the resumed Main before restoring prefs; its guides can write on later frames.
	get_tree().unload_current_scene()
	_test_state.restore()
	get_tree().quit(code)


# ------------------------------------------------------------------ simulation

func _fresh_host() -> Node2D:
	if _host != null and is_instance_valid(_host):
		_host.free()
	_host = Node2D.new()
	_host.name = "LocksHost"
	# stepped by hand: nothing in here moves unless the test calls it
	_host.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_host)
	_bullets.clear()
	_markers = 0
	_host.child_entered_tree.connect(_on_host_child)
	return _host


func _on_host_child(n: Node) -> void:
	if n is EnemyBullet and n.from_boss:
		var ph: int = -1
		if _cur_boss != null and is_instance_valid(_cur_boss):
			ph = _cur_boss._phase
		var ld: float = INF
		if _cur_boss != null and is_instance_valid(_cur_boss):
			for p in _parts_of(_cur_boss):
				if is_instance_valid(p):
					ld = minf(ld, n.position.distance_to(p.global_position))
		_bullets.append({"ph": ph, "st": n.style, "p": n.position, "d": n.direction, "dm": n.damage, "hm": n.homing_turn_rate, "ld": ld})
		n.queue_free.call_deferred()
	elif n is EscortMarker or n is EnemyBeam:
		if n is EscortMarker:
			_markers += 1
		n.queue_free.call_deferred()


## The reference build: phaser at power level 25, every bullet of every volley landing (7 bullets carrying the
## damage of the old 8, `Player.phaser_damage_mul`), fully charged. Returns [hits per second, damage per hit].
func _ref_build(build: String = "phaser") -> Array:
	if build == "beam":
		# one centre beam at L25 (Player._update_beams: 32.3 + L * 5.32 dps), ticks every Beam.damage_tick
		return [1.0 / 0.10, (32.3 + 25.0 * 5.32) * 0.10]
	var p: Player = load("res://scripts/Player.gd").new()
	p.position = Vector2(-5000, -5000)
	_host.add_child(p)
	p.power_level = 25
	var tier: Dictionary = p._bullet_tier_for_level(25)
	var dmg: float = float(tier["damage"]) * p.phaser_damage_mul()
	var rate: float = p.fast_fire_rate + 24.0 * p.fire_rate_bonus_per_level
	var n: int = mini(Player.legacy_phaser_volley(25), Player.PHASER_MAX_BULLETS)
	p.free()
	return [rate * float(n), dmg]


func _new_boss(type: int, lvl: int, mini_b: bool = false, hp_scale: float = 1.0) -> Boss:
	GameState.current_level = lvl
	var b := Boss.new()
	b.type = type
	b.mini = mini_b
	b.hp_scale = hp_scale
	b.position = Vector2(408, 199.0)
	_host.add_child(b)
	_cur_boss = b
	return b


func _parts_of(b) -> Array:
	return b._parts if "_parts" in b else []


## Step the boss (and its parts) by hand.
func _step(b, dt: float) -> void:
	b._process(dt)
	for p in _parts_of(b):
		if is_instance_valid(p):
			p._process(dt)


## Lock aimer: the live lock nearest the ship's guns (lower locks first, the way bullets coming up meet them).
func _aim_lock(b: Boss) -> Node:
	var best: Node = null
	for p in _parts_of(b):
		if is_instance_valid(p) and p.alive and p.shields_core:
			if best == null or p.position.y > best.position.y + 1.0 or (absf(p.position.y - best.position.y) <= 1.0 and p.position.x < best.position.x):
				best = p
	return best


## One fight at sector 24 with the reference build. mode "locks" aims at the locks while any stands,
## "core" shoots only the giant's middle. Returns time to kill, total HP, bullets per phase.
func _sim(coop: int, mode: String, deaths: int = 0, build: String = "phaser", cap_s: float = 1200.0) -> Dictionary:
	_fresh_host()
	GameState.coop_players = coop
	GameState.sector_deaths = deaths
	var rb: Array = _ref_build(build)
	var b := _new_boss(Boss.Type.FINAL, 24)
	await get_tree().process_frame
	var total: int = b.max_hp
	if not _parts_of(b).is_empty():
		total = 0   # the finale: the locks are the whole fight (the giant's token 1 is never hit)
	for p in _parts_of(b):
		total += p.max_hp
	var t: float = 0.0
	var acc: float = 0.0
	var dmg_acc: float = 0.0
	var phase_t := [0.0, 0.0, 0.0]
	var never_stuck: bool = true
	var free_at: float = -1.0
	var phase_at := [-1.0, -1.0, -1.0]
	while is_instance_valid(b) and b.hp > 0 and t < cap_s:
		_step(b, DT)
		if not is_instance_valid(b):
			break
		var ph: int = b._phase
		phase_t[ph] += DT
		if phase_at[ph] < 0.0:
			phase_at[ph] = t
		if free_at < 0.0 and "giant_free" in b and b.giant_free:
			free_at = t
		# something can always take damage: an open core or a standing lock
		var hittable: bool = not b.core_shielded() or _aim_lock(b) != null
		never_stuck = never_stuck and hittable
		if b._entry_done:
			acc += float(rb[0]) * DT
			while acc >= 1.0 and is_instance_valid(b) and b.hp > 0:
				acc -= 1.0
				dmg_acc += float(rb[1])
				var d: int = int(floor(dmg_acc))
				dmg_acc -= float(d)
				var tgt: Node = _aim_lock(b) if mode == "locks" else null
				if tgt != null:
					tgt.take_damage(d)
				else:
					b.take_damage(d)
				if free_at < 0.0 and is_instance_valid(b) and "giant_free" in b and b.giant_free:
					free_at = t
		t += DT
	var killed: bool = not is_instance_valid(b) or b.hp <= 0
	var counts := [0, 0, 0]
	var homing: int = 0
	for x in _bullets:
		if int(x.ph) >= 0:
			counts[int(x.ph)] += 1
		if float(x.hm) > 0.0:
			homing += 1
	await get_tree().process_frame
	_cur_boss = null
	GameState.coop_players = 1
	GameState.sector_deaths = 0
	return {"ttk": t, "killed": killed, "total": total, "counts": counts, "phase_t": phase_t, "phase_at": phase_at,
		"bullets": _bullets.size(), "homing": homing, "stuck_free": never_stuck, "free_at": free_at, "ref": rb,
		"markers": _markers}


func _rate(r: Dictionary, ph: int) -> float:
	var s: float = float(r.phase_t[ph])
	return float(r.counts[ph]) / s if s > 0.5 else 0.0


func _fmt(r: Dictionary) -> String:
	return "ttk=%.2fs killed=%s totalHP=%d bullets=%d homing=%d rate/s p0=%.2f p1=%.2f p2=%.2f secs p0=%.1f p1=%.1f p2=%.1f phase_at=%s free_at=%.2f ref=%.1f hits/s x %.2f dmg" % [
		r.ttk, str(r.killed), r.total, r.bullets, r.homing, _rate(r, 0), _rate(r, 1), _rate(r, 2),
		r.phase_t[0], r.phase_t[1], r.phase_t[2], str(r.phase_at), r.free_at, r.ref[0], r.ref[1]]


# ------------------------------------------------------------------ other bosses, recorded from HEAD

## FINAL outside the finale encounter (scope guard): must behave exactly as at HEAD.
const NEG := [[Boss.Type.FINAL, 24, true, 0.5], [Boss.Type.FINAL, 23, false, 1.0], [Boss.Type.FINAL, 12, false, 1.0]]
const HEAD_NEG_FILE := "res://docs/quality/after/locks/head_final_negative.txt"
const OTHER := [[Boss.Type.BOSS1, 4, false, 1.0], [Boss.Type.BOSS2, 8, false, 1.0], [Boss.Type.BOSS3, 12, false, 1.0],
	[Boss.Type.BOSS4, 16, false, 1.0], [Boss.Type.BOSS5, 19, false, 1.0], [Boss.Type.ARCHON, 22, false, 1.0],
	[Boss.Type.HERALD, 24, false, 0.75], [Boss.Type.HERALD, 24, false, 1.0],
	[Boss.Type.BOSS1, 6, true, 0.5], [Boss.Type.BOSS2, 10, true, 0.5], [Boss.Type.BOSS3, 14, true, 0.5],
	[Boss.Type.BOSS4, 17, true, 0.5], [Boss.Type.BOSS5, 21, true, 0.5], [Boss.Type.ARCHON, 23, true, 0.5]]


## One line per boss: HP, armour, box, parts, and a hash of every shot over three 10 s windows (full, 50%, 20% hp).
func _record_bosses(specs: Array = OTHER, scr: Script = null) -> PackedStringArray:
	var out := PackedStringArray()
	for spec in specs:
		for coop in [1, 2]:
			for deaths in [0, 2]:
				_fresh_host()
				GameState.coop_players = coop
				GameState.sector_deaths = deaths
				seed(4242)
				GameState.current_level = int(spec[1])
				var b = scr.new() if scr != null else Boss.new()
				b.type = int(spec[0])
				b.mini = bool(spec[2])
				b.hp_scale = float(spec[3])
				b.position = Vector2(408, 199.0)
				_host.add_child(b)
				_cur_boss = b
				await get_tree().process_frame
				var parts: PackedStringArray = []
				for p in _parts_of(b):
					parts.append("%s:%d:%d:%s:%s:%s:%.2f" % [p.part_id, p.max_hp, p.armor, str(p.position), str(p.hit_half), p.pattern, p.fire_cd])
				var head: String = "type=%d lvl=%d mini=%s hs=%.2f coop=%d deaths=%d max_hp=%d armor=%d half=%s size=%.1f reward=%d cd=%.2f parts=[%s]" % [
					spec[0], spec[1], str(spec[2]), spec[3], coop, deaths, b.max_hp, b.armor, str(b.hit_half), b.boss_size, b.reward, b.fire_cd_mul, ",".join(parts)]
				var sig: PackedStringArray = []
				for frac in [1.0, 0.5, 0.2]:
					b.hp = maxi(1, int(round(float(b.max_hp) * frac)))
					for i in 600:
						_step(b, DT)
				for x in _bullets:
					sig.append("%d|%d|%.0f,%.0f|%.2f,%.2f|%d|%.1f" % [x.ph, x.st, x.p.x, x.p.y, x.d.x, x.d.y, x.dm, x.hm])
				out.append("%s shots=%d sig=%d" % [head, _bullets.size(), hash("\n".join(sig))])
				_cur_boss = null
	GameState.coop_players = 1
	GameState.sector_deaths = 0
	return out




# ------------------------------------------------------------------ checks

const BASELINE_FILE := "res://docs/quality/after/locks/baseline_head.txt"


## Baseline rows recorded from HEAD (before the locks): key "build coop mode deaths" -> {ttk, total, p0, p1, p2, bullets}.
func _baseline() -> Dictionary:
	var out := {}
	var f := FileAccess.open(BASELINE_FILE, FileAccess.READ)
	if f == null:
		return out
	var re := RegEx.create_from_string("build=(\\w+) coop=(\\d) mode=(\\w+)(?: deaths=(\\d))? ttk=([\\d.]+)s killed=\\w+ totalHP=(\\d+) bullets=(\\d+) homing=\\d+ rate/s p0=([\\d.]+) p1=([\\d.]+) p2=([\\d.]+)")
	while not f.eof_reached():
		var m := re.search(f.get_line())
		if m == null:
			continue
		var d: String = m.get_string(4) if m.get_string(4) != "" else "0"
		out["%s %s %s %s" % [m.get_string(1), m.get_string(2), m.get_string(3), d]] = {"ttk": m.get_string(5).to_float(),
			"total": m.get_string(6).to_int(), "bullets": m.get_string(7).to_int(),
			"p": [m.get_string(8).to_float(), m.get_string(9).to_float(), m.get_string(10).to_float()]}
	return out


func _labels(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for c in n.get_children():
		if c is Label:
			out.append((c as Label).text)
	return out


func _style_count(style: int, homing: bool = false) -> int:
	var k: int = 0
	for x in _bullets:
		if int(x.st) == style and (float(x.hm) > 0.0) == homing:
			k += 1
	return k


func _all_checks() -> void:
	var base: Dictionary = _baseline()
	_check(base.size() >= 9, "baseline from HEAD loaded (%d rows)" % base.size())
	await _t_build()
	await _t_shield_every_weapon()
	await _t_weapons_per_lock()
	await _t_free()
	await _t_sims(base)
	await _t_others()
	await _t_scope()
	await _t_removed_lock()
	await _t_real_paths()
	await _t_comm_card()
	await _t_net()
	await _t_parked_save()


func _t_build() -> void:
	_fresh_host()
	var b := _new_boss(Boss.Type.FINAL, 24)
	await get_tree().process_frame
	var locks: Array = []
	for p in b._parts:
		if p.shields_core:
			locks.append(p)
	_check(locks.size() == 4 and b._parts.size() == 4, "four gold locks, all shield the giant")
	var s: float = b.boss_size / 1024.0
	var painted := {&"lock_ul": Vector2(370, 370), &"lock_ur": Vector2(654, 370), &"lock_ll": Vector2(360, 510), &"lock_lr": Vector2(664, 510)}
	var on_paint: bool = true
	var big: bool = true
	var tort := Vector2(38, 34)   # Tortoise plate half at size 360 (same on screen: the Tortoise's scale is 1)
	for p in locks:
		var want: Vector2 = (painted[p.part_id] - Vector2(512, 512)) * s
		on_paint = on_paint and p.position.distance_to(want) < 1.0
		big = big and p.hit_half.x >= tort.x and p.hit_half.y >= tort.y
	_check(on_paint, "each lock sits on its painted lock (art pass centres)")
	_check(big, "lock boxes not smaller than a Tortoise plate (%s >= %s)" % [str(locks[0].hit_half), str(tort)])
	var worst: float = 0.0
	for i in locks.size():
		for j in range(i + 1, locks.size()):
			var ra := Rect2(locks[i].position - locks[i].hit_half, locks[i].hit_half * 2.0)
			var rb := Rect2(locks[j].position - locks[j].hit_half, locks[j].hit_half * 2.0)
			var ov: Rect2 = ra.intersection(rb)
			worst = maxf(worst, ov.get_area() / ra.get_area())
	_check(worst < 0.05, "lock boxes overlap at most a sliver (worst %.1f%% of a box)" % (worst * 100.0))
	var tex_ok: bool = true
	for p in locks:
		tex_ok = tex_ok and p.sprite_tex != null and p.sprite_damaged_tex != null and p.sprite_broken_tex != null and p.look_side > 40.0
	_check(tex_ok, "lock art loaded (lock, cracked, broken) and drawn at the painted size")
	_check(b.core_shielded() and b.hit_half == Vector2(204, 180), "giant shielded; its own box unchanged (408 x 360)")
	# first second: brackets + ring come from BossPart._draw for shields_core parts; the hint and the bar label
	b.position.y = b._target_y + 5.0
	_step(b, DT)
	var hint: bool = _labels(b).has(tr("SHOOT THE GOLD LOCKS!"))
	_check(hint, "arrival hint SHOOT THE GOLD LOCKS!", str(_labels(b)))
	for i in 120:
		_step(b, DT)
	_check(b._hp_label != null and b._hp_label.text.contains("LOCKS 4"), "bar label counts the locks", b._hp_label.text if b._hp_label else "")
	_check(not _labels(b).has(tr("BREAK THE SHELL!")), "no Tortoise hint on the finale")
	_cur_boss = null


## Fresh sector-24 finale, arrived, firing off.
func _arrived_final() -> Boss:
	_fresh_host()
	var b := _new_boss(Boss.Type.FINAL, 24)
	b.position.y = b._target_y + 5.0
	_step(b, DT)
	b._fire_timer = 999.0
	return b


func _lock_hp_sum(b: Boss) -> int:
	var t: int = 0
	for p in b._parts:
		t += maxi(0, p.hp)
	return t


func _t_shield_every_weapon() -> void:
	var b := await _arrived_final()
	await get_tree().process_frame
	var core0: int = b.hp
	# phaser bullet (Bullet calls take_damage on what it hits)
	var l0: int = _lock_hp_sum(b)
	b._hit_flash = 0.0
	b.take_damage(40)
	_check(b.hp == core0 and _lock_hp_sum(b) == l0 - 32, "phaser hit on the giant: core 0, the weakest lock takes it after armour")
	_check(b._hit_flash == 0.0 and b._shield_ping > 0.0, "the body does not flash hurt, the shield shows")
	var ll: BossPart = b.final_lock(&"lock_ll")
	var h0: int = ll.hp
	ll.take_damage(40)
	_check(ll.hp == h0 - 32 and b.hp == core0, "phaser hit on a lock: lock -32 (armour 8, same as the giant), core 0")
	# homing missile: never picks the shielded core, and an impact on either still spares the core
	var m: Missile = load("res://scripts/Missile.gd").new()
	m.damage = 30
	m.position = b.global_position + Vector2(0, 400)
	_host.add_child(m)
	var tgt: Node = m._find_target()
	_check(tgt != b and tgt is BossPart and tgt.shields_core, "missile locks onto a gold lock, not the giant", str(tgt))
	l0 = _lock_hp_sum(b)
	m._on_area_entered(b)
	_check(b.hp == core0 and _lock_hp_sum(b) < l0, "missile on the giant: core 0, a lock takes it")
	var m2: Missile = load("res://scripts/Missile.gd").new()
	m2.damage = 30
	m2.position = ll.global_position
	_host.add_child(m2)
	h0 = ll.hp
	m2._on_area_entered(ll)
	_check(ll.hp < h0 and b.hp == core0, "missile on a lock damages it")
	# beam through the giant's middle, then through the left lock column
	var bm: Beam = load("res://scripts/Beam.gd").new()
	bm.position = Vector2(b.global_position.x, b.global_position.y + 500)
	_host.add_child(bm)
	bm.active = true
	bm.dps = 165.3
	l0 = _lock_hp_sum(b)
	for i in 20:
		bm._process(0.05)
	_check(b.hp == core0 and _lock_hp_sum(b) < l0, "beam on the giant: core 0, the locks take it (%d)" % (l0 - _lock_hp_sum(b)))
	bm.position.x = b.global_position.x + ll.position.x
	h0 = ll.hp
	for i in 20:
		bm._process(0.05)
	_check(ll.hp < h0 and b.hp == core0, "beam on the lower-left lock damages it (%d)" % (h0 - ll.hp))
	bm.free()
	# torpedo over the giant
	var tp: Torpedo = load("res://scripts/Torpedo.gd").new()
	tp.position = b.global_position + Vector2(0, 60)
	tp.splash_damage = 120
	_host.add_child(tp)
	var each: Array = []
	for p in b._parts:
		each.append(p.hp)
	tp._detonate()
	var all_hit: bool = true
	for i in b._parts.size():
		all_hit = all_hit and b._parts[i].hp < int(each[i])
	_check(b.hp == core0 and all_hit, "torpedo over the giant: core 0, every lock in the blast hit")
	_cur_boss = null
	await _t_torpedo_numbers()


## Max warhead (tier 3, 300 splash, 150 to a boss): HEAD hit only the giant (150 - armour 8 = 142).
func _torpedo_at(at: Vector2, tier: int, dmg: int) -> void:
	var tp: Torpedo = load("res://scripts/Torpedo.gd").new()
	tp.position = at
	tp.tier = tier
	tp.splash_damage = dmg
	_host.add_child(tp)
	tp._detonate()


func _t_torpedo_numbers() -> void:
	var b := await _arrived_final()
	await get_tree().process_frame
	var old_one: int = 300 / 2 - b.armor   # HEAD: the blast's boss share on the giant alone, after armour
	var tot0: int = b.hp + _lock_hp_sum(b)
	_torpedo_at(b.global_position + Vector2(0, 60), 3, 300)
	var one: int = tot0 - (b.hp + _lock_hp_sum(b))
	_check(one > 0 and float(one) <= 1.75 * float(old_one) + 0.5, "one max torpedo takes %d from the fight (old single hit %d, x%.2f, cap x1.75)" % [one, old_one, float(one) / float(old_one)])
	for i in 9:
		_torpedo_at(b.global_position + Vector2(0, 60), 3, 300)
	var bay: int = tot0 - (b.hp + _lock_hp_sum(b))
	_check(float(bay) / float(tot0) < 0.09, "a full bay of 10 max torpedoes takes %.1f%% of the fight (under 9%%; old %.1f%%)" % [float(bay) / float(tot0) * 100.0, float(old_one * 10) / float(tot0) * 100.0])
	# Iron Tortoise: the torpedo still hits core + every part in the radius in full (unchanged)
	_fresh_host()
	GameState.current_level = 8
	var ta := Boss.new()
	ta.type = Boss.Type.BOSS2
	ta.position = Vector2(400, 300)
	_host.add_child(ta)
	var tb := Boss.new()
	tb.type = Boss.Type.BOSS2
	tb.position = Vector2(4400, 300)
	_host.add_child(tb)
	await get_tree().process_frame
	_torpedo_at(ta.global_position + Vector2(0, 60), 3, 300)
	var at := tb.global_position + Vector2(0, 60)
	var probe: Torpedo = load("res://scripts/Torpedo.gd").new()
	probe.splash_damage = 300
	# the same blast by hand on the twin, every enemy in the radius in full (HEAD's loop)
	var radius: float = -1.0
	var tp2: Torpedo = load("res://scripts/Torpedo.gd").new()
	tp2.tier = 3
	tp2.splash_damage = 300
	_host.add_child(tp2)
	radius = tp2.splash_radius
	tp2.free()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if (e == tb or (e is BossPart and e.boss == tb)) and at.distance_to(e.global_position) <= radius:
			e.take_damage(probe.damage_against(e))
	probe.free()
	var same: bool = ta.hp == tb.hp
	for i in ta._parts.size():
		same = same and ta._parts[i].hp == tb._parts[i].hp and ta._parts[i].alive == tb._parts[i].alive
	var dbg: PackedStringArray = ["core %d/%d" % [ta.hp, tb.hp]]
	for i in ta._parts.size():
		dbg.append("%s %d/%d" % [ta._parts[i].part_id, ta._parts[i].hp, tb._parts[i].hp])
	_check(same and ta._parts[1].hp < ta._parts[1].max_hp, "Iron Tortoise: a torpedo hits its core and parts exactly as before", ", ".join(dbg))
	_cur_boss = null


func _t_weapons_per_lock() -> void:
	# A fresh finale fires all four weapons (homing once two locks or fewer stand or in phase 2).
	var styles := {&"lock_ll": [EnemyBullet.Style.SHELL, false], &"lock_lr": [EnemyBullet.Style.SPARK, false],
		&"lock_ur": [EnemyBullet.Style.ORB, false], &"lock_ul": [EnemyBullet.Style.DART, true]}
	var b := await _arrived_final()
	_to_last_third(b)
	for i in 240:
		_step(b, DT)
	var all_fire: bool = true
	for id in styles:
		all_fire = all_fire and _style_count(styles[id][0], styles[id][1]) > 0
	_check(all_fire, "all four lock weapons fire while the locks stand")
	var from_lock: bool = true
	for x in _bullets:
		from_lock = from_lock and float(x.ld) <= Boss.FINAL_MUZZLE * 1.5
	_check(from_lock, "every shot leaves from a lock")
	for id in styles:
		b = await _arrived_final()
		b.final_lock(id).destroy(true)
		_to_last_third(b)
		for i in 300:
			_step(b, DT)
		var others: bool = true
		for id2 in styles:
			if id2 != id:
				others = others and _style_count(styles[id2][0], styles[id2][1]) > 0
		_check(_style_count(styles[id][0], styles[id][1]) == 0 and others, "%s broken: its weapon is gone, the others still fire" % id)
	_cur_boss = null


## Every lock standing at 1 hull: the fight is in its last third with all four weapons.
func _to_last_third(b: Boss) -> void:
	for p in b._parts:
		if p.alive:
			p.hp = 1
	b._fire_timer = 0.0
	_step(b, DT)
	_bullets.clear()


## The fourth lock breaking IS the victory: the normal death path runs once (score, drops, defeated), the giant is
## never shot, and the show says THE GIANT IS FREE! instead of DESTROYED!. Compared with a HEAD-style FINAL death
## (a FINAL outside the finale encounter, sector 23 rules, killed on its core).
func _drops(host: Node) -> Array:
	var out: Array = []
	for c in host.get_children():
		if c is Pickup and not c.is_queued_for_deletion():
			out.append([c.type, c.money_value])
	out.sort()
	return out


func _t_free() -> void:
	# reference: the old single-body death (same _die code), drops and score
	_fresh_host()
	var ref := _new_boss(Boss.Type.FINAL, 23)
	await get_tree().process_frame
	var s_ref: int = GameState.total_score
	var k_ref: int = GameState.mission_kills
	ref.take_damage(ref.hp + 100)
	await get_tree().process_frame
	await get_tree().process_frame
	var ref_score: int = GameState.total_score - s_ref
	var ref_kills: int = GameState.mission_kills - k_ref
	var ref_drops: Array = _drops(_host)
	# the finale
	var b := await _arrived_final()
	await get_tree().process_frame
	var defeated_n := [0]
	b.defeated.connect(func(_x) -> void: defeated_n[0] += 1)
	var gs0: int = GameState.total_score
	var k0: int = GameState.mission_kills
	_check(b.max_hp == 1 and b.core_shielded(), "the giant holds no hull of its own (the locks are the fight)")
	b.take_damage(500)
	_check(b.hp == 1, "the giant is never hurt")
	for p in b._parts.slice(0, 3):
		p.destroy(true)
	_check(is_instance_valid(b) and not b.giant_free and b.core_shielded() and b.hp == 1, "three locks broken: still locked, still fighting")
	var last: BossPart = b.final_lock(&"lock_ur")
	_check(b.victory_card_text() == "", "no free text before the end")
	last.take_damage(last.hp + 100)
	_check(b.giant_free and b.hp <= 0 and b.is_queued_for_deletion(), "the hit on the last lock ends the fight (nothing left to shoot)")
	_check(b.victory_card_text() == "THE GIANT IS FREE!", "end card text THE GIANT IS FREE!")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(defeated_n[0] == 1, "victory flow ran once (defeated %d)" % defeated_n[0])
	_check(GameState.total_score - gs0 == ref_score and GameState.mission_kills - k0 == ref_kills, "score %d and kills %d equal a normal FINAL death (%d, %d)" % [GameState.total_score - gs0, GameState.mission_kills - k0, ref_score, ref_kills])
	_check(_drops(_host) == ref_drops, "drops equal a normal FINAL death %s" % str(ref_drops))
	var callouts: PackedStringArray = []
	for c in _host.get_children():
		if "text" in c and typeof(c.get("text")) == TYPE_STRING:
			callouts.append(String(c.get("text")))
	_check(not callouts.has(tr("DESTROYED!")), "no DESTROYED! on the freed giant", str(callouts))
	_cur_boss = null


func _t_sims(base: Dictionary) -> void:
	var rng0: int = GameRng._rng.state
	for build in ["phaser", "beam"]:
		for coop in [1, 2]:
			for mode in ["locks", "core"]:
				var key := "%s %d %s 0" % [build, coop, mode]
				var r: Dictionary = await _sim(coop, mode, 0, build)
				print("  SIM %s %s" % [key, _fmt(r)])
				if not base.has(key):
					_check(false, "baseline row %s" % key)
					continue
				var bl: Dictionary = base[key]
				_check(r.killed and r.stuck_free, "%s: the fight ends, something can always be hit" % key)
				_check(r.total == bl.total, "%s: total HP %d vs HEAD %d (exactly)" % [key, r.total, bl.total])
				_check(absf(float(r.ttk) / float(bl.ttk) - 1.0) <= 0.10, "%s: time to kill %.1f s vs %.1f s (within 10%%)" % [key, r.ttk, bl.ttk])
				var band: bool = true
				var pct: PackedStringArray = []
				for ph in 3:
					var k: float = _rate(r, ph) / float(bl.p[ph])
					band = band and k >= 0.85 and k <= 1.0
					pct.append("%d%%" % int(round(k * 100.0)))
				_check(band, "%s: shots per second per phase 85-100%% of HEAD (%.2f/%.2f/%.2f vs %.2f/%.2f/%.2f = %s)" % [key,
					_rate(r, 0), _rate(r, 1), _rate(r, 2), bl.p[0], bl.p[1], bl.p[2], "/".join(pct)])
				_check(float(r.free_at) >= 0.0 and float(r.ttk) - float(r.free_at) < 0.05 and float(r.phase_at[2]) < float(r.free_at), "%s: the fight ends at the free moment (%.2f s), after phase 2 (%.1f s)" % [key, r.free_at, r.phase_at[2]])
				_check(float(r.phase_at[1]) > 0.0 and float(r.phase_at[2]) > float(r.phase_at[1]) and r.markers == 5, "%s: phases fire twice (escorts %d)" % [key, r.markers])
	# retry discount
	var rm: Dictionary = await _sim(1, "locks", 2, "phaser")
	var bm: Dictionary = base.get("phaser 1 locks 2", {})
	_check(not bm.is_empty() and rm.total == bm.total and rm.total == 22176 and absf(float(rm.ttk) / float(bm.ttk) - 1.0) <= 0.10, "retry discount (2 deaths): total HP %d vs %d, ttk %.1f vs %.1f" % [rm.total, bm.get("total", -1), rm.ttk, bm.get("ttk", -1.0)])
	_fresh_host()
	GameState.sector_deaths = 2
	var b := _new_boss(Boss.Type.FINAL, 24)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_labels(b).has(tr("BOSS WEAKENED -%d%%") % 30), "mercy banner still shows")
	GameState.sector_deaths = 0
	_check(GameRng._rng.state == rng0, "the seeded gameplay RNG was not touched by the finale")
	_cur_boss = null


func _t_others() -> void:
	var want := PackedStringArray()
	var f := FileAccess.open(HEAD_FILE, FileAccess.READ)
	if f != null:
		want = f.get_as_text().strip_edges().split("\n")
	var got: PackedStringArray = await _record_bosses()
	var bad: Array = []
	for i in maxi(want.size(), got.size()):
		if i >= want.size() or i >= got.size() or want[i] != got[i]:
			bad.append(i)
	_check(want.size() == 56 and bad.is_empty(), "other seven bosses + six mini-bosses (solo/co-op, 0/2 deaths): HP, parts, shots identical to HEAD (%d rows, %d differ)" % [want.size(), bad.size()])


func _t_net() -> void:
	var old_mode: int = Net.mode
	var old_peer: int = Net.my_peer
	GameState.current_level = 24
	Net.mode = Net.Mode.CLIENT
	Net.my_peer = 1
	_fresh_host()
	_host.process_mode = Node.PROCESS_MODE_INHERIT
	var nc := NetClient.new()
	nc.world = _host
	nc.ship_state = func() -> Dictionary: return {}
	add_child(nc)
	nc.set_process(false)
	var ids := {"lock_ll": 301, "lock_lr": 302, "lock_ul": 303, "lock_ur": 304}
	nc._on_msg(0, [Net.M.SPAWN, 300, "boss", {"p": Vector2(408, 200), "t": Boss.Type.FINAL, "mi": false, "hs": 1.0, "nm": "", "mh": 5000, "parts": ids}])
	var b: Boss = nc.puppets.get(300)
	var ok: bool = b != null and b._parts.size() == 4
	if ok:
		for p in b._parts:
			ok = ok and int(ids[String(p.part_id)]) == p.net_id and nc.puppets.has(p.net_id)
	_check(ok, "co-op: the phone builds the four locks and gives each the server's id")
	if b != null:
		b.set_process(false)
		_check(b.max_hp == 5000 and b.core_shielded(), "co-op: core HP from the server, shielded")
		var rows := [[301, 0, 0, 2, 0], [302, 0, 0, 2, 0], [303, 0, 0, 0, 128]]
		_snap_rows(nc, 1.0, rows)
		_check(not b.giant_free and b.final_lock(&"lock_ul").hp < b.final_lock(&"lock_ul").max_hp and b.shell_plates_left() == 2, "co-op: two locks arrive broken, a third at half")
		_check(b._parts[0].alive == false and b.display_phase() >= 0, "co-op: broken lock is a wreck on the phone")
		_snap_rows(nc, 2.0, [[303, 0, 0, 2, 0], [304, 0, 0, 2, 0]])
		_check(b.giant_free and not b.is_queued_for_deletion(), "co-op: last lock from the server frees the giant on the phone, which waits for the KILL")
		var s0: int = GameState.total_score
		nc._on_msg(0, [Net.M.KILL, 300, Net.my_peer, b.reward])
		_check(b.is_queued_for_deletion() and GameState.total_score - s0 == b.reward and b.victory_card_text() == "THE GIANT IS FREE!", "co-op: the server's KILL plays the victory (score %d)" % (GameState.total_score - s0))
	# an older server sends no lock ids: the phone plays the old single body
	nc._on_msg(0, [Net.M.SPAWN, 310, "boss", {"p": Vector2(408, 200), "t": Boss.Type.FINAL, "mi": false, "hs": 1.0, "nm": "", "mh": 31680, "parts": {}}])
	var ob: Boss = nc.puppets.get(310)
	await get_tree().process_frame
	_check(ob != null and ob._parts.is_empty() and not ob.core_shielded() and not ob._has_locks(), "co-op with an older server: no locks, old fight")
	if ob != null:
		_check(ob._target_y == Boss.BASE_TARGET_Y and not ob.giant_free, "older server: the old stop height (200), no free moment")
		ob.position.y = -120.0
		ob.shown_arrived = false
		for i in 12:
			ob.position.y = minf(200.0, ob.position.y + 30.0)
			ob._process(DT)
		_check(ob.shown_arrived, "older server, entrance spawn: the puppet arrives at y 200 (bar, arrival show)")
		ob.queue_free()
	# entrance spawn high above, then a mid-fight join, both with an empty parts map
	nc._on_msg(0, [Net.M.SPAWN, 320, "boss", {"p": Vector2(408, -120), "t": Boss.Type.FINAL, "mi": false, "hs": 1.0, "nm": "", "mh": 31680, "parts": {}}])
	var eb: Boss = nc.puppets.get(320)
	_check(eb != null and not eb.shown_arrived and eb._target_y == Boss.BASE_TARGET_Y, "older server, entrance: waits for y 200")
	if eb != null:
		eb.queue_free()
	nc._on_msg(0, [Net.M.SPAWN, 330, "boss", {"p": Vector2(408, 205), "t": Boss.Type.FINAL, "mi": false, "hs": 1.0, "nm": "", "mh": 31680, "parts": {}}])
	var mb: Boss = nc.puppets.get(330)
	_check(mb != null and mb.shown_arrived and mb.arrive_t >= 99.0 and mb._hp_bar != null and mb._hp_bar.visible, "older server, mid-fight join: arrived at once, bar shown")
	if mb != null:
		mb.queue_free()
	await get_tree().process_frame
	nc.free()
	Net.mode = old_mode
	Net.my_peer = old_peer
	_host.process_mode = Node.PROCESS_MODE_DISABLED
	# the server side: parts get ids inside the SPAWN the same way (ServerWorld._register_parts walks boss._parts)
	_fresh_host()
	var sb := _new_boss(Boss.Type.FINAL, 24)
	await get_tree().process_frame
	var names: Array = []
	for p in sb._parts:
		names.append(String(p.part_id))
	names.sort()
	_check(names == ["lock_ll", "lock_lr", "lock_ul", "lock_ur"], "server boss carries the four named locks for _register_parts")
	_cur_boss = null


func _snap_rows(nc: NetClient, t: float, rows: Array) -> void:
	var ids := PackedInt32Array()
	var xy := PackedFloat32Array()
	var fl := PackedByteArray()
	var hp := PackedByteArray()
	for row in rows:
		ids.append(int(row[0]))
		xy.append(float(row[1]))
		xy.append(float(row[2]))
		fl.append(int(row[3]))
		hp.append(int(row[4]))
	nc._on_msg(0, [Net.M.SNAP, t, ids, xy, fl, hp])


## A run saved on sector 24 (the finale) loads and its boss queue brings the Herald, then the locked giant.
func _t_parked_save() -> void:
	if _host != null and is_instance_valid(_host):
		_host.free()
	GameState.begin_run(777)
	GameState.current_level = 24
	GameState.has_active_run = true
	GameState.intro_seen = true
	GameState.save_run_state()
	GameState.current_level = 1
	SaveSystem.load_game()
	_check(GameState.current_level == 24 and GameState.has_active_run, "parked save loads on sector 24")
	GameState.resume_pending = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
	var m: Node = null
	for i in 300:
		await get_tree().process_frame
		m = get_tree().current_scene
		if m != null and m.name == "Main" and "_spawner" in m and m._spawner != null:
			break
	var sp: EnemySpawner = m._spawner if m != null and "_spawner" in m else null
	_check(sp != null, "Main up on sector 24")
	if sp == null:
		return
	sp.set_process(false)
	sp._spawn_boss()
	sp._spawn_boss()
	await get_tree().process_frame
	var fin: Boss = null
	for n in get_tree().get_nodes_in_group(&"bosses"):
		if n is Boss and n.type == Boss.Type.FINAL:
			fin = n
	_check(fin != null and fin._parts.size() == 4 and fin.core_shielded(), "the resumed finale is the locked giant")
	if fin != null:
		var tot: int = 0   # the locks are the whole fight
		for p in fin._parts:
			tot += p.max_hp
		_check(tot == 31680, "resumed finale whole hull %d (HEAD 31680)" % tot)
		for i in 30:
			await get_tree().process_frame
		_check(is_instance_valid(fin) and fin.is_inside_tree(), "the resumed fight runs")
		await _t_hud_backing(m, fin)
	get_tree().paused = false



# ------------------------------------------------------------------ frames (windowed)

const VIEW_SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const VIEW_INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}


func _view(size_name: String) -> void:
	var out: String = ProjectSettings.globalize_path("res://docs/quality/after/locks/" + size_name)
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	SbPrefs.file_path = "user://q_locks_view_prefs.cfg"
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)
	var want: Vector2i = VIEW_SIZES.get(size_name, VIEW_SIZES["small"])
	var win: Window = get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 3:
		win.size = want
		win.position = Vector2i(0, 0)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			break
	SbKit.fake_insets = VIEW_INSETS.get(size_name, VIEW_INSETS["small"])
	SbKit.motion_override = 1.0
	GameState.begin_run(777)
	GameState.current_level = 24
	GameState.lives = 3
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
	var m: Node = null
	for i in 400:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs != null and "_hud_root" in cs and cs.get("_hud_root") != null and cs.is_inside_tree():
			m = cs
			break
	if m == null:
		print("VIEW: Main never came up")
		return
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	if m._spawner != null:
		m._spawner.set_process(false)
	var pl := get_tree().get_first_node_in_group(&"player")
	if pl != null:
		pl.set_deferred("monitoring", false)
		pl.set_deferred("monitorable", false)
	if m.has_method("_drop_level_banner"):
		m._drop_level_banner()
	var b := Boss.new()
	b.type = Boss.Type.FINAL
	b.position = Vector2(m.get_viewport().get_visible_rect().size.x * 0.5, -120.0)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	for i in 900:
		await get_tree().process_frame
		if b.shown_arrived:
			break
	await _vwait(1.6)
	await _vsnap(out, "01_start_four_locks")
	await _vmeasure(m, b, size_name)
	await _vwait(2.0)
	for id in [&"lock_ll", &"lock_lr"]:
		var lk: BossPart = b.final_lock(id)
		if lk != null:
			lk.take_damage(lk.hp + 100)
	await _vwait(1.4)
	await _vsnap(out, "02_two_locks_broken")
	var lk3: BossPart = b.final_lock(&"lock_ul")
	if lk3 != null:
		lk3.take_damage(lk3.hp + 100)
	var lk4: BossPart = b.final_lock(&"lock_ur")
	if lk4 != null:
		lk4.hp = maxi(1, lk4.max_hp / 12)   # the last lock nearly gone
	await _vwait(3.0)   # the last third's banner has come and gone
	await _vsnap(out, "03_last_lock_about_to_break")
	if lk4 != null and is_instance_valid(lk4):
		lk4.take_damage(lk4.hp + 100)
	await _vwait(0.45)
	await _vsnap(out, "04_giant_free")
	await _vwait(1.5)
	await _vsnap(out, "05_victory_card")
	get_tree().paused = false
	AudioManager.boss_music_abort()
	print("LOCKS VIEW done -> ", out)


func _vwait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _vsnap(out: String, state: String) -> void:
	var cs := get_tree().current_scene
	if cs != null and "_pause_layer" in cs and cs._pause_layer != null:
		cs._close_pause()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(state + ".png"))
	print("LOCKS_SNAP ", state, " ", img.get_size())


## Canvas rect of a lock's painted disc + brackets.
func _lock_rect(lk: BossPart) -> Rect2:
	var xf: Transform2D = lk.get_global_transform_with_canvas()
	var h: float = (lk.look_side * 0.5 + 4.0) * absf(xf.get_scale().x)
	return Rect2(xf.origin - Vector2(h, h), Vector2(h, h) * 2.0)


## Clearance numbers for the frames check: locks against the HUD panels at both drift ends and the middle (with
## the bob), the bar and name above the comm window, the comm window above the ship.
func _vmeasure(m: Node, b: Boss, size_name: String) -> void:
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var margin: float = b.boss_size * 0.5 + 20.0
	var worst: float = 0.0
	var worst_at: String = ""
	var clear_min: float = INF
	for x in [margin, vp.x * 0.5, vp.x - margin]:
		for bob in [-18.0, 18.0]:
			b.position = Vector2(x, b._target_y + bob)
			await get_tree().process_frame
			await get_tree().process_frame
			var hud: Array = []
			for pn in m._hud_back:
				if is_instance_valid(pn) and pn.visible:
					hud.append(pn.get_global_rect())
			for key in ["_hud_left", "_hud_right"]:
				var c: Variant = m.get(key)
				if c is Control and (c as Control).is_visible_in_tree():
					hud.append((c as Control).get_global_rect())
			hud.append(m.score_rect(false))
			for lk in b._parts:
				var lr: Rect2 = _lock_rect(lk)
				for hr in hud:
					var ov: Rect2 = lr.intersection(hr)
					if ov.has_area() and ov.size.y > worst:
						worst = ov.size.y
						worst_at = "%s x=%.0f bob=%+.0f hud=%s" % [lk.part_id, x, bob, str(hr)]
					if lr.position.y >= hr.end.y:
						clear_min = minf(clear_min, lr.position.y - hr.end.y)
	var hl: Array = []
	for pn in m._hud_back:
		if is_instance_valid(pn) and pn.visible:
			hl.append(pn.get_global_rect())
	hl.append(m.score_rect(false))
	var lk_ul: BossPart = b.final_lock(&"lock_ul")
	print("LOCKS_HUD %s backs=%s lock_half=%.1f ul_off=%s top_at_bob-18=%.1f" % [size_name, str(hl), lk_ul.look_side * 0.5 + 4.0, str(lk_ul.position), b._target_y - 18.0 + lk_ul.position.y - (lk_ul.look_side * 0.5 + 4.0)])
	for side in [["07_drift_left_end", margin], ["08_drift_right_end", vp.x - margin]]:
		b.position = Vector2(float(side[1]), b._target_y)
		await get_tree().process_frame
		await _vsnap(ProjectSettings.globalize_path("res://docs/quality/after/locks/" + size_name), String(side[0]))
	b.position = Vector2(vp.x * 0.5, b._target_y)
	await get_tree().process_frame
	var comm: BossComm = m.get_node_or_null(^"BossComm") as BossComm
	var bar_bottom: float = BossComm.bar_band_bottom(b, vp)
	var win: Rect2 = comm._window.get_global_rect() if comm != null and comm._window != null else Rect2()
	var pl: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var ship_top: float = pl.get_global_transform_with_canvas().origin.y - 70.0 if pl != null else -1.0
	print("LOCKS_MEASURE %s canvas=%s lock_vs_hud_overlap_px=%.1f %s min_gap_below_hud=%.1f bar_bottom=%.1f comm=%s comm_gap=%.1f ship_top=%.1f ship_gap=%.1f" % [
		size_name, str(vp), worst, worst_at, clear_min, bar_bottom, str(win), win.position.y - bar_bottom, ship_top, ship_top - win.end.y])



## Display only: the lives column's dark backing fades while a live lock is under it, the HUD text stays.
func _t_hud_backing(m: Node, fin: Boss) -> void:
	# 28/11 boss HUD mode: in a boss fight the wide HUD (and its backing) steps aside for a compact column, so
	# this backing hook only runs with boss mode off. Checked there, unchanged (QBossHudTest covers boss mode).
	var main_script: GDScript = load("res://scripts/Main.gd")
	var boss_mode_was: bool = main_script.boss_hud_enabled
	main_script.boss_hud_enabled = false
	m.boss_mode_k = 0.0
	m.boss_mode = false
	for n in get_tree().get_nodes_in_group(&"bosses"):
		if n != fin:
			n.queue_free()
	fin._entry_done = true
	fin.shown_arrived = true
	fin.set_process(false)
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var margin: float = fin.boss_size * 0.5 + 20.0
	for i in 120:
		get_tree().paused = false   # the CONTINUE countdown pauses the game; the HUD runs with it
		if not m.hud_backing().is_empty():
			break
		await get_tree().process_frame
	_check(not m.hud_backing().is_empty(), "HUD backing panels exist while the finale is up", "paused=%s" % str(get_tree().paused))
	if m.hud_backing().is_empty():
		return
	var pn: Panel = m.hud_backing()[0]
	var back_full: float = float(m.HUD_BACK_ALPHA)
	var back_a := func() -> float: return back_full * pn.modulate.a if pn.visible else 0.0
	var spots := {"left drift end": margin, "centre": vp.x * 0.5, "right drift end": vp.x - margin}
	var seen := {}
	for k in spots:
		fin.position = Vector2(float(spots[k]), fin._target_y)
		for i in 90:
			get_tree().paused = false
			await get_tree().process_frame
		var under: bool = m._boss_lock_under(Rect2(m._hud_left.position, m._hud_left.size).grow(SbTheme.SPACE_S))
		seen[k] = [back_a.call(), under]
		print("  HUD backing at %s: alpha %.3f, live lock under the lives panel: %s" % [k, back_a.call(), str(under)])
	var labels_ok: bool = true
	var found: int = 0
	fin.position = Vector2(margin, fin._target_y)
	for i in 90:
		await get_tree().process_frame
	for l in m._hud_left.find_children("*", "Label", true, false):
		if (l as Label).text in [tr("LIVES"), tr("SHIELD")]:
			found += 1
			labels_ok = labels_ok and l.is_visible_in_tree() and l.modulate.a >= 0.99 and l.self_modulate.a >= 0.99
	_check(float(seen["left drift end"][0]) <= 0.2 and bool(seen["left drift end"][1]), "boss at the left drift end: lives backing %.2f (<= 0.2)" % float(seen["left drift end"][0]))
	_check(found == 2 and labels_ok and m._hud_left.modulate.a >= 0.99, "LIVES and SHIELD labels stay fully visible (%d found)" % found)
	var free_k: String = ""
	for k in ["centre", "right drift end"]:
		if not bool(seen[k][1]):
			free_k = k
			break
	_check(free_k != "" and absf(float(seen[free_k][0]) - back_full) < 0.01, "no lock under the panel (%s): backing back to %.2f (%.2f)" % [free_k, back_full, float(seen[free_k][0]) if free_k != "" else -1.0])
	main_script.boss_hud_enabled = boss_mode_was
	# the last lock breaks: the victory runs once and the ending cutscene is called once after the finale hold
	var defeated_n := [0]
	fin.defeated.connect(func(_x) -> void: defeated_n[0] += 1)
	for p in fin._parts:
		if p.alive:
			p.take_damage(p.hp + 100)
	for i in 30:
		get_tree().paused = false
		await get_tree().process_frame
	_check(defeated_n[0] == 1 and bool(m._finale_hold), "finale: one victory, the ending hold started")
	await get_tree().create_timer(Main_FINALE_HOLD + 0.6, true, false, true).timeout
	var cuts: int = 0
	for c in get_tree().root.find_children("*", "", true, false):
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("Cutscene.gd"):
			cuts += 1
	_check(cuts == 1, "the ending cutscene starts once (%d)" % cuts)
	var card: Node = m._hud_root.find_child("BossDefeatedCard", true, false)
	print("  end card seen: %s" % str(card != null))



## Scope guard: a FINAL that is not the finale encounter (mini, or another sector) is HEAD's boss exactly.
func _t_scope() -> void:
	var want := PackedStringArray()
	var f := FileAccess.open(HEAD_NEG_FILE, FileAccess.READ)
	if f != null:
		want = f.get_as_text().strip_edges().split("\n")
	var got: PackedStringArray = await _record_bosses(NEG)
	_check(want.size() == 12 and got == want, "FINAL as a mini (24) and at sectors 23 / 12: HP, box, parts, shots identical to HEAD (%d rows)" % want.size())
	_fresh_host()
	var mb := _new_boss(Boss.Type.FINAL, 24, true, 0.5)
	await get_tree().process_frame
	_check(mb._parts.is_empty() and not mb._has_locks() and mb._target_y == Boss.BASE_TARGET_Y and not mb.takes_torpedo_whole() and mb.live_lock_canvas_rects().is_empty(), "FINAL mini: no locks, old stop height, old torpedo rule, no HUD fade")
	var ob := _new_boss(Boss.Type.FINAL, 23)
	await get_tree().process_frame
	_check(ob._parts.is_empty() and not ob._has_locks() and ob._target_y == Boss.BASE_TARGET_Y, "FINAL at sector 23: no locks")
	_cur_boss = null


## A lock that leaves without destroy() (freed, or a co-op DESPAWN) counts as broken: the share never jumps back
## up, and the last one frees the giant.
func _t_removed_lock() -> void:
	var b := await _arrived_final()
	var f0: float = b.phase_frac()
	b.final_lock(&"lock_ll").queue_free()
	await get_tree().process_frame
	var f1: float = b.phase_frac()
	_check(f1 <= f0 - Boss.FINAL_LOCK_SHARE + 0.001, "a freed lock counts as broken: share %.3f -> %.3f" % [f0, f1])
	for id in [&"lock_lr", &"lock_ul"]:
		b.final_lock(id).destroy(true)
	var last: BossPart = b.final_lock(&"lock_ur")
	last.free()
	_step(b, DT)
	_check(b.giant_free and b.hp <= 0, "the last lock removed (not broken): the giant is free, the fight ends")
	# the boss's own death show breaks no lock into a free moment
	var b2 := await _arrived_final()
	b2.take_damage(1)
	b2._dying = true
	for p in b2._parts:
		p.destroy(true)
	_step(b2, DT)
	_check(not b2.giant_free, "death teardown is not a free moment")
	_cur_boss = null


## Real paths through collision: a phaser volley from a real Player, a real Beam, a real flying Torpedo. Each hurts
## a lock; none takes hull off the shielded giant.
func _t_real_paths() -> void:
	_fresh_host()
	_host.process_mode = Node.PROCESS_MODE_INHERIT
	var b := _new_boss(Boss.Type.FINAL, 24)
	await get_tree().process_frame
	b.set_process(false)
	for p in b._parts:
		p.set_process(false)
	b.position = Vector2(408, 360)
	var ll: BossPart = b.final_lock(&"lock_ll")
	var core0: int = b.hp
	var pl: Player = load("res://scripts/Player.gd").new()
	pl.position = Vector2(b.position.x + ll.position.x, b.position.y + 320)
	_host.add_child(pl)
	await get_tree().process_frame
	pl.set_process(false)
	pl.set_physics_process(false)
	pl.monitoring = false
	pl.monitorable = false
	pl.power_level = 25
	var h0: int = ll.hp
	var l0: int = _lock_hp_sum(b)
	pl._fire_bullet()
	for i in 40:
		await get_tree().physics_frame
	_check(ll.hp < h0 and b.hp == core0, "real phaser volley under the lower-left lock: lock %d -> %d, giant untouched" % [h0, ll.hp])
	pl.position.x = b.position.x
	l0 = _lock_hp_sum(b)
	pl._fire_bullet()
	for i in 40:
		await get_tree().physics_frame
	_check(_lock_hp_sum(b) < l0 and b.hp == core0, "real phaser volley at the giant's middle: blocked, the locks take it (%d)" % (l0 - _lock_hp_sum(b)))
	pl.queue_free()
	var bm: Beam = load("res://scripts/Beam.gd").new()
	bm.position = Vector2(b.position.x + ll.position.x, b.position.y + 400)
	_host.add_child(bm)
	bm.dps = 165.3
	bm.active = true
	h0 = ll.hp
	for i in 30:
		await get_tree().process_frame
	bm.active = false
	_check(ll.hp < h0 and b.hp == core0, "real beam ticks on the lower-left lock (%d), giant untouched" % (h0 - ll.hp))
	bm.queue_free()
	var tp: Torpedo = load("res://scripts/Torpedo.gd").new()
	tp.position = Vector2(b.position.x, b.position.y + 450)
	tp.direction = Vector2.UP
	_host.add_child(tp)
	l0 = _lock_hp_sum(b)
	for i in 90:
		await get_tree().physics_frame
	_check(_lock_hp_sum(b) < l0 and b.hp == core0, "real torpedo flies into the giant: locks %d lost, giant untouched" % (l0 - _lock_hp_sum(b)))
	_host.process_mode = Node.PROCESS_MODE_DISABLED
	_cur_boss = null



## Every boss (display only): the talk window fades out when the end card (BOSS DEFEATED! / THE GIANT IS FREE!)
## would touch it; a card elsewhere leaves it alone. A stand-in Main with a HUD root.
func _t_comm_card() -> void:
	var gs := GDScript.new()
	gs.source_code = "extends Node2D\nvar _hud_root: Control = null\n"
	gs.reload()
	var fm: Node2D = gs.new()
	add_child(fm)
	var layer := CanvasLayer.new()
	fm.add_child(layer)
	var hud := Control.new()
	layer.add_child(hud)
	fm.set("_hud_root", hud)
	var c := BossComm.new()
	fm.add_child(c)
	c._main = fm
	c._ensure_window()
	var w: Control = c.window()
	w.visible = true
	w.position = Vector2(48, 600)
	w.size = Vector2(720, 118)
	var card := Label.new()
	card.name = "BossDefeatedCard"
	card.position = Vector2(48, 100)
	card.size = Vector2(720, 120)
	hud.add_child(card)
	c._yield_to_end_card()
	await get_tree().create_timer(0.35, true, false, true).timeout
	var far_ok: bool = w.modulate.a > 0.99
	card.position = Vector2(48, 610)
	c._yield_to_end_card()
	await get_tree().create_timer(0.35, true, false, true).timeout
	_check(far_ok and w.modulate.a < 0.05, "talk window: a far end card leaves it, an overlapping one fades it out (%.2f)" % w.modulate.a)
	fm.queue_free()
	await get_tree().process_frame
