extends Area2D
class_name Asteroid
## Drifting space rock — environmental hazard. Damages the player on contact,
## takes hits from bullets/beams/missiles, and on destruction has a chance to
## spit out coins, health, or even a power-up. Adds passive variety to the
## starfield without leaning on the wave spawner.
##
## Joins the &"enemies" group so existing collision/damage code (Player, Bullet,
## Beam, Missile) treats it as a hostile target with zero plumbing.
##
## Three sizes (SMALL, MEDIUM, LARGE) drive HP, contact damage, drop chance,
## visual radius, and the post-destruction debris burst. Procedurally drawn as
## a rocky polygon with darker pits so each asteroid looks unique.

const PickupScript := preload("res://scripts/Pickup.gd")
const EnemyExplosionScript := preload("res://scripts/EnemyExplosion.gd")
const ScorePopupScript := preload("res://scripts/ScorePopup.gd")

enum Size { SMALL, MEDIUM, LARGE }

@export var size: Size = Size.MEDIUM
## Optional override; otherwise spin is randomized in _ready.
@export var spin_speed: float = 0.0
## Drift vector — set by spawner so we can have angled crossings, not just downward.
@export var drift: Vector2 = Vector2(0, 140)
## Part of a meteor shower (EnemySpawner): lean drops, see _configure.
@export var shower: bool = false
## CO-OP puppet (see Enemy.net_puppet): moved by NetClient, hits reported.
var net_puppet: bool = false
var net_id: int = 0

var max_hp: int
var hp: int
var radius: float
var contact_damage: int
var reward: int
var money_value: int
var money_drop_chance: float
var power_drop_chance: float
var health_drop_chance: float

var _viewport_size: Vector2
var _time: float = 0.0
var _hit_flash: float = 0.0
var _shape_pts: PackedVector2Array        ## Cached jagged outline (local space)
var _crater_pts: Array = []               ## Each: {pos, r}
var _rock_color: Color = Color(0.55, 0.50, 0.45)
var _rock_dark: Color = Color(0.30, 0.27, 0.24)

# ── feel (27/11, rock feel pass): picture and sound only ─────────────────────────
# Nothing below changes hull, damage, speed, score or drops, and nothing draws from
# the global RNG or GameRng: cracks and chips use their own generators, so a seeded
# run plays out exactly as before (QRockTest compares a recorded run with HEAD).
## Crack stages: 1, 2, 3 at or under these hull fractions.
const CRACK_AT: Array[float] = [0.75, 0.5, 0.25]
## The rock (never the screen) jolts this long when a crack stage is crossed.
const JOLT_SECS: float = 0.08
## Jolt size in px per Size (SMALL, MEDIUM, LARGE).
const JOLT_PX: Array[float] = [2.0, 3.0, 4.0]
## Chips thrown from the hit side at a stage (dust puffs come on top).
const CHIPS_PER_STAGE: Array[int] = [2, 4, 6]
const DUST_PER_STAGE: Array[int] = [1, 2, 3]
## Pieces of the rock's own outline the break throws (EnemyExplosion.chunk_count).
const BREAK_CHUNKS: Array[int] = [3, 4, 5]
## Freeze on a LARGE (and mega) break: about 2 frames, through Juice.hit_stop.
const LARGE_BREAK_STOP_SECS: float = 0.035
## Pooled chip bursts shared by every rock (a shower has dozens of rocks).
const CHIP_POOL_SIZE: int = 8
## Display-only random source for crack shapes, reseeded per rock from its outline.
static var _fx_rng := RandomNumberGenerator.new()
static var _chip_rng := RandomNumberGenerator.new()
static var _chip_pool: Array = []
static var _chip_next: int = 0
## Counters read by QRockTest.
static var stage_beats: int = 0
static var chip_bursts: int = 0
static var last_chips = null
## The co-op room server has no screen: no chips or jolt there.
static var _no_screen: bool = OS.has_feature("dedicated_server")

