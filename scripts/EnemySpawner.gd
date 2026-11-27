extends Node
class_name EnemySpawner
## Spawns waves of enemies based on the current level's data from Levels.gd.
## Each wave is built procedurally: pick a random size, then sample enemies
## from the level's enemy pool and spread them across the formation.

const EnemyScript := preload("res://scripts/Enemy.gd")
const PickupScript := preload("res://scripts/Pickup.gd")
const BossScript := preload("res://scripts/Boss.gd")
const StarbaseScript := preload("res://scripts/Starbase.gd")
const AsteroidScript := preload("res://scripts/Asteroid.gd")

@export var first_spawn_delay: float = 3.0   ## Pre-roll between waves at level start
@export var x_jitter_range: float = 0.12     ## Random horizontal shift applied to whole formations
## Average seconds between asteroid spawns. Each asteroid is rolled
## independently of waves so the rocks add ambient pressure.
@export var asteroid_interval_min: float = 4.5
@export var asteroid_interval_max: float = 9.0
## While a boss is alive, a wave is at most this many ships.
const BOSS_WAVE_MAX: int = 2

var _viewport_size: Vector2
var _timer: float = 0.0
var _mission_time: float = 0.0
var _level_data: Dictionary = {}
## Mutable copy of the level's spawn_interval — Levels.get_level may return
## a read-only dictionary, so we can't write back into _level_data.
var _spawn_interval: float = 3.0

# Guarantees at least one POWER pickup per stage. Picks a random moment in
# the middle 60% of the level and force-drops one from the top of the screen
# if it hasn't fired yet.
var _guaranteed_power_time: float = -1.0
var _guaranteed_power_dropped: bool = false
var _guaranteed_power_enabled: bool = false
# Weapon-change drop — appears every 3 levels at a random moment, so the player
# routinely sees their other weapon options without being overwhelmed.
var _weapon_change_time: float = -1.0
var _weapon_change_dropped: bool = false
var _weapon_change_enabled: bool = false

# LIFE pickup — very rare. Each stage rolls once; on success it drops at a
# random time in the middle 60% of the level. Skipped on stages 1-2 so the
# first encounter feels exceptional, and never on a boss stage (already busy).
var _life_time: float = -1.0
var _life_dropped: bool = false
var _life_enabled: bool = false

# SIDEKICK pickup — even rarer than LIFE. Same per-stage roll pattern.
var _sidekick_time: float = -1.0
var _sidekick_dropped: bool = false
var _sidekick_enabled: bool = false

# Boss — spawned partway into a level if Levels.gd marks it as has_boss.
# Regular enemies keep spawning before, during, and after so the player still
# has pickup fodder, but while the boss is alive waves cap at BOSS_WAVE_MAX
# and the gap stretches to max(_spawn_interval * 3, 9s).
var _boss_spawn_time: float = -1.0
var _boss_spawned: bool = false
var _boss_enabled: bool = false
var _boss_type_idx: int = 0
## Mid-sector mini-boss (Levels.gd `mini_boss`): an old boss returns. Waves
## thin out while it lives and the sector cannot end until it dies.
var _mini_cfg: Dictionary = {}
var _mini_time: float = -1.0
var _mini_spawned: bool = false
var _mini_boss: Node = null
## Bosses still to enter, in order. Each is {type, name, hp_scale}. A stage
## with an escort_boss has two entries; the next one enters
## BOSS_FOLLOWUP_DELAY seconds after the previous boss dies.
var _boss_queue: Array = []
var _boss_followup_timer: float = -1.0
var _bosses_spawned: int = 0
var _ends_on_boss: bool = false
const BOSS_FOLLOWUP_DELAY: float = 3.5

# Asteroid drift — independent timer. Rocks start showing up at sector 2 so
# the very first stage stays a clean introduction. Cadence tightens slightly
# in late sectors via the timer roll below.
var _asteroid_timer: float = 0.0
var _asteroids_enabled: bool = false

