extends Node2D
class_name EnemyExplosion
## Procedural enemy death burst.
## Layered particle effect: white flash → color-shifting fire core → expanding
## shockwave ring → sparks with trails → drifting smoke puffs → spinning debris.
## All values scale from `burst_radius`, set by the spawner to match enemy size.

@export var burst_radius: float = 40.0
@export var lifetime: float = 0.7
@export var base_color: Color = Color(1.0, 0.6, 0.2)
@export var spark_count: int = 14
@export var smoke_count: int = 5
@export var debris_count: int = 6
## Sound that goes with this burst. &"auto" picks small / medium / large from
## burst_radius; &"rock" for asteroids; &"part" for a boss part; &"none" when the
## caller plays its own sound (a boss death spawns five bursts and one boom).
var sound: StringName = &"auto"
## Added to the sound's volume, e.g. a negative value for a partner's kill.
var sound_gain_db: float = 0.0
## Rocks only (27/11): the break throws this many pieces cut from the rock's own
## outline (`chunk_outline`, local space, turned by `chunk_rotation`), in
## `base_color`, that tumble out and fade on top of the small debris. 0 = none.
## Drawn from their own RNG: the global draws above stay exactly as they were.
var chunk_count: int = 0
var chunk_outline: PackedVector2Array = PackedVector2Array()
var chunk_rotation: float = 0.0
static var _chunk_rng := RandomNumberGenerator.new()
var _chunk_polys: Array[PackedVector2Array] = []   ## closed outline, around its own centre
var _chunk_dirs: Array[Vector2] = []
var _chunk_dist: Array[float] = []
var _chunk_spin: Array[float] = []
var _chunk_start: Array[float] = []    ## distance from the centre where the piece sat

var _time: float = 0.0

# Per-instance randomness — set in _ready so each explosion has its own personality
var _size_jitter: float = 1.0       ## Multiplier on burst_radius (0.85..1.20)
var _life_jitter: float = 1.0       ## Multiplier on lifetime (0.85..1.15)
var _color_shift: float = 0.0       ## Hue offset for the fire core (-0.06..0.06)
var _ring_speed_mul: float = 1.0    ## Shockwave expansion variation
var _rotation_offset: float = 0.0   ## Whole-burst rotation so silhouettes don't repeat
var _asymmetry: Vector2 = Vector2.ZERO  ## Slight directional bias (off-center pop)
# Luck of the draw (20/11): each burst rolls for extras, so a row of kills
# never looks like the same stamp five times.
var _double_ring: bool = false      ## A second, slower shockwave
var _ray_count: int = 0             ## Long bright rays through the core (0 = none)
var _ray_len: float = 0.0
var _hot: bool = false              ## Rare white-blue "critical" pop: bigger and brighter
var _after_offsets: Array[Vector2] = []   ## Small follow-up pops (bigger bursts only)
var _after_starts: Array[float] = []      ## When each starts, as a fraction of lifetime
var _after_radii: Array[float] = []

# Sparks: bright streaks that fly out fast and fade
var _spark_dirs: Array[Vector2] = []
var _spark_speeds: Array[float] = []

# Smoke puffs: dark circles that drift slowly and linger
var _smoke_dirs: Array[Vector2] = []
var _smoke_speeds: Array[float] = []
var _smoke_sizes: Array[float] = []

# Debris chunks: rotating rectangles with their own velocity
var _debris_dirs: Array[Vector2] = []
var _debris_speeds: Array[float] = []
var _debris_sizes: Array[float] = []
var _debris_rot: Array[float] = []
var _debris_spin: Array[float] = []