## Art round (28/11), picture only: cel light (rock_cel.gdshader: hard shade bottom-right, highlight
## top-left, fixed to the screen while the rock turns), a navy outline (#0E1030, bible 1) instead of the
## grey halo and black line, and the cracks glow cyan at stage 3 (the sky-crack motif). One shared
## material per rock radius. The outline, craters and cracks are the same shapes as before.
const ROCK_SHADER: Shader = preload("res://assets/shaders/rock_cel.gdshader")
const ROCK_OUTLINE := Color(0.055, 0.063, 0.188)
const ROCK_INSIDE_R: float = 1.16
const CRACK_GLOW := Color(0.21, 0.88, 1.0)
static var _rock_mats: Dictionary = {}


static func rock_material(r: float, inside_r: float) -> ShaderMaterial:
	if OS.has_feature("dedicated_server"):
		return null
	var key := Vector2(r, inside_r)
	if not _rock_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = ROCK_SHADER
		m.set_shader_parameter(&"radius", r)
		m.set_shader_parameter(&"inside_r", inside_r)
		_rock_mats[key] = m
	return _rock_mats[key]


var _crack_lines: Array[PackedVector2Array] = []   ## dark crack polylines (local space)
var _crack_edges: Array[PackedVector2Array] = []   ## the same, nudged: the light edge
var _crack_stage_of: PackedInt32Array = PackedInt32Array()
var _crack_stage: int = 0          ## stage shown (0 = whole rock)
var _tick_last_ms: int = -100000
var _jolt_left: float = 0.0
var _jolt_dir: Vector2 = Vector2.ZERO   ## world space, away from the hit side


func _ready() -> void:
	_viewport_size = get_viewport().get_visible_rect().size
	_configure()
	_build_collision()
	_generate_shape()
	add_to_group(&"enemies")     # Reuses bullet/beam/contact pipelines
	add_to_group(&"asteroids")   # So future logic can find rocks specifically
	material = rock_material(radius, ROCK_INSIDE_R)
	if spin_speed == 0.0:
		spin_speed = randf_range(-1.6, 1.6)
	queue_redraw()


func _configure() -> void:
	# Late-game asteroids hit harder and survive longer, mirroring Enemy scaling.
	var lvl: int = clamp(GameState.current_level, 1, GameState.MAX_LEVEL)
	var t: float = float(lvl - 1) / float(GameState.MAX_LEVEL - 1)
	var hp_mul: float = lerp(0.85, 1.80, t)
	match size:
		Size.SMALL:
			max_hp = max(2, int(round(4 * hp_mul)))
			radius = 22.0
			contact_damage = 6
			reward = 15
			money_value = 5
			money_drop_chance = 0.45
			power_drop_chance = 0.046   ## +15% — three weapon slots to feed
			health_drop_chance = 0.013  ## Halved — health was too common
		Size.MEDIUM:
			max_hp = max(5, int(round(10 * hp_mul)))
			radius = 38.0
			contact_damage = 12
			reward = 35
			money_value = 15
			money_drop_chance = 0.65
			power_drop_chance = 0.115   ## +15% — three weapon slots to feed
			health_drop_chance = 0.027  ## Halved
		Size.LARGE:
			max_hp = max(10, int(round(22 * hp_mul)))
			radius = 60.0
			contact_damage = 22
			reward = 80
			money_value = 35
			money_drop_chance = 0.90
			power_drop_chance = 0.23    ## +15% — three weapon slots to feed
			health_drop_chance = 0.045  ## Halved
	if shower:
		# Meteor-shower rocks come by the dozen: a few coins, no gear.
		money_drop_chance *= 0.35
		power_drop_chance = 0.0
		health_drop_chance = 0.0
		reward = int(reward * 0.5)
	hp = max_hp


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius * 0.85
	shape.shape = circle
	add_child(shape)