# Meteor showers + mega asteroid (Levels.METEOR_SHOWERS / MEGA_ASTEROIDS).
const SHOWER_WARN_SECS: float = 2.3   ## = ALERT_SECS
var _shower_times: Array = []       ## Pending start times (s), soonest first
var _shower_left: float = 0.0       ## Seconds of rain left (> 0 = raining)
var _shower_warn: float = 0.0       ## Warning countdown before the rain
var _shower_tick: float = 0.0
var _shower_angle: float = 0.0      ## Radians off straight down, per shower
var _mega_time: float = -1.0
var _mega_spawned: bool = false
var _mega_warn: float = -1.0       ## Alert countdown before the mega enters
var _warning: CanvasLayer = null

# Starbase — friendly shop. Random chance every level to roll one in mid-stage,
# but never on a boss stage (the player is busy enough). Skipping early levels
# so the first encounter is exciting rather than guaranteed.
var _starbase_time: float = -1.0
var _starbase_spawned: bool = false
var _starbase_enabled: bool = false


func _ready() -> void:
	_viewport_size = get_viewport().get_visible_rect().size
	_timer = first_spawn_delay
	_level_data = Levels.get_level(GameState.current_level)
	_spawn_interval = float(_level_data.get("spawn_interval", 3.0))
	# Guaranteed power-up drop only every other stage now (was every stage —
	# combined with enemy drops + shop it was overwhelming the upgrade pacing).
	var dur: float = float(_level_data.get("duration", 60.0))
	_guaranteed_power_enabled = (GameState.current_level % 2 == 0)
	if _guaranteed_power_enabled:
		_guaranteed_power_time = GameRng.randf_range(dur * 0.20, dur * 0.80)
	# Weapon-change drop every 3rd stage so the player still sees their other
	# weapon options without flooding the field with goodies.
	_weapon_change_enabled = (GameState.current_level % 3 == 1)
	if _weapon_change_enabled:
		_weapon_change_time = GameRng.randf_range(dur * 0.30, dur * 0.70)
	# Rare LIFE drop — ~12% chance per stage from level 3 onward, never on a
	# boss stage. Tied to a single random moment in the middle of the stage.
	var has_boss_now: bool = bool(_level_data.get("has_boss", false))
	if not has_boss_now and GameState.current_level >= 3 and GameRng.randf() < 0.12:
		_life_enabled = true
		_life_time = GameRng.randf_range(dur * 0.30, dur * 0.70)
	# SIDEKICK drop — was ~8% from level 4 onward, bumped to ~22% from level 3
	# onward. Sidekick is the more interesting friendly buff so we want the
	# player to actually see it land in most runs (not once a session).
	if not has_boss_now and GameState.current_level >= 3 and GameRng.randf() < 0.22:
		_sidekick_enabled = true
		_sidekick_time = GameRng.randf_range(dur * 0.30, dur * 0.70)
	# Boss setup — appears about 35% of the way in so the player has time to warm
	# up and the regular spawn cadence is established before the encounter.
	_boss_enabled = bool(_level_data.get("has_boss", false))
	_ends_on_boss = bool(_level_data.get("ends_on_boss", false))
	if _boss_enabled:
		_boss_type_idx = int(_level_data.get("boss_type", 0))
		_boss_spawn_time = dur * 0.35
		_boss_queue.clear()
		var escort: Dictionary = _level_data.get("escort_boss", {})
		if not escort.is_empty():
			_boss_queue.append({"type": int(escort.get("type", 0)), "name": str(escort.get("name", "")),
					"hp_scale": float(escort.get("hp_scale", 1.0))})
		_boss_queue.append({"type": _boss_type_idx, "name": "", "hp_scale": 1.0})
	else:
		_mini_cfg = _level_data.get("mini_boss", {})
		if not _mini_cfg.is_empty():
			_mini_time = dur * float(_mini_cfg.get("at", 0.5))
	# Starbase — normally never on boss stages, ~45% chance otherwise from
	# level 2 onward. BUT we always guarantee a shop on the stage immediately
	# preceding a boss so the player can stock up. This guarantee even
	# overrides the "no shop on boss stages" rule for back-to-back boss
	# stages (sectors 18→19, 19→20) — otherwise the player would face two
	# bosses in a row with zero re-stock.
	var next_is_boss: bool = bool(Levels.get_level(GameState.current_level + 1).get("has_boss", false))
	if next_is_boss:
		_starbase_enabled = true
		_starbase_time = GameRng.randf_range(dur * 0.30, dur * 0.65)
	elif not _boss_enabled and GameState.current_level >= 2:
		if GameRng.randf() < 0.45:
			_starbase_enabled = true
			_starbase_time = GameRng.randf_range(dur * 0.30, dur * 0.65)
	# Asteroids — enabled from sector 2 onward, never on boss stages (the
	# screen is busy enough). First rock takes a beat to show up.
	_asteroids_enabled = (GameState.current_level >= 2 and not _boss_enabled)
	if _asteroids_enabled:
		_asteroid_timer = GameRng.randf_range(6.0, 12.0)
	if not _boss_enabled:
		for at in Levels.meteor_showers(GameState.current_level):
			_shower_times.append(dur * float(at))
		_shower_times.sort()
		var mega_at: float = Levels.mega_asteroid_at(GameState.current_level)
		if mega_at >= 0.0:
			_mega_time = dur * mega_at
	print("EnemySpawner _ready: level=", GameState.current_level,
			" name=", _level_data.get("name", "?"),
			" pool=", _level_data.get("enemy_pool", []))