func _ready() -> void:
	if sound != &"none":
		AudioManager.play_explosion(sound, burst_radius, sound_gain_db)
	# Roll personality for this specific burst
	_size_jitter = randf_range(0.8, 1.4)
	_life_jitter = randf_range(0.85, 1.3)
	_hot = randf() < 0.1
	if _hot:
		_size_jitter *= 1.25
	_double_ring = _hot or randf() < 0.35
	if _hot or randf() < 0.3:
		_ray_count = 4 + randi() % 4
		_ray_len = randf_range(1.5, 2.3)
	if burst_radius >= 34.0:
		for i in randi() % 3:
			_after_offsets.append(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * burst_radius * 0.9)
			_after_starts.append(randf_range(0.15, 0.45))
			_after_radii.append(burst_radius * randf_range(0.25, 0.45))
	_color_shift = randf_range(-0.06, 0.06)
	_ring_speed_mul = randf_range(0.85, 1.20)
	_rotation_offset = randf() * TAU
	_asymmetry = Vector2(randf_range(-0.15, 0.15), randf_range(-0.15, 0.15)) * burst_radius
	burst_radius *= _size_jitter
	lifetime *= _life_jitter
	# Particle counts also get a small ±25% jitter so density varies
	spark_count = max(4, int(spark_count * randf_range(0.9, 1.6)))
	debris_count = max(2, int(debris_count * randf_range(0.75, 1.25)))
	smoke_count = max(2, int(smoke_count * randf_range(0.75, 1.25)))

	_spark_dirs.resize(spark_count)
	_spark_speeds.resize(spark_count)
	for i in spark_count:
		var a: float = _rotation_offset + randf() * TAU
		_spark_dirs[i] = Vector2(cos(a), sin(a))
		_spark_speeds[i] = randf_range(burst_radius * 2.6, burst_radius * 6.0)

	_smoke_dirs.resize(smoke_count)
	_smoke_speeds.resize(smoke_count)
	_smoke_sizes.resize(smoke_count)
	for i in smoke_count:
		var a2: float = _rotation_offset + randf() * TAU
		_smoke_dirs[i] = Vector2(cos(a2), sin(a2))
		_smoke_speeds[i] = randf_range(burst_radius * 0.3, burst_radius * 1.1)
		_smoke_sizes[i] = randf_range(burst_radius * 0.40, burst_radius * 0.85)

	_debris_dirs.resize(debris_count)
	_debris_speeds.resize(debris_count)
	_debris_sizes.resize(debris_count)
	_debris_rot.resize(debris_count)
	_debris_spin.resize(debris_count)
	for i in debris_count:
		var a3: float = _rotation_offset + randf() * TAU
		_debris_dirs[i] = Vector2(cos(a3), sin(a3))
		_debris_speeds[i] = randf_range(burst_radius * 1.5, burst_radius * 3.8)
		_debris_sizes[i] = randf_range(burst_radius * 0.08, burst_radius * 0.22)
		_debris_rot[i] = randf() * TAU
		_debris_spin[i] = randf_range(-14.0, 14.0)

	if chunk_count > 0 and chunk_outline.size() >= chunk_count * 2:
		_build_chunks()


## Cuts the outline into `chunk_count` wedges from a point near the middle.
func _build_chunks() -> void:
	var n: int = chunk_outline.size()
	var r: float = 0.0
	for p in chunk_outline:
		r = maxf(r, p.length())
	var core := Vector2(_chunk_rng.randf_range(-0.12, 0.12), _chunk_rng.randf_range(-0.12, 0.12)) * r
	var off: int = _chunk_rng.randi_range(0, n - 1)
	for c in chunk_count:
		var i0: int = off + c * n / chunk_count
		var i1: int = off + (c + 1) * n / chunk_count
		var pts := PackedVector2Array([core])
		for i in range(i0, i1 + 1):
			pts.append(chunk_outline[posmod(i, n)])
		var mid := Vector2.ZERO
		for p in pts:
			mid += p
		mid /= float(pts.size())
		var poly := PackedVector2Array()
		for p in pts:
			poly.append(((p - mid) * 0.9).rotated(chunk_rotation))
		poly.append(poly[0])
		_chunk_polys.append(poly)
		var d: Vector2 = mid.rotated(chunk_rotation)
		_chunk_dirs.append(d.normalized() if d.length_squared() > 0.01 else Vector2.UP.rotated(TAU * c / chunk_count))
		# start where the piece sat in the rock, then fly out
		_chunk_dist.append(_chunk_rng.randf_range(0.9, 1.6) * r)
		_chunk_spin.append(_chunk_rng.randf_range(2.0, 6.0) * (1.0 if _chunk_rng.randf() < 0.5 else -1.0))
		_chunk_start.append(d.length())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= lifetime:
		queue_free()