## Build a jagged 14-vertex outline plus a few darker craters. Cached at spawn
## time so _draw stays cheap and the shape stays consistent across frames.
func _generate_shape() -> void:
	_shape_pts = PackedVector2Array()
	var verts: int = 14
	for i in verts:
		var ang: float = TAU * float(i) / float(verts)
		var jitter: float = randf_range(0.78, 1.12)
		_shape_pts.append(Vector2(cos(ang), sin(ang)) * radius * jitter)
	# Craters: 2-4 darker pits scattered across the face
	var n: int = randi_range(2, 4)
	for i in n:
		var p := Vector2(randf_range(-0.55, 0.55), randf_range(-0.55, 0.55)) * radius
		var cr: float = randf_range(radius * 0.10, radius * 0.22)
		_crater_pts.append({"pos": p, "r": cr})
	# Slight grey tint variation per rock
	var k: float = randf_range(0.85, 1.10)
	# Art round (28/11): warm grey from the palette instead of beige-brown (bible 3: no brown).
	_rock_color = Color(0.62 * k, 0.58 * k, 0.60 * k)
	_rock_dark = Color(0.36 * k, 0.33 * k, 0.40 * k)
	_generate_cracks()


## Three cracks that start on the outline and run into the rock, plus a branch on
## the older crack at stages 2 and 3. Pre-built here, so _draw only picks by stage.
## Drawn from the rock's own display RNG seeded from its outline: no global draw.
func _generate_cracks() -> void:
	_crack_lines.clear()
	_crack_edges.clear()
	_crack_stage_of = PackedInt32Array()
	var n: int = _shape_pts.size()
	if n < 6:
		return
	_fx_rng.seed = hash(_shape_pts)
	var start: int = _fx_rng.randi_range(0, n - 1)
	var mains: Array[PackedVector2Array] = []
	for c in 3:
		var vi: int = posmod(start + c * n / 3 + _fx_rng.randi_range(-1, 1), n)
		var a: Vector2 = _shape_pts[vi] * 0.96
		var far: Vector2 = _shape_pts[posmod(vi + n / 2 + _fx_rng.randi_range(-2, 2), n)]
		var b: Vector2 = a.lerp(far * 0.2, _fx_rng.randf_range(0.62, 0.82))
		var line := _jagged(a, b, 3 + _fx_rng.randi_range(0, 1), radius * 0.13)
		mains.append(line)
		_add_crack(line, c + 1)
		if c >= 1:
			# a branch off the crack before: the old crack grows as well
			var prev: PackedVector2Array = mains[c - 1]
			var from: Vector2 = prev[mini(2, prev.size() - 1)]
			var side: Vector2 = (prev[prev.size() - 1] - prev[0]).orthogonal().normalized() * (1.0 if _fx_rng.randf() < 0.5 else -1.0)
			var to: Vector2 = from + (side * 0.8 + (prev[prev.size() - 1] - from).normalized() * 0.5) * radius * _fx_rng.randf_range(0.28, 0.38)
			_add_crack(_jagged(from, to, 2, radius * 0.08), c + 1)