func _process(delta: float) -> void:
	_mission_time += delta
	_timer -= delta
	if _timer <= 0.0:
		_timer = _boss_wave_interval() if _boss_phase() else _spawn_interval
		if not shower_active():   # the rain IS the wave
			_spawn_wave()
	_process_shower(delta)
	if _mega_time >= 0.0 and not _mega_spawned and _mega_warn < 0.0 and _mission_time >= _mega_time and not _mini_alive() and not shower_active():
		_mega_warn = ALERT_SECS
		_show_warning(tr("MEGA ASTEROID INBOUND"))
	elif _mega_warn >= 0.0:
		_mega_warn -= delta
		if _mega_warn < 0.0:
			_spawn_mega_asteroid()
	if _guaranteed_power_enabled and not _guaranteed_power_dropped and _mission_time >= _guaranteed_power_time:
		_drop_guaranteed_power()
	if _weapon_change_enabled and not _weapon_change_dropped and _mission_time >= _weapon_change_time:
		_drop_weapon_change()
	if _life_enabled and not _life_dropped and _mission_time >= _life_time:
		_drop_life()
	if _sidekick_enabled and not _sidekick_dropped and _mission_time >= _sidekick_time:
		_drop_sidekick()
	if _boss_enabled and not _boss_spawned and _mission_time >= _boss_spawn_time:
		_spawn_boss()
	elif not _mini_cfg.is_empty() and not _mini_spawned and _mission_time >= _mini_time:
		_spawn_mini_boss()
	elif _boss_spawned and not _boss_queue.is_empty():
		# A boss fell and another is queued: short beat, then the next enters.
		if get_tree().get_nodes_in_group(&"bosses").is_empty():
			if _boss_followup_timer < 0.0:
				_boss_followup_timer = BOSS_FOLLOWUP_DELAY
			else:
				_boss_followup_timer -= delta
				if _boss_followup_timer <= 0.0:
					_boss_followup_timer = -1.0
					_spawn_boss()
	if _starbase_enabled and not _starbase_spawned and _mission_time >= _starbase_time:
		_spawn_starbase()
	if _asteroids_enabled and not _mini_alive() and not shower_active():   # no strays during a mini-boss or a shower
		_asteroid_timer -= delta
		if _asteroid_timer <= 0.0:
			_spawn_asteroid()
			# Late sectors roll a tighter cadence so the rocks become a real threat.
			var lvl_t: float = clamp(float(GameState.current_level - 1) / 19.0, 0.0, 1.0)
			var lo: float = lerp(asteroid_interval_min, asteroid_interval_min * 0.55, lvl_t)
			var hi: float = lerp(asteroid_interval_max, asteroid_interval_max * 0.55, lvl_t)
			_asteroid_timer = GameRng.randf_range(lo, hi)