func _draw() -> void:
	var t: float = clamp(_time / lifetime, 0.0, 1.0)
	var inv: float = 1.0 - t

	# Center offset so the burst isn't perfectly symmetrical
	var oc: Vector2 = _asymmetry

	# 0. Smoke puffs (art round: drawn first, BEHIND the fire, so they never read as holes in it)
	for i in smoke_count:
		var dir2: Vector2 = _smoke_dirs[i]
		var dist2: float = _smoke_speeds[i] * t
		var pos2: Vector2 = dir2 * dist2
		var size2: float = _smoke_sizes[i] * (0.5 + t * 0.7)
		var smoke_alpha: float = inv * 0.40
		# Art round: navy smoke (bible palette), never brown
		var sc := Color(PAL_SMOKE, smoke_alpha * 0.9)
		draw_circle(pos2, size2, sc)

	# 1. Initial white-hot flash — peaks in the first ~10% of life, then dies fast
	var flash_t: float = clamp(_time / (lifetime * 0.12), 0.0, 1.0)
	var flash_alpha: float = (1.0 - flash_t) * 0.95
	if flash_alpha > 0.01:
		var flash_r: float = burst_radius * (0.4 + flash_t * 0.9)
		draw_circle(oc, flash_r * 1.4, Color(1, 1, 1, flash_alpha * 0.35))
		draw_circle(oc, flash_r, Color(1, 1, 1, flash_alpha))

	# 2. Fire core — color-shifts white → yellow → orange → red → dark, shrinking
	var core_r: float = burst_radius * (0.5 + ease(t, 0.4) * 0.9) * (1.0 - t * 0.4)
	var core_color: Color = _fire_color(t)
	# Apply per-instance hue jitter — pushes color slightly redder or yellower
	core_color.r = clamp(core_color.r + _color_shift, 0.0, 1.0)
	core_color.g = clamp(core_color.g - _color_shift * 0.5, 0.0, 1.0)
	if _hot:
		# Critical pop: the core runs white-blue for the first half
		core_color = core_color.lerp(Color(0.75, 0.9, 1.0), clamp(1.0 - t * 2.0, 0.0, 1.0))
	# Art round: an orange rim around an opaque core (cel: flat bands, not a see-through disc)
	draw_circle(oc, core_r * 1.3, Color(PAL_ORANGE.lerp(PAL_RED, t), inv * 0.75))
	draw_circle(oc, core_r, Color(core_color.r, core_color.g, core_color.b, inv))
	# Art round (28/11): a hard-edged bright inner core (cel look): yellow, white-hot at first
	var hot_k: float = clampf(1.0 - t * 1.6, 0.0, 1.0)
	if hot_k > 0.0:
		var inner: Color = PAL_YELLOW.lerp(Color(1, 1, 1), clampf(1.0 - t * 4.0, 0.0, 1.0))
		draw_circle(oc + Vector2(-core_r * 0.12, -core_r * 0.12), core_r * (0.35 + 0.25 * hot_k), Color(inner, hot_k * 0.95))

	# 3. Expanding shockwave ring — thin bright arc that races outward
	var ring_r: float = burst_radius * (0.4 + ease(t, 0.25) * 1.6) * _ring_speed_mul
	var ring_alpha: float = inv * 0.7
	draw_arc(oc, ring_r, 0.0, TAU, 32, Color(1.0, 0.95, 0.7, ring_alpha), 2.5 + 3.0 * inv * inv, true)
	if _double_ring:
		var ring2_r: float = burst_radius * (0.2 + ease(t, 0.5) * 1.15) * _ring_speed_mul
		draw_arc(oc, ring2_r, 0.0, TAU, 28, Color(1.0, 0.8, 0.45, ring_alpha * 0.6), 2.0, true)

	# 3b. Rays: long bright spokes that flare and vanish in the first third
	if _ray_count > 0 and t < 0.35:
		var ray_a: float = 1.0 - t / 0.35
		var reach: float = burst_radius * _ray_len * ease(t / 0.35, 0.35)
		for i in _ray_count:
			var ang: float = _rotation_offset + TAU * float(i) / float(_ray_count)
			var d: Vector2 = Vector2(cos(ang), sin(ang))
			draw_line(oc + d * burst_radius * 0.2, oc + d * reach, Color(1.0, 0.97, 0.8, ray_a * 0.85), 3.0 * ray_a + 0.5)

	# 3c. Follow-up pops: small secondary blasts a beat later, off to the side
	for i in _after_offsets.size():
		var lt: float = (t - _after_starts[i]) / 0.3
		if lt <= 0.0 or lt >= 1.0:
			continue
		var pr: float = _after_radii[i] * (0.4 + ease(lt, 0.4) * 0.9)
		var pa: float = 1.0 - lt
		draw_circle(_after_offsets[i], pr * 1.3, Color(1.0, 0.7, 0.25, pa * 0.35))
		draw_circle(_after_offsets[i], pr, Color(1.0, 0.9, 0.55, pa * 0.9))
		draw_arc(_after_offsets[i], pr * 1.6, 0.0, TAU, 20, Color(1.0, 0.95, 0.7, pa * 0.6), 1.5, true)

	# 3d. Rock pieces (rocks only): the rock comes apart instead of blowing up
	if not _chunk_polys.is_empty():
		var fade: float = clampf((1.0 - t) / 0.45, 0.0, 1.0)
		var fill := Color(base_color.r, base_color.g, base_color.b, fade)
		var rim := Color(PAL_NAVY, 0.9 * fade)
		var sc: float = 1.0 - 0.25 * t
		for i in _chunk_polys.size():
			var poly: PackedVector2Array = _chunk_polys[i]
			var pos: Vector2 = _chunk_dirs[i] * (_chunk_start[i] + _chunk_dist[i] * ease(t, 0.5))
			draw_set_transform(pos, _chunk_spin[i] * _time, Vector2(sc, sc))
			draw_colored_polygon(poly, fill)
			draw_polyline(poly, rim, 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Sparks — bright streaks with trails. Drawn as a line from past pos to current pos.
	for i in spark_count:
		var dir: Vector2 = _spark_dirs[i]
		var dist: float = _spark_speeds[i] * ease(t, 0.5)
		var pos: Vector2 = dir * dist
		var trail_len: float = burst_radius * 0.35 * (1.0 - t)
		var tail: Vector2 = pos - dir * trail_len
		var spark_color := Color(1.0, lerp(0.95, 0.5, t), lerp(0.6, 0.1, t), inv)
		draw_line(tail, pos, spark_color, 2.0)
		draw_circle(pos, 1.6 * inv + 0.4, Color(1, 1, 1, inv))


	# 6. Debris chunks — small rectangles that fly out and spin, lit by remaining fire
	for i in debris_count:
		var dir3: Vector2 = _debris_dirs[i]
		var dist3: float = _debris_speeds[i] * ease(t, 0.6)
		var pos3: Vector2 = dir3 * dist3
		var size3: float = _debris_sizes[i] * (1.0 - t * 0.5)
		var rot: float = _debris_rot[i] + _debris_spin[i] * _time
		# Art round: angular hot shards (orange, then red) with a navy rim instead of brown squares;
		# never round or gold, so a chunk never reads as a coin (art review)
		var dc: Color = PAL_ORANGE.lerp(PAL_RED, clampf(t * 1.4, 0.0, 1.0))
		var shard := PackedVector2Array([pos3 + Vector2(cos(rot), sin(rot)) * size3 * 1.25,
			pos3 + Vector2(cos(rot + 2.3), sin(rot + 2.3)) * size3 * 0.8,
			pos3 + Vector2(cos(rot + 3.9), sin(rot + 3.9)) * size3 * 0.7])
		var rim_s := shard.duplicate()
		rim_s.append(shard[0])
		draw_polyline(rim_s, Color(PAL_NAVY, inv * 0.85), 2.5, true)
		draw_colored_polygon(shard, Color(dc, inv))


## Art round (28/11): the game's palette only (bible 3): white -> #FFD23F -> #FF8A1F -> torpedo red
## #D7263D as it fades. No brown, no dark red.
const PAL_YELLOW := Color(1.0, 0.824, 0.247)
const PAL_ORANGE := Color(1.0, 0.541, 0.122)
const PAL_RED := Color(0.843, 0.149, 0.239)
const PAL_NAVY := Color(0.055, 0.063, 0.188)
const PAL_SMOKE := Color(0.16, 0.18, 0.38)


## Color shift for the fire core through the explosion's life.
func _fire_color(t: float) -> Color:
	if t < 0.25:
		return Color(1, 1, 1).lerp(PAL_YELLOW, t / 0.25)          # white → yellow
	elif t < 0.55:
		return PAL_YELLOW.lerp(PAL_ORANGE, (t - 0.25) / 0.30)     # yellow → orange
	return PAL_ORANGE.lerp(PAL_RED, (t - 0.55) / 0.45)            # orange → red, fading


## Draws a square rotated around its center.
func _draw_rotated_square(center: Vector2, half_size: float, rot: float, color: Color) -> void:
	var c: float = cos(rot)
	var s: float = sin(rot)
	var p: PackedVector2Array = PackedVector2Array([
		center + Vector2( half_size * c - half_size * s,  half_size * s + half_size * c),
		center + Vector2(-half_size * c - half_size * s, -half_size * s + half_size * c),
		center + Vector2(-half_size * c + half_size * s, -half_size * s - half_size * c),
		center + Vector2( half_size * c + half_size * s,  half_size * s - half_size * c),
	])
	draw_colored_polygon(p, color)