func _jagged(a: Vector2, b: Vector2, segs: int, wobble: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var perp: Vector2 = (b - a).orthogonal().normalized()
	out.append(a)
	for i in range(1, segs):
		var t: float = float(i) / float(segs) + _fx_rng.randf_range(-0.08, 0.08)
		out.append(a.lerp(b, t) + perp * _fx_rng.randf_range(-wobble, wobble))
	out.append(b)
	return out


func _add_crack(line: PackedVector2Array, stage: int) -> void:
	_crack_lines.append(line)
	var edge := PackedVector2Array(line)
	var nudge := Vector2(-0.8, -0.8) * clampf(radius / 30.0, 0.9, 1.6)
	for i in edge.size():
		edge[i] += nudge
	_crack_edges.append(edge)
	_crack_stage_of.append(stage)


## Crack stage for a hull: 0 above 75 %, then 1, 2, 3 at 75 / 50 / 25 % and under.
static func crack_stage_for(h: int, mh: int) -> int:
	if mh <= 0:
		return 0
	var f: float = float(h) / float(mh)
	var st: int = 0
	for i in CRACK_AT.size():
		if f <= CRACK_AT[i] + 0.0001:
			st = i + 1
	return st


func crack_stage() -> int:
	return _crack_stage


func _process(delta: float) -> void:
	_time += delta
	if not net_puppet:
		position += drift * delta
	rotation += spin_speed * delta
	if _hit_flash > 0.0:
		_hit_flash = max(0.0, _hit_flash - delta * 8.0)
		queue_redraw()
	if _jolt_left > 0.0:
		_jolt_left = maxf(0.0, _jolt_left - delta)
		queue_redraw()
	if net_puppet:
		# The server's hull reaches a puppet through NetClient (hp + queue_redraw):
		# a partner's hits crack it too.
		var st: int = crack_stage_for(hp, max_hp)
		if st > _crack_stage:
			_crack_stage = st
			_stage_beat(Time.get_ticks_msec())
	# Despawn well off-screen on any side (a co-op puppet waits for the server)
	if net_puppet:
		return
	if position.y > _viewport_size.y + 200.0 \
			or position.y < -300.0 \
			or position.x < -300.0 \
			or position.x > _viewport_size.x + 300.0:
		queue_free()


func _draw() -> void:
	if _jolt_left > 0.0:
		# Shake the picture, not the body: collision stays where it is.
		var k: float = _jolt_left / JOLT_SECS
		draw_set_transform((_jolt_dir * JOLT_PX[clampi(size, 0, 2)] * k).rotated(-rotation), 0.0, Vector2.ONE)
	# Body: flash white briefly when hit (the shader adds the cel shade and highlight)
	var body: Color = _rock_color.lerp(Color(1, 1, 1), _hit_flash)
	draw_colored_polygon(_shape_pts, body)
	# Craters: a dark pit with a lit lower lip (light from the top-left)
	for c in _crater_pts:
		draw_circle(c.pos, c.r, _rock_dark)
		draw_circle(c.pos + Vector2(c.r * 0.22, c.r * 0.22), c.r * 0.62, _rock_color * 0.82)
	# Navy outline, closed (bible 1)
	var outline := PackedVector2Array(_shape_pts)
	outline.append(_shape_pts[0])
	draw_polyline(outline, ROCK_OUTLINE, clampf(radius * 0.08, 3.0, 9.0), true)
	# Cracks by damage stage (pre-built, picked by stage; no random here)
	if _crack_stage > 0:
		var w: float = clampf(radius * 0.075, 2.4, 4.5)
		var lite := Color(_rock_color.r * 1.55, _rock_color.g * 1.55, _rock_color.b * 1.5, 0.75)
		var dark := Color(0.07, 0.06, 0.05, 0.92)
		if _crack_stage >= 3:
			lite = Color(CRACK_GLOW, 0.95)
			dark = ROCK_OUTLINE
		for i in _crack_lines.size():
			if _crack_stage_of[i] <= _crack_stage:
				if _crack_stage >= 3:
					draw_polyline(_crack_lines[i], Color(CRACK_GLOW, 0.35), w * 2.6, true)
				draw_polyline(_crack_edges[i], lite, w * 0.55, true)
		for i in _crack_lines.size():
			if _crack_stage_of[i] <= _crack_stage:
				draw_polyline(_crack_lines[i], dark, w, true)


func take_damage(amount: int) -> void:
	if net_puppet:
		_hit_flash = 1.0
		queue_redraw()
		_feel_hit()   # tick; the crack stage follows the server's hull in _process
		Net.report_hit(net_id, amount)
		return
	hp -= amount
	_hit_flash = 1.0
	queue_redraw()
	if hp <= 0:
		GameState.add_score(reward)
		_spawn_burst()
		_maybe_drop_pickup()
		var shake: float = clamp(radius / 12.0, 2.0, 7.0)
		EventBus.screen_shake_requested.emit(shake, 0.18)
		_feel_break()
		queue_free()
	else:
		_feel_hit()


## One hit that did not break the rock: a crack stage crossed is one beat (crunch,
## chips, jolt together); otherwise a very quiet tick, at most one per
## AudioManager.ROCK_TICK_GAP_MS per rock (auto-fire must never buzz).
func _feel_hit() -> void:
	var now: int = Time.get_ticks_msec()
	var st: int = crack_stage_for(hp, max_hp)
	if st > _crack_stage:
		_crack_stage = st
		_stage_beat(now)
		return
	if now - _tick_last_ms >= AudioManager.ROCK_TICK_GAP_MS:
		_tick_last_ms = now
		AudioManager.play_rock_tick(now)


## Crack stage crossed: crunch (a tick on SMALL rocks, which crack on almost every
## hit), chips and dust from the side facing the ship, a small jolt of the rock.
func _stage_beat(now: int) -> void:
	stage_beats += 1
	_tick_last_ms = now
	if size == Size.SMALL:
		AudioManager.play_rock_tick(now)
	else:
		AudioManager.play_rock_crunch(now)
	if _no_screen or SbKit.motion_scale() <= 0.0:
		return
	var dir: Vector2 = Vector2.DOWN
	var ship: Node2D = HitCheck.player(get_tree()) if is_inside_tree() else null
	if ship != null and is_instance_valid(ship):
		var d: Vector2 = ship.global_position - global_position
		if d.length_squared() > 1.0:
			dir = d.normalized()
	_jolt_dir = -dir
	_jolt_left = JOLT_SECS
	queue_redraw()
	var z: int = clampi(size, 0, 2)
	_chip_burst(global_position + dir * radius * 0.8, dir, CHIPS_PER_STAGE[z], DUST_PER_STAGE[z])


## Last hit on MEDIUM and LARGE: the rock streak note (climbs in the music's key
## while rocks break close together), and on LARGE a short freeze.
func _feel_break() -> void:
	if size == Size.SMALL:
		return
	AudioManager.play_rock_last_hit(Time.get_ticks_msec())
	var stop: float = break_stop_secs()
	if stop > 0.0:
		Juice.hit_stop(stop)


## Freeze asked for on this rock's break (0 = none): LARGE only, off with reduce motion.
func break_stop_secs() -> float:
	if size != Size.LARGE or SbKit.motion_scale() <= 0.0:
		return 0.0
	return LARGE_BREAK_STOP_SECS


func _chip_burst(at: Vector2, dir: Vector2, chips: int, dust: int) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var c = null
	if _chip_pool.size() < CHIP_POOL_SIZE:
		c = RockChips.new()
		_chip_pool.append(c)
	else:
		_chip_next = (_chip_next + 1) % CHIP_POOL_SIZE
		c = _chip_pool[_chip_next]
		if c == null or not is_instance_valid(c) or c.is_queued_for_deletion():
			c = RockChips.new()
			_chip_pool[_chip_next] = c
	if c.get_parent() != parent:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
		parent.add_child(c)
	chip_bursts += 1
	last_chips = c
	c.fire(at, dir, chips, dust, _rock_color, radius, _chip_rng)


## CO-OP: the server says this rock broke. Effects only.
func net_kill(mine: bool) -> void:
	if mine:
		GameState.add_score(reward)
	_spawn_burst()
	EventBus.screen_shake_requested.emit(clamp(radius / 12.0, 2.0, 7.0), 0.18)
	if mine:
		_feel_break()
	queue_free()


func _spawn_burst() -> void:
	var burst: EnemyExplosion = EnemyExplosionScript.new()
	burst.position = global_position
	burst.burst_radius = radius * 0.95
	burst.sound = &"rock"
	burst.spark_count = 12 + int(radius / 4.0)
	burst.debris_count = 8 + int(radius / 8.0)
	burst.smoke_count = 6 + int(radius / 10.0)
	burst.base_color = _rock_color
	# The rock breaks into pieces of its own outline (27/11); MegaAsteroid too.
	burst.chunk_count = BREAK_CHUNKS[clampi(size, 0, 2)]
	burst.chunk_outline = _shape_pts
	burst.chunk_rotation = rotation
	get_parent().add_child(burst)
	# Score popup
	var popup: ScorePopup = ScorePopupScript.new()
	popup.amount = reward
	popup.position = global_position + Vector2(0, -radius * 0.4)
	get_parent().add_child(popup)


## Roll for drops independently — coins are common, power/health rare. Larger
## asteroids are juicier so the player has a real reason to focus them down.
func _maybe_drop_pickup() -> void:
	if randf() < money_drop_chance:
		_drop(Pickup.Type.MONEY, money_value)
	var roll: float = randf()
	var pwr_chance: float = power_drop_chance * Pickup.ASTEROID_POWER_DROP_SCALE
	if roll < pwr_chance:
		# Same roll as enemies: capped weapon -> money instead
		var pwr: int = Pickup.roll_power_drop(get_tree())
		if pwr < 0:
			_drop(Pickup.Type.MONEY, money_value)
		else:
			_drop(pwr, 0)
	elif roll < pwr_chance + health_drop_chance:
		_drop(Pickup.Type.HEALTH_SMALL, 0)


func _drop(t: int, mv: int) -> void:
	if t == Pickup.Type.MONEY and Pickup.merge_into_existing(get_tree(), global_position, mv):
		return
	var pickup: Pickup = PickupScript.new()
	pickup.type = t
	if mv > 0:
		pickup.money_value = mv
	pickup.position = global_position + Vector2(randf_range(-10, 10), 0)
	# Deferred: drops usually spawn from inside an area_entered callback
	# (bullet / ram kill), where adding an Area2D trips "Can't change this
	# state while flushing queries".
	get_parent().add_child.call_deferred(pickup)


## A pooled burst of rock chips and dust (27/11). Shared by every rock: one draw
## per frame while it flies, nothing at all when idle. Fixed arrays, no allocation
## per hit; random only from the rock feel RNG it is handed.
class RockChips extends Node2D:
	const MAX_CHIPS: int = 6
	const MAX_DUST: int = 3
	const LIFE: float = 0.34
	static var _tri := PackedVector2Array([Vector2(-1.0, -0.7), Vector2(1.1, -0.4), Vector2(0.1, 1.0)])
	var _t: float = 0.0
	var _chips: int = 0
	var _dust: int = 0
	var _color: Color = Color.GRAY
	var _vel := PackedVector2Array()
	var _rot := PackedFloat32Array()
	var _spin := PackedFloat32Array()
	var _size := PackedFloat32Array()
	var _dvel := PackedVector2Array()
	var _dsize := PackedFloat32Array()

	func _init() -> void:
		_vel.resize(MAX_CHIPS)
		_rot.resize(MAX_CHIPS)
		_spin.resize(MAX_CHIPS)
		_size.resize(MAX_CHIPS)
		_dvel.resize(MAX_DUST)
		_dsize.resize(MAX_DUST)
		visible = false
		set_process(false)

	func fire(at: Vector2, dir: Vector2, chips: int, dust: int, color: Color, rock_r: float, rng: RandomNumberGenerator) -> void:
		global_position = at
		_t = 0.0
		_chips = mini(chips, MAX_CHIPS)
		_dust = mini(dust, MAX_DUST)
		_color = Color(color.r * 1.15, color.g * 1.15, color.b * 1.1)
		var base: float = clampf(rock_r * 0.13, 3.5, 7.0)
		for i in _chips:
			var a: float = dir.angle() + rng.randf_range(-0.9, 0.9)
			_vel[i] = Vector2(cos(a), sin(a)) * rng.randf_range(120.0, 260.0)
			_rot[i] = rng.randf() * TAU
			_spin[i] = rng.randf_range(-16.0, 16.0)
			_size[i] = base * rng.randf_range(0.7, 1.25)
		for i in _dust:
			var a2: float = dir.angle() + rng.randf_range(-0.7, 0.7)
			_dvel[i] = Vector2(cos(a2), sin(a2)) * rng.randf_range(30.0, 70.0)
			_dsize[i] = base * rng.randf_range(1.3, 2.1)
		visible = true
		set_process(true)
		queue_redraw()

	func busy() -> bool:
		return is_processing()

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			visible = false
			set_process(false)
			return
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(_t / LIFE, 0.0, 1.0)
		var travel: float = _t * (1.0 - 0.5 * k)   # eases out
		for i in _dust:
			var dc := Color(_color.r * 0.8, _color.g * 0.8, _color.b * 0.8, 0.45 * (1.0 - k))
			draw_circle(_dvel[i] * travel, _dsize[i] * (0.7 + 0.8 * k), dc)
		var cc := Color(_color.r, _color.g, _color.b, 1.0 - k * k)
		for i in _chips:
			var s: float = _size[i] * (1.0 - 0.45 * k)
			draw_set_transform(_vel[i] * travel, _rot[i] + _spin[i] * _t, Vector2(s, s))
			draw_colored_polygon(_tri, cc)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