## Force-drops a POWER pickup from the top of the screen so every level
## delivers at least one weapon upgrade chance even if RNG is unkind. Picks
## a random weapon-specific variant so the slots level over time even on a
## starvation-RNG run.
func _drop_guaranteed_power() -> void:
	_guaranteed_power_dropped = true
	var pickup: Pickup = PickupScript.new()
	var v: int = GameRng.randi() % 3
	var pwr: int = Pickup.Type.POWER_PHASER
	if v == 1:
		pwr = Pickup.Type.POWER_BEAM
	elif v == 2:
		pwr = Pickup.Type.POWER_MISSILE
	pickup.type = pwr
	var x: float = GameRng.randf_range(_viewport_size.x * 0.20, _viewport_size.x * 0.80)
	pickup.position = Vector2(x, -40.0)
	get_parent().add_child(pickup)
	if OS.is_debug_build():
		print("Guaranteed POWER drop (variant ", pwr, ") at x=", x)


## WEAPON_CHANGE pickup is gone — the player switches weapons manually with
## the middle mouse button now. This stub stays so the timer hook in
## _process can still call it without crashing; it just no-ops.
func _drop_weapon_change() -> void:
	_weapon_change_dropped = true


## Force-drops a rare LIFE pickup. Doesn't always trigger — gated by per-stage
## chance in _ready, so the player encounters one only every several stages.	
func _drop_life() -> void:
	_life_dropped = true
	var pickup: Pickup = PickupScript.new()
	pickup.type = Pickup.Type.LIFE
	var x: float = GameRng.randf_range(_viewport_size.x * 0.25, _viewport_size.x * 0.75)
	pickup.position = Vector2(x, -40.0)
	get_parent().add_child(pickup)
	if OS.is_debug_build():
		print("Rare LIFE drop at x=", x)


## Force-drops a rare SIDEKICK pickup from the top of the screen.
func _drop_sidekick() -> void:
	_sidekick_dropped = true
	var pickup: Pickup = PickupScript.new()
	pickup.type = Pickup.Type.SIDEKICK
	var x: float = GameRng.randf_range(_viewport_size.x * 0.25, _viewport_size.x * 0.75)
	pickup.position = Vector2(x, -40.0)
	get_parent().add_child(pickup)
	if OS.is_debug_build():
		print("Rare SIDEKICK drop at x=", x)


## Spawns a friendly starbase that drifts down from above.
func _spawn_starbase() -> void:
	_starbase_spawned = true
	var sb: Starbase = StarbaseScript.new()
	sb.position = Vector2(GameRng.randf_range(_viewport_size.x * 0.30, _viewport_size.x * 0.70), -160.0)
	get_parent().add_child(sb)
	print("STARBASE spawned at x=", sb.position.x)


## Spawns the level's boss centered above the playfield. Regular waves continue
## in the background — the boss is layered on top, not a replacement — but
## while it lives, waves cap at BOSS_WAVE_MAX and fire at most every
## max(_spawn_interval * 3, 9) seconds. After it dies the base cadence returns.
func _spawn_boss() -> void:
	_boss_spawned = true
	var entry: Dictionary = _boss_queue.pop_front() if not _boss_queue.is_empty() else {"type": _boss_type_idx, "name": "", "hp_scale": 1.0}
	_bosses_spawned += 1
	var boss: Boss = BossScript.new()
	boss.type = clamp(int(entry.get("type", _boss_type_idx)), 0, Boss.Type.size() - 1)
	boss.name_override = str(entry.get("name", ""))
	boss.hp_scale = float(entry.get("hp_scale", 1.0))
	boss.position = Vector2(_viewport_size.x * 0.5, -120.0)
	get_parent().add_child(boss)
	EventBus.boss_spawned.emit(boss)
	# Push the next wave out so fodder does not land on the boss entrance.
	_timer = max(_timer, _boss_wave_interval())
	print("BOSS spawned: type=", boss.type, " name=", boss.boss_name, " hp=", boss.max_hp,
			" queued=", _boss_queue.size(), " — fodder <=", BOSS_WAVE_MAX, " every ", _boss_wave_interval(), "s")


## An already-beaten boss returns mid-sector at a fraction of its size and HP.
func _spawn_mini_boss() -> void:
	_mini_spawned = true
	var boss: Boss = BossScript.new()
	boss.type = clamp(int(_mini_cfg.get("type", 0)), 0, Boss.Type.size() - 1)
	boss.mini = true
	boss.hp_scale = float(_mini_cfg.get("hp_scale", 0.5))
	boss.name_override = str(_mini_cfg.get("name", ""))
	boss.position = Vector2(_viewport_size.x * 0.5, -120.0)
	get_parent().add_child(boss)
	_mini_boss = boss
	EventBus.boss_spawned.emit(boss)
	_timer = max(_timer, _boss_wave_interval())
	print("MINI-BOSS spawned: type=", boss.type, " name=", boss.boss_name, " hp=", boss.max_hp)


func _mini_alive() -> bool:
	return _mini_boss != null and is_instance_valid(_mini_boss) and not _mini_boss.is_queued_for_deletion()


## True while a boss is on screen or the next queued boss is about to enter:
## waves stay small and slow for the whole encounter, including the beat
## between an escort and the main boss.
func _boss_phase() -> bool:
	if _mini_alive():
		return true
	if not _boss_spawned:
		return false
	return not _boss_queue.is_empty() or not get_tree().get_nodes_in_group(&"bosses").is_empty()


## True once every boss of this stage has entered and died. Stages without a
## boss report true so Main can treat the timer as the only gate.
func boss_sequence_done() -> bool:
	if not _boss_enabled:
		# A mini-boss that has entered must die before the timer can end the sector
		return not _mini_alive()
	if not _boss_spawned or not _boss_queue.is_empty():
		return false
	return get_tree().get_nodes_in_group(&"bosses").is_empty()


## Finale rule: the stage ends as soon as the last boss dies.
func ends_on_boss() -> bool:
	return _ends_on_boss


func bosses_spawned() -> int:
	return _bosses_spawned


## Spawns a single drifting asteroid. Size weights shift toward bigger rocks
## in late sectors so the player isn't just shrugging off small chunks at L20.
func _spawn_asteroid() -> void:
	var roll: float = GameRng.randf()
	var size_pick: int = AsteroidScript.Size.SMALL
	var lvl_t: float = clamp(float(GameState.current_level - 1) / 19.0, 0.0, 1.0)
	# Small/medium/large weights drift from 60/30/10 → 25/45/30 across the run.
	var p_small: float = lerp(0.60, 0.25, lvl_t)
	var p_med: float = lerp(0.90, 0.70, lvl_t)
	if roll < p_small:
		size_pick = AsteroidScript.Size.SMALL
	elif roll < p_med:
		size_pick = AsteroidScript.Size.MEDIUM
	else:
		size_pick = AsteroidScript.Size.LARGE
	var rock: Node = AsteroidScript.new()
	rock.size = size_pick
	# Spawn somewhere along the top edge with a touch of horizontal slack.
	var x: float = GameRng.randf_range(-40.0, _viewport_size.x + 40.0)
	rock.position = Vector2(x, -120.0)
	# Drift mostly down, occasionally angled across the screen.
	var vy: float = GameRng.randf_range(110.0, 200.0)
	var vx: float = GameRng.randf_range(-60.0, 60.0)
	# If spawned off-edge, push it inward so it actually crosses the playfield
	if x < 0:
		vx = abs(vx) + 40.0
	elif x > _viewport_size.x:
		vx = -abs(vx) - 40.0
	rock.drift = Vector2(vx, vy)
	get_parent().add_child(rock)


## True from the warning until the last rock of a shower has been thrown.
func shower_active() -> bool:
	return _shower_warn > 0.0 or _shower_left > 0.0


func _process_shower(delta: float) -> void:
	if not shower_active():
		# Next shower waits while a mini-boss lives (never stack the two)
		if not _shower_times.is_empty() and _mission_time >= float(_shower_times[0]) and not _mini_alive():
			_shower_times.pop_front()
			_shower_warn = SHOWER_WARN_SECS
			_shower_angle = deg_to_rad(GameRng.randf_range(-24.0, 24.0))
			_show_warning(tr("METEOR FIELD AHEAD"))
		return
	if _shower_warn > 0.0:
		_shower_warn -= delta
		if _shower_warn <= 0.0:
			_shower_left = Levels.SHOWER_SECS
			_shower_tick = 0.0
		return
	_shower_left -= delta
	_shower_tick -= delta
	if _shower_tick <= 0.0:
		var lvl_t: float = clamp(float(GameState.current_level - 1) / float(GameState.MAX_LEVEL - 1), 0.0, 1.0)
		_shower_tick = GameRng.randf_range(0.8, 1.2) * lerp(0.30, 0.19, lvl_t)
		_spawn_shower_rock(lvl_t)
	if _shower_left <= 0.0:
		_shower_left = 0.0
		_timer = max(_timer, 2.0)   # breathe before the next wave


## One shower rock: mostly small, fast, all falling at the shower's angle
## (with a little spread) so the player reads a direction and threads gaps.
func _spawn_shower_rock(lvl_t: float) -> void:
	var rock: Asteroid = AsteroidScript.new()
	rock.shower = true
	rock.size = AsteroidScript.Size.MEDIUM if GameRng.randf() < lerp(0.18, 0.35, lvl_t) else AsteroidScript.Size.SMALL
	var ang: float = _shower_angle + deg_to_rad(GameRng.randf_range(-6.0, 6.0))
	var spd: float = GameRng.randf_range(290.0, 400.0) * lerp(1.0, 1.15, lvl_t)
	var dir := Vector2(sin(-ang), cos(ang))   # +angle leans the rain to the left
	# Start upwind so angled rain still covers the whole width
	var shift: float = -dir.x / maxf(dir.y, 0.3) * _viewport_size.y
	var x: float = GameRng.randf_range(-30.0, _viewport_size.x + 30.0) + shift * GameRng.randf_range(0.0, 0.8)
	rock.position = Vector2(x, -90.0)
	rock.drift = dir * spd
	rock.spin_speed = GameRng.randf_range(-3.0, 3.0)
	get_parent().add_child(rock)


func _spawn_mega_asteroid() -> void:
	_mega_spawned = true
	var rock: MegaAsteroid = MegaAsteroid.new()
	rock.position = Vector2(GameRng.randf_range(_viewport_size.x * 0.35, _viewport_size.x * 0.65), -240.0)
	rock.drift = Vector2(GameRng.randf_range(-14.0, 14.0), 46.0)
	get_parent().add_child(rock)
	print("MEGA ASTEROID spawned hp=", rock.max_hp)


## RED ALERT (11/11): klaxon, pulsing red screen edges, a dark band with
## "RED ALERT" over the hazard name. Its own CanvasLayer, frees itself.
## The hazard arrives as the alert ends (ALERT_SECS), never before.
const ALERT_SECS: float = 2.3

func _show_warning(text: String, _col: Color = Color.RED) -> void:
	if _warning != null and is_instance_valid(_warning):
		_warning.queue_free()
	_warning = CanvasLayer.new()
	_warning.layer = 5
	add_child(_warning)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = _viewport_size
	_warning.add_child(root)
	# Red edges: radial gradient, clear centre, red rim
	var g := Gradient.new()
	g.set_color(0, Color(1, 0, 0, 0.0))
	g.set_color(1, Color(1, 0.05, 0.0, 0.55))
	g.add_point(0.55, Color(1, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	gt.width = 128
	gt.height = 256
	var edge := TextureRect.new()
	edge.texture = gt
	edge.stretch_mode = TextureRect.STRETCH_SCALE
	edge.size = _viewport_size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edge)
	# Band
	var band_y: float = _viewport_size.y * 0.28
	var band := ColorRect.new()
	band.color = Color(0.25, 0.0, 0.0, 0.72)
	band.position = Vector2(0, band_y)
	band.size = Vector2(_viewport_size.x, 150)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(band)
	for yy in [band_y, band_y + 146.0]:
		var line := ColorRect.new()
		line.color = Color(1.0, 0.15, 0.1, 0.95)
		line.position = Vector2(0, yy)
		line.size = Vector2(_viewport_size.x, 4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(line)
	var title := _alert_label(tr("RED ALERT"), 30, Color(1.0, 0.35, 0.3), band_y + 16.0)
	root.add_child(title)
	root.add_child(_alert_label(text, 48, Color(1, 1, 1), band_y + 60.0))
	AudioManager.play_sfx(AudioManager.SFX_RED_ALERT, -3.0)
	EventBus.screen_shake_requested.emit(3.0, 0.35)
	# Three pulses with the klaxon, then fade away
	edge.modulate.a = 0.0
	var tw := edge.create_tween()
	for i in 3:
		tw.tween_property(edge, "modulate:a", 1.0, 0.12)
		tw.tween_property(edge, "modulate:a", 0.25, 0.55)
	var tw2 := title.create_tween()
	for i in 3:
		tw2.tween_property(title, "modulate:a", 1.0, 0.08)
		tw2.tween_property(title, "modulate:a", 0.35, 0.59)
	var fade := root.create_tween()
	fade.tween_interval(ALERT_SECS - 0.4)
	fade.tween_property(root, "modulate:a", 0.0, 0.4)
	fade.tween_callback(_warning.queue_free)


func _alert_label(text: String, size_px: int, col: Color, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", SbTheme.strong_font())
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(_viewport_size.x, size_px + 20)
	l.position = Vector2(0, y)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Builds a procedural wave from the current level's enemy pool.
## Wave size scales with the level; types are sampled randomly from the pool.
func _spawn_wave() -> void:
	var pool: Array = _level_data.get("enemy_pool", [Enemy.Type.GRUNT])
	if pool.is_empty():
		return
	# Adaptive difficulty judges the last few waves here, BEFORE this wave's
	# enemies read it. It never touches GameRng, so the seeded waves are the same.
	Dda.on_wave_spawned()
	var size_min: int = int(_level_data.get("wave_size_min", 1))
	var size_max: int = int(_level_data.get("wave_size_max", 3))
	var wave_size: int = GameRng.randi_range(size_min, size_max)
	if _boss_phase():
		wave_size = mini(wave_size, BOSS_WAVE_MAX)
	var x_jitter: float = GameRng.randf_range(-x_jitter_range, x_jitter_range)

	for i in wave_size:
		var t: int = pool[GameRng.randi() % pool.size()]
		# Evenly distribute across the screen, then jitter the whole formation
		var x_pct: float = float(i + 1) / float(wave_size + 1)
		var y_offset: float = GameRng.randf_range(-60.0, 60.0)

		var enemy: Enemy = EnemyScript.new()
		enemy.type = t
		# Armed variants (beam / homing missiles), seeded like the wave itself
		var armed: Dictionary = Enemy.roll_armed(t, GameState.current_level, GameRng.randf())
		if not armed.is_empty():
			enemy.alt_pattern = armed["pattern"]
			enemy.alt_every = int(armed["every"])

		if t == Enemy.Type.STRAFER or t == Enemy.Type.MINELAYER:
			# Strafers and minelayers spawn at a screen edge and fly across.
			if GameRng.randf() < 0.5:
				enemy.position = Vector2(-60.0, y_offset + 200.0)
				enemy.h_dir = 1
			else:
				enemy.position = Vector2(_viewport_size.x + 60.0, y_offset + 200.0)
				enemy.h_dir = -1
		else:
			var jx: float = clamp(x_pct + x_jitter, 0.08, 0.92)
			enemy.position = Vector2(jx * _viewport_size.x, -80.0 + y_offset)

		get_parent().add_child(enemy)


func _boss_wave_interval() -> float:
	return max(_spawn_interval * 3.0, 9.0)


func get_level_duration() -> float:
	return float(_level_data.get("duration", 60.0))


func get_mission_time() -> float:
	return _mission_time
