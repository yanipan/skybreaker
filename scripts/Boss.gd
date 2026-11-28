extends Area2D
class_name Boss
## Heavy mid-level encounter. Bosses are fully procedural — no sprite assets, so
## there is never a white-background problem to scrub. They share the &"enemies"
## group so the player's existing weapons / score / drop logic all "just work".
##
## Each Boss type has its own _draw routine, attack pattern, HP pool, and
## drop loadout. Defeating a boss showers the player with goodies (multiple
## power-ups + cash + a torpedo) so the run feels meaningfully rewarded.

enum Type { BOSS1, BOSS2, BOSS3, BOSS4, BOSS5, FINAL, ARCHON, HERALD }

const EnemyBulletScript := preload("res://scripts/EnemyBullet.gd")
const PickupScript := preload("res://scripts/Pickup.gd")
const EnemyExplosionScript := preload("res://scripts/EnemyExplosion.gd")
const ScorePopupScript := preload("res://scripts/ScorePopup.gd")
const BossPartScript := preload("res://scripts/BossPart.gd")

## Multi-part bosses (docs/BOSS_DESIGNS.md): while any part with
## shields_core lives, the core takes only this share of each hit.
const SHIELDED_CORE_MUL: float = 0.15

# Boss textures — backgrounds already stripped by removewhite.ps1
const TEX_BOSS1 := preload("res://assets/sprites/boss1.png")
const TEX_BOSS2 := preload("res://assets/sprites/boss2.png")
const TEX_BOSS3 := preload("res://assets/sprites/boss3.png")
const TEX_BOSS4 := preload("res://assets/sprites/boss4.png")
const TEX_BOSS5 := preload("res://assets/sprites/boss5.png")
const TEX_BOSSF := preload("res://assets/sprites/finalboss.png")
## 9/11 expansion bosses. Own art when boss6.png / boss7.png exist (see
## docs/ART_PROMPTS_24.md); until then a tinted stand-in hull.
const PATH_ARCHON: String = "res://assets/sprites/boss6.png"
const PATH_HERALD: String = "res://assets/sprites/boss7.png"
const EscortMarkerScript := preload("res://scripts/EscortMarker.gd")
const ESCORT_WARN_SECS: float = 1.0

var _sprite_tint: Color = Color.WHITE

@export var type: Type = Type.BOSS1
## Optional overrides for a boss used as another stage's escort (see
## Levels.gd escort_boss): display name and an HP multiplier applied after
## the per-type base and the level ladder.
@export var name_override: String = ""
@export var hp_scale: float = 1.0
## Mid-sector MINI-BOSS (Levels.gd `mini_boss`): an already-beaten boss comes
## back smaller, a little slower to fire, with a small reward and drops.
@export var mini: bool = false
## CO-OP (docs/MULTIPLAYER_PLAN.md): on a phone the boss is a puppet. The
## server moves it, runs its patterns and owns its HP and its parts' HP; the
## phone draws it, reports hits (core and parts) and plays the death on KILL.
var net_puppet: bool = false
var net_id: int = 0
## Server's max HP (it may scale the boss for two ships), applied after _configure.
var net_max_hp: int = 0
const MINI_SIZE: float = 0.78
const MINI_FIRE_CD: float = 1.25
const MINI_REWARD: float = 0.25

# Configured per-type in _configure()
var max_hp: int = 100
var hp: int = 100
var boss_size: float = 220.0
var primary_color: Color = Color(0.85, 0.20, 0.25)
var accent_color: Color = Color(1.0, 0.85, 0.30)
var armor: int = 1   ## Subtracted from incoming damage (min 1 dmg always lands)
var contact_damage: int = 12
var fire_cd_mul: float = 1.0   ## Multiplies the fire interval; above 1 fires slower
var bullet_dmg_mul: float = 1.0  ## Multiplies bullet damage (min 1)
var reward: int = 500
var boss_name: String = "Boss"

# Movement
var _viewport_size: Vector2
var _time: float = 0.0
var _entry_done: bool = false
var _target_y: float = 200.0
const BASE_TARGET_Y: float = 200.0   ## where every boss stops (the finale with its locks: FINAL_TARGET_Y)
var _drift_speed: float = 110.0
var _drift_dir: int = 1

# Firing — bosses have multiple alternating attack patterns
var _fire_timer: float = 1.5
var _pattern_idx: int = 0
var _phase: int = 0   ## 0=full HP, 1=below 66%, 2=below 33% — fire faster

# Visual
var _hit_flash: float = 0.0
var _smoke: Array = []
var _smoke_emit_timer: float = 0.0

# HP bar — bosses get a health bar at top of screen so the player feels progress
var _hp_bar: ColorRect = null
var _hp_bar_bg: ColorRect = null
var _hp_label: Label = null

# Sprite-based body. When set, the procedural _draw_bossN routine is skipped
# and the texture is shown instead. Hit flash modulates the sprite directly.
var _sprite: Sprite2D = null

## Breakable parts (BossPart children). Empty for single-body bosses.
var _parts: Array = []
## Core hitbox half size; read by HitCheck.half_extents. Defaults from boss_size.
var hit_half: Vector2 = Vector2.ZERO
## Iron Tortoise: true once every shell plate is gone.
var shell_broken: bool = false
## THE SKYBREAKER (finale locks, 28/11): true once its four gold locks are broken.
var giant_free: bool = false
## THE SKYBREAKER: the fight's whole hull (core + locks) as built in _configure, before a server's max_hp.
var _final_total: int = 0
## Set while the boss dies, so breaking its last parts in the death show is not a story moment.
var _dying: bool = false
var _shield_ping: float = 0.0   ## Visual: shield shimmer flash on a blocked hit

# --- Boss feel (27/11, display and sound only) ---
# Entrance, bar and death show. Reads the boss, never writes hp, timers, position,
# hitboxes, spawns or drops. Cosmetic randomness comes from _fx_rng only.
## The slide is over and the arrival show started (solo: when _entry_done turns
## true; co-op puppet: when the server's boss reaches its fighting height).
signal arrived(boss: Boss)
## The boss died (either way: _die or net_kill), just before it is freed.
signal defeated(boss: Boss)
var shown_arrived: bool = false
## Seconds since the arrival show started (-1 before).
var arrive_t: float = -1.0
var _fx_rng := RandomNumberGenerator.new()
var _spawn_y: float = -120.0
var _sprite_base_scale: Vector2 = Vector2.ONE
var _reveal_mat: ShaderMaterial = null
## Drawn bar fill 0..1 (the "fills from empty" count); the bar shows min(this, real).
var bar_fill: float = 0.0
## White "recent damage" strip: the share the bar showed a moment ago.
var bar_trail: float = 0.0
var _bar_trail_hold: float = 0.0
var _hp_trail: ColorRect = null
var _hp_frame: ColorRect = null
## Marks at 66% and 33% (where the boss changes phase).
var _hp_notches: Array = []
## Co-op puppets: phase from hp / max_hp, display only (the server runs the real one).
var _disp_phase: int = 0
const SLIDE_SCALE: float = 1.15
## Arrival show timing (s after arrival). The first volley comes 1.5 s after it.
const BAR_FILL_AT: float = 0.5
const BAR_FILL_SECS: float = 1.0
const BAR_LABEL_AT: float = 1.35
const TRAIL_HOLD: float = 0.4
const TRAIL_SPEED: float = 2.6
const ENRAGED_PULSE_HZ: float = 0.9
const REVEAL_SHADER: String = """
shader_type canvas_item;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim : source_color = vec4(1.0, 0.45, 0.25, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float edge = 1.0 - reveal * 1.2;
	float lit = smoothstep(edge - 0.06, edge + 0.06, UV.y);
	float line = (1.0 - smoothstep(0.0, 0.05, abs(UV.y - edge))) * step(0.02, reveal) * step(reveal, 0.98);
	vec3 dark = t.rgb * 0.06 + vec3(0.02, 0.0, 0.04);
	vec3 c = mix(dark, t.rgb, lit) + rim.rgb * line * 0.9;
	COLOR = vec4(c, t.a) * COLOR;
}
"""


func _ready() -> void:
	_viewport_size = get_viewport_rect().size
	_configure()
	if net_max_hp > 0:
		max_hp = net_max_hp
		hp = max_hp
	if hit_half == Vector2.ZERO:
		hit_half = Vector2(boss_size * 0.425, boss_size * 0.375)
	_build_collision()
	_build_sprite()
	_build_parts()
	_build_hp_bar()
	_spawn_y = position.y
	if net_puppet and position.y >= _target_y - 4.0:
		# A co-op phone rebuilding its world mid-fight: no entrance show.
		shown_arrived = true
		arrive_t = 99.0
		bar_fill = 1.0
		bar_trail = 1.0
		_set_bar_visible(true)
	_setup_reveal()
	add_to_group(&"enemies")
	add_to_group(&"bosses")
	z_index = 3
	# 22/11 audit (teach by gift): at the run's first boss the Beam, the boss
	# weapon, gets +2 levels and a hint, so a kid finds out what it is for.
	if not mini and not net_puppet and Net.mode == Net.Mode.OFF and GameState.current_level == FIRST_BOSS_SECTOR \
			and not GameState.beam_gift_given:
		GameState.beam_gift_given = true
		_give_beam_gift.call_deferred()
	if not mini and not net_puppet and Boss.mercy_cut() > 0.0:
		_banner.call_deferred(tr("BOSS WEAKENED -%d%%") % int(round(Boss.mercy_cut() * 100.0)), 2.2)
	area_entered.connect(_on_area_entered)
	queue_redraw()


## Pick the texture for this boss type and add a Sprite2D scaled so the
## largest dimension matches boss_size. Falls back to procedural _draw if
## no texture is configured.
static func _optional_tex(path: String, fallback: Texture2D) -> Texture2D:
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path) as Texture2D
		if t != null:
			return t
	return fallback


## Art round (28/11), picture only: the boss sprites share the enemies' cel shader (navy outline,
## flatter brighter colour; each boss keeps its own hue). A softer, warmer face glow on the three
## skull-faced bosses (BOSS3, BOSS5, FINAL) was tried and dropped: the art review found the dull
## mustard eyes weaker to aim at and no friendlier. Those three need a redraw (see the art round report).
const CEL_SHADER: Shader = preload("res://assets/shaders/cel_sprite.gdshader")
static var _cel_mats: Dictionary = {}


## Boss art install (28/11): the new sprites carry their own navy outline (BOSS_BIBLE section 4), so the shader
## adds only a hairline that closes the cut-out edge; 3 px (the enemies' value) doubled it. Boss sprites only:
## enemies keep their own material (Enemy.cel_material).
const BOSS_OUTLINE_PX: float = 1.0


static func cel_material(t: int) -> Material:
	if OS.has_feature("dedicated_server"):
		return null
	if not _cel_mats.has(t):
		var m := ShaderMaterial.new()
		m.shader = CEL_SHADER
		m.set_shader_parameter(&"outline_px", BOSS_OUTLINE_PX)
		_cel_mats[t] = m
	return _cel_mats[t]


func _build_sprite() -> void:
	var tex: Texture2D = null
	match type:
		Type.BOSS1: tex = TEX_BOSS1
		Type.BOSS2: tex = TEX_BOSS2
		Type.BOSS3: tex = TEX_BOSS3
		Type.BOSS4: tex = TEX_BOSS4
		Type.BOSS5: tex = TEX_BOSS5
		Type.FINAL: tex = TEX_BOSSF
		Type.ARCHON:
			tex = _optional_tex(PATH_ARCHON, TEX_BOSS5)
			if tex == TEX_BOSS5:
				_sprite_tint = Color(0.55, 0.95, 1.0)
		Type.HERALD:
			tex = _optional_tex(PATH_HERALD, TEX_BOSSF)
			if tex == TEX_BOSSF:
				_sprite_tint = Color(0.80, 0.60, 1.0)
	if tex == null:
		return
	_sprite = Sprite2D.new()
	# boss2.png's opaque background is baked out to alpha offline
	# (scripts/tools/strip_backgrounds.gd), so every type uses its PNG as is.
	_sprite.texture = tex
	# Draw the sprite BEHIND the parent so the parent's _draw smoke/effects
	# layer on top of the boss body rather than getting covered by it.
	_sprite.show_behind_parent = true
	var src: Vector2 = tex.get_size()
	if src.x > 0 and src.y > 0:
		var max_side: float = max(src.x, src.y)
		var s: float = boss_size / max_side
		_sprite.scale = Vector2(s, s)
	_sprite_base_scale = _sprite.scale
	_sprite.material = cel_material(type)
	add_child(_sprite)


func _configure() -> void:
	# Base stats per boss type. Final boss is the wall — everything else
	# scales between mini-boss (Boss1) and serious encounter (Boss5).
	match type:
		Type.BOSS1:
			boss_name = "HORNET QUEEN"
			max_hp = 320
			boss_size = 320.0
			primary_color = Color(1.0, 0.55, 0.20)
			accent_color = Color(1.0, 0.95, 0.40)
			armor = 2
			contact_damage = 14
			# First boss of the game: a teaching fight, not a wall.
			fire_cd_mul = 1.7
			bullet_dmg_mul = 0.6
			reward = 400
			_drift_speed = 140.0
		Type.BOSS2:
			boss_name = "IRON TORTOISE"
			# Core only: 3 shell plates (75 each) + 4 optional turrets sit on top.
			max_hp = 380
			boss_size = 360.0
			primary_color = Color(0.45, 0.50, 0.55)
			accent_color = Color(0.90, 0.30, 0.20)
			armor = 4
			contact_damage = 18
			reward = 700
			_drift_speed = 80.0
		Type.BOSS3:
			boss_name = "HIVE MOTHER"
			max_hp = 780
			boss_size = 380.0
			primary_color = Color(0.40, 0.85, 0.35)
			accent_color = Color(0.90, 1.0, 0.50)
			armor = 4
			contact_damage = 18
			reward = 900
			_drift_speed = 110.0
		Type.BOSS4:
			boss_name = "CRYSTAL PRISM"
			max_hp = 1050
			boss_size = 360.0
			primary_color = Color(0.65, 0.80, 1.0)
			accent_color = Color(1.0, 0.85, 1.0)
			armor = 5
			contact_damage = 20
			reward = 1200
			_drift_speed = 130.0
		Type.BOSS5:
			boss_name = "VOID REAPER"
			max_hp = 1350
			boss_size = 400.0
			primary_color = Color(0.55, 0.20, 0.85)
			accent_color = Color(1.0, 0.40, 0.95)
			armor = 6
			contact_damage = 22
			reward = 1600
			_drift_speed = 150.0
		Type.FINAL:
			boss_name = "THE SKYBREAKER"
			max_hp = 2200
			boss_size = 480.0
			primary_color = Color(1.0, 0.30, 0.25)
			accent_color = Color(1.0, 0.95, 0.40)
			armor = 8
			contact_damage = 26
			reward = 3000
			_drift_speed = 120.0
		Type.ARCHON:
			# Sector 22 gatekeeper: fast, spiral + dense radial, slightly
			# quicker cadence than any earlier boss.
			boss_name = "NULL ARCHON"
			max_hp = 1600
			boss_size = 420.0
			primary_color = Color(0.45, 0.85, 1.0)
			accent_color = Color(0.85, 1.0, 1.0)
			armor = 7
			contact_damage = 24
			fire_cd_mul = 0.9
			reward = 2000
			_drift_speed = 165.0
		Type.HERALD:
			# Finale escort: a splinter of the Skybreaker that comes first.
			boss_name = "THE HERALD"
			max_hp = 1500
			boss_size = 400.0
			primary_color = Color(0.80, 0.55, 1.0)
			accent_color = Color(1.0, 0.85, 1.0)
			armor = 7
			contact_damage = 24
			reward = 1800
			_drift_speed = 145.0
	# Scale meaningfully by current level so a boss met later is much meaner
	var lvl: int = clamp(GameState.current_level, 1, GameState.MAX_LEVEL)
	var t: float = float(lvl - 1) / float(GameState.MAX_LEVEL - 1)
	max_hp = int(round(float(max_hp) * lerp(1.0, 1.60, t) * Boss.sector_hp_mul(lvl) * hp_scale * GameState.coop_boss_hp_mul()))
	max_hp = maxi(1, max_hp)
	if not mini and not net_puppet:
		max_hp = maxi(1, int(round(float(max_hp) * (1.0 - Boss.mercy_cut()))))
	hp = max_hp
	if type == Type.FINAL:
		_final_total = max_hp
	if name_override != "":
		boss_name = name_override
	if mini:
		boss_size *= MINI_SIZE
		fire_cd_mul *= MINI_FIRE_CD
		reward = int(round(float(reward) * MINI_REWARD))
		contact_damage = int(round(float(contact_damage) * 0.8))


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = hit_half * 2.0
	shape.shape = rect
	add_child(shape)


# --- Parts (multi-part bosses) ---

func _build_parts() -> void:
	match type:
		Type.BOSS2:
			_build_tortoise_parts()
		Type.FINAL:
			if is_finale_encounter():
				_build_final_locks()


## 1.0.1 (22/11, playtest: "bosses very easy"): bosses died in 3-7 s to a good
## loadout. Extra hull by sector (linear between the points), sized so that
## loadout needs ~25-35 s from sector 8 on; a weaker loadout about twice that.
## 22/11 audit: softened 8 (x4 -> x2.5) and 12 (x4.5 -> x3.5), later points one step
## lower; the Iron Tortoise at sector 8 was the likely quit point.
const SECTOR_HP_POINTS: Array = [[1, 1.0], [4, 2.5], [8, 2.5], [12, 3.5], [16, 5.5], [19, 7.0], [22, 8.0], [24, 9.0]]
## Boss mercy: each death on this sector takes this much off the boss, up to MERCY_MAX
## (a retry should feel like progress, not the same wall). Solo only.
const MERCY_PER_DEATH: float = 0.15
const MERCY_MAX: float = 0.45


static func mercy_cut() -> float:
	if Net.mode != Net.Mode.OFF:
		return 0.0
	return minf(MERCY_MAX, MERCY_PER_DEATH * float(GameState.sector_deaths))


static func sector_hp_mul(lvl: int) -> float:
	var pts: Array = SECTOR_HP_POINTS
	if lvl <= int(pts[0][0]):
		return float(pts[0][1])
	for i in range(1, pts.size()):
		if lvl <= int(pts[i][0]):
			var a: Array = pts[i - 1]
			var b: Array = pts[i]
			return lerpf(float(a[1]), float(b[1]), float(lvl - int(a[0])) / float(int(b[0]) - int(a[0])))
	return float(pts[pts.size() - 1][1])


## Scale a base part HP by the same level ladder and hp_scale as the core.
func _part_hp(base: int) -> int:
	var lvl: int = clamp(GameState.current_level, 1, GameState.MAX_LEVEL)
	var t: float = float(lvl - 1) / float(GameState.MAX_LEVEL - 1)
	return maxi(1, int(round(float(base) * lerp(1.0, 1.60, t) * Boss.sector_hp_mul(lvl) * hp_scale * GameState.coop_boss_hp_mul())))


func add_part(kind: int, id: StringName, at: Vector2, half: Vector2, base_hp: int, part_armor: int) -> BossPart:
	var p: BossPart = BossPartScript.new()
	p.boss = self
	p.kind = kind
	p.part_id = id
	p.position = at
	p.hit_half = half
	p.max_hp = _part_hp(base_hp)
	p.armor = part_armor
	p.contact_damage = contact_damage
	p.color = primary_color
	p.glow = accent_color
	add_child(p)
	_parts.append(p)
	return p


func live_parts() -> Array:
	var out: Array = []
	for p in _parts:
		if is_instance_valid(p) and p.alive:
			out.append(p)
	return out


func core_shielded() -> bool:
	for p in _parts:
		if is_instance_valid(p) and p.alive and p.shields_core:
			return true
	return false


## Parts may fire only once the boss is in position and alive.
func can_attack() -> bool:
	return _entry_done and hp > 0


## Part fire interval multiplier: phases speed parts up like the core.
func part_cd_mul() -> float:
	var k: float = 1.0
	if _phase == 1:
		k = 0.85
	elif _phase == 2:
		k = 0.70
	return k * fire_cd_mul


func part_fire(p: BossPart) -> void:
	var at: Vector2 = p.global_position
	match p.pattern:
		&"aimed":
			var d: Vector2 = p.aim_dir()
			_spawn_bullet_at(at + d * p.hit_half.x, d, 5, EnemyBullet.Style.DART)
		&"aimed2":
			var d2: Vector2 = p.aim_dir()
			for off in [-0.10, 0.10]:
				_spawn_bullet_at(at + d2 * p.hit_half.x, d2.rotated(off), 5, EnemyBullet.Style.DART)
		&"shell3":
			for off in [-0.28, 0.0, 0.28]:
				var d3: Vector2 = Vector2.DOWN.rotated(off)
				_spawn_bullet_at(at + d3 * p.hit_half.y, d3, 6, EnemyBullet.Style.SHELL)
		&"orb_ring":
			for i in 6:
				var a: float = TAU / 6.0 * float(i) + _time
				_spawn_bullet_at(at, Vector2.RIGHT.rotated(a), 5, EnemyBullet.Style.ORB)


## A hit forwarded from a part with core_transfer (weak points, segments).
func take_part_hit(_p: BossPart, amount: int) -> void:
	_apply_core_damage(amount)


func on_part_destroyed(p: BossPart) -> void:
	if not net_puppet and not _has_locks():   # the locks pay nothing: sector 24's score and money stay as they were
		GameState.add_score(maxi(50, p.reward_money))
	if type == Type.BOSS2 and p.shields_core and not shell_broken and not core_shielded():
		_crack_shell()
	elif _has_locks() and p.shields_core:
		_reconcile_locks()


## Iron Tortoise: the last shell plate is gone. The soft body is exposed,
## armor drops, it moves faster and its main cannon fires at full rate.
func _crack_shell() -> void:
	shell_broken = true
	armor = 1
	_drift_speed *= 1.3   # 1.6 -> 1.3 (21/11): the hardest moment came when the hull was lowest
	_fire_timer = 0.6
	EventBus.screen_shake_requested.emit(14.0, 0.6)
	var burst: EnemyExplosion = EnemyExplosionScript.new()
	burst.position = global_position
	burst.burst_radius = boss_size * 0.45
	burst.sound = &"part"
	burst.spark_count = 26
	burst.debris_count = 16
	burst.smoke_count = 8
	burst.base_color = accent_color
	get_parent().add_child.call_deferred(burst)
	_banner(tr("SHELL CRACKED!"))


## The standing shell plate with the least hull left: hits that land on the
## shielded core go here, so plates pop one after another.
func _weakest_shell_plate() -> BossPart:
	var best: BossPart = null
	for p in _parts:
		if is_instance_valid(p) and p.alive and p.shields_core and (best == null or p.hp < best.hp):
			best = p
	return best


## 0..1: how much of the shell is left (hull of the standing plates).
func shell_fraction() -> float:
	var have: int = 0
	var total: int = 0
	for p in _parts:
		if is_instance_valid(p) and p.shields_core:
			total += p.max_hp
			if p.alive:
				have += maxi(0, p.hp)
	return float(have) / float(total) if total > 0 else 0.0


## How many core-shielding plates still stand.
func shell_plates_left() -> int:
	var n: int = 0
	for p in _parts:
		if is_instance_valid(p) and p.alive and p.shields_core:
			n += 1
	return n


## Short floating callout over the boss (phase changes).
func _banner(text: String, life: float = 1.4, col: Color = Color(1.0, 0.92, 0.45), px: int = 30) -> void:
	# Clarity pass 27/11: hints read at a glance. Heavy rounded face, at least SbTheme.BODY (BREAK THE SHELL!
	# was a thin 30 px line), a kit label that shrinks to fit the screen width, and placed below where the
	# boss name card lands, so the title never sits on the instruction (kid panels, frame 89).
	var size: int = maxi(px, HINT_PX)
	# a hint still on screen keeps its line; the new one goes on the next line down (they shared one line)
	var below: float = 0.0
	for old in get_children():
		if old is Label and old.name.begins_with("BossHint") and not old.is_queued_for_deletion():
			below = maxf(below, (old as Label).position.y + (old as Label).size.y * 0.8 - hint_y())
	var l := SbKit.label(text, size, col, "center", "line")
	l.name = "BossHint"
	l.top_level = true
	l.add_theme_font_override(&"font", SbTheme.strong_font())
	l.add_theme_constant_override("outline_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w: float = _viewport_size.x - 2.0 * SbTheme.SPACE_M
	l.custom_minimum_size = Vector2(w, 0)
	l.size = Vector2(w, 0)
	l.position = Vector2(SbTheme.SPACE_M, hint_y() + maxf(0.0, below))
	l.z_index = 20
	add_child(l)
	var tw := l.create_tween()
	if px > 30 and SbKit.animating():
		# 27/11: the big banner (ENRAGED!) punches in
		l.pivot_offset = Vector2(w * 0.5, float(size) * 0.6)
		l.scale = Vector2(1.5, 1.5)
		tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(l, "position:y", l.position.y - 30.0, life)
	else:
		tw.tween_property(l, "position:y", l.position.y - 30.0 * SbKit.motion_scale(), life)
	tw.parallel().tween_property(l, "modulate:a", 0.0, life * 0.4).set_delay(life * 0.6)
	tw.tween_callback(l.queue_free)


## Smallest boss hint text (clarity pass 27/11).
const HINT_PX: int = SbTheme.HEADING
## Room kept under the boss name card (Main._feel_boss_name_card puts its centre at boss + size/2 + 150,
## clamped to 28-52% of the screen, DISPLAY size).
const HINT_UNDER_CARD: float = 80.0


## Top of a hint line: under the boss bar label and under the name card's place, never in the lower 38%.
func hint_y() -> float:
	var card_cy: float = clampf(global_position.y + boss_size * 0.5 + 150.0, _viewport_size.y * 0.28, _viewport_size.y * 0.52)
	var y: float = maxf(global_position.y + boss_size * 0.55 + 130.0, card_cy + float(SbTheme.DISPLAY) * 0.5 + HINT_UNDER_CARD)
	return minf(y, _viewport_size.y * 0.62)


## Iron Tortoise (sector 8): three shell plates guard the core (it takes 15%
## while any stands), four leg turrets fire on their own. Total HP roughly
## matches the old 560 single body; the turrets are optional but every one
## destroyed thins the fire and pays money.
func _build_tortoise_parts() -> void:
	var s: float = boss_size / 360.0
	hit_half = Vector2(46, 46) * s
	# Shell plates: two flanks + a front plate that also blocks the beam
	for spec in [[&"plate_l", Vector2(-74, -6)], [&"plate_r", Vector2(74, -6)], [&"plate_f", Vector2(0, 74)]]:
		var pl: BossPart = add_part(BossPart.Kind.PLATE, spec[0], spec[1] * s, Vector2(38, 34) * s, 55, 3)   # 75 -> 55 hull (21/11)
		pl.shields_core = true
		pl.reward_money = 80
		# 21/11: amber, not the body's purple, so the plates read as targets
		pl.color = Color(0.82, 0.50, 0.16)
		pl.glow = Color(1.0, 0.88, 0.35)
	# Leg turrets: upper pair aimed darts, lower pair shell fans
	for spec in [[&"turret_ul", Vector2(-118, -104), &"aimed", 3.0], [&"turret_ur", Vector2(118, -104), &"aimed", 3.0],   # 2.4 -> 3.0 (21/11)
			[&"turret_ll", Vector2(-128, 96), &"shell3", 4.0], [&"turret_lr", Vector2(128, 96), &"shell3", 4.0]]:   # 3.2 -> 4.0
		var tu: BossPart = add_part(BossPart.Kind.TURRET, spec[0], spec[1] * s, Vector2(30, 30) * s, 55, 2)
		tu.pattern = spec[2]
		tu.fire_cd = spec[3]
		tu.reward_money = 60
		tu.color = Color(0.30, 0.28, 0.34)
		tu.glow = Color(0.55, 1.0, 0.35)
	_skin_tortoise_parts()


## Boss art install (28/11), picture only: the plates and leg turrets show the painted part sprites
## (docs/art/bosses/final/boss2_*.png, installed under assets/sprites/boss/) at the code's own part positions
## and boxes; right-hand parts are mirrored. Positions, boxes, HP, colours (amber plates) and the target marks
## are untouched. A missing file keeps the code-drawn shape, so re-copying a file is all a new version needs.
const TORTOISE_PART_TEX := {
	&"plate": "res://assets/sprites/boss/boss2_plate.png",
	&"plate_cracked": "res://assets/sprites/boss/boss2_plate_cracked.png",
	&"turret": "res://assets/sprites/boss/boss2_turret.png",
	&"turret_broken": "res://assets/sprites/boss/boss2_turret_broken.png"}


func _skin_tortoise_parts() -> void:
	if OS.has_feature("dedicated_server"):
		return
	for p in _parts:
		if not is_instance_valid(p):
			continue
		var is_plate: bool = p.kind == BossPart.Kind.PLATE
		p.sprite_tex = _optional_tex(TORTOISE_PART_TEX[&"plate" if is_plate else &"turret"], null)
		p.sprite_damaged_tex = _optional_tex(TORTOISE_PART_TEX[&"plate_cracked"], null) if is_plate else null
		p.sprite_broken_tex = null if is_plate else _optional_tex(TORTOISE_PART_TEX[&"turret_broken"], null)
		p.sprite_flip = p.position.x > 0.0
		p.queue_redraw()


# --- THE SKYBREAKER: free the giant (finale locks, 28/11, docs/quality/FINALE_LOCKS.md) ---
# The four gold locks painted on finalboss.png are BossParts with shields_core (the Tortoise rule: a hit on the
# giant goes to the weakest lock in full, so no aiming is ever required). Each lock carries one of the giant's
# old weapons and fires it from itself on the old cadence; a broken lock's weapon is gone. Four broken = THE
# GIANT IS FREE!, then a short open-core finish. Phases follow the whole fight (locks + core), see phase_frac.

## Share of the fight's hull in EACH lock: the locks carry the whole fight (last round 28/11: the fourth lock breaking
## IS the victory; the giant is never shot). The rounding remainder goes on the last lock in spill order.
const FINAL_LOCK_SHARE: float = 0.25
## Painted lock centres in finalboss.png (1024 px canvas, measured by the art pass 28/11), in spill order (a hit
## on the giant goes to the weakest lock, ties to the first): the lower pair first, left before right, the way a
## player's shots coming up meet them; the ring, the biggest weapon, last, so the last third still has teeth.
## [part_id, centre px, weapon]
const FINAL_LOCKS: Array = [
	[&"lock_ll", Vector2(360, 510), &"shell"],
	[&"lock_lr", Vector2(664, 510), &"spiral"],
	[&"lock_ul", Vector2(370, 370), &"homing"],
	[&"lock_ur", Vector2(654, 370), &"ring"]]
const FINAL_SPRITE_PX: float = 1024.0
## Hit box half size in boss units at size 480: 84 x 68, not smaller than a Tortoise plate (76 x 68). The upper and
## lower boxes of a side share a 2 unit sliver, so one shot never takes two locks (HitCheck stops at the first).
const FINAL_LOCK_HALF: Vector2 = Vector2(42, 34)
## Painted lock drawn at 118 px of the 1024 px sprite: it covers the painted disc (about 105 px).
const FINAL_LOCK_LOOK_PX: float = 118.0
const FINAL_LOCK_TEX := {
	&"lock": "res://assets/sprites/boss/final_lock.png",
	&"cracked": "res://assets/sprites/boss/final_lock_cracked.png",
	&"broken": "res://assets/sprites/boss/final_lock_broken.png"}
## Shots leave a lock this far from its centre.
const FINAL_MUZZLE: float = 30.0
## Where the finale stops (others: 200), the same on every device so co-op stays identical. Its targets sit on
## the upper body, which at 200 ran under the HUD's lives and score panels (frames 28/11). Shots leave from the
## locks, about 190 units higher than the old hull ring, so the ship gets about as much warning as before.
const FINAL_TARGET_Y: float = 360.0
const FINAL_BAR_GOLD: Color = Color(1.0, 0.78, 0.22)


func _build_final_locks() -> void:
	var s: float = boss_size / FINAL_SPRITE_PX
	var total: int = maxi(5, _final_total if _final_total > 0 else max_hp)
	var lock_hp: int = maxi(1, total / FINAL_LOCKS.size())
	_target_y = FINAL_TARGET_Y
	for spec in FINAL_LOCKS:
		var at: Vector2 = (spec[1] - Vector2(FINAL_SPRITE_PX, FINAL_SPRITE_PX) * 0.5) * s
		var lk: BossPart = add_part(BossPart.Kind.PLATE, spec[0], at, FINAL_LOCK_HALF * (boss_size / 480.0), 1, armor)
		# add_part scales a base HP by the sector ladder; the lock's share of the fight is set directly instead
		# (_final_total already carries the sector, co-op and retry scaling of the whole fight).
		var share: int = lock_hp if spec != FINAL_LOCKS[FINAL_LOCKS.size() - 1] else total - lock_hp * (FINAL_LOCKS.size() - 1)
		lk.max_hp = share
		lk.hp = share
		lk.shields_core = true
		lk.reward_money = 0
		lk.pattern = spec[2]   # display / tests only: the boss fires it (fire_cd stays 0, no part timer, no randf)
		lk.color = Color(0.82, 0.50, 0.16)
		lk.glow = Color(1.0, 0.88, 0.35)
		lk.look_side = FINAL_LOCK_LOOK_PX * s
		if not OS.has_feature("dedicated_server"):
			lk.sprite_tex = _optional_tex(FINAL_LOCK_TEX[&"lock"], null)
			lk.sprite_damaged_tex = _optional_tex(FINAL_LOCK_TEX[&"cracked"], null)
			lk.sprite_broken_tex = _optional_tex(FINAL_LOCK_TEX[&"broken"], null)
	if not net_puppet:
		# the giant itself holds nothing: the locks are the whole fight (their sum = the old single body). It keeps a
		# token 1 so it counts as alive until the last lock breaks; it is shielded until then and never shot.
		max_hp = 1
		hp = 1


## THE predicate for the locks feature: the full finale encounter (the giant of sector 24), never a FINAL used as a
## mini-boss or met in another sector (those stay exactly as at HEAD). Decided once, at build time; every later
## finale branch (HP split, rewards, firing, torpedo rule, bar, hint, HUD fade, co-op fallback) keys on _has_locks().
func is_finale_encounter() -> bool:
	return type == Type.FINAL and not mini and GameState.current_level >= GameState.MAX_LEVEL


## True for the finale boss while it carries its locks (built by is_finale_encounter; a phone talking to an older
## server drops them, see drop_unsynced_parts).
func _has_locks() -> bool:
	return type == Type.FINAL and not _parts.is_empty()


## The one place that decides the giant is free: no lock stands any more, whichever way a lock went (broken by
## damage, a server's broken flag, or the node removed: freed, or a co-op DESPAWN). A removed lock counts as
## broken. Not during the boss's own death show; a phone on an older server never gets here (no locks).
func _reconcile_locks() -> void:
	if giant_free or _dying or hp <= 0 or not _has_locks():
		return
	for p in _parts:
		if is_instance_valid(p) and p.alive and p.shields_core and not p.is_queued_for_deletion():
			return
	_free_giant()


func final_lock(id: StringName) -> BossPart:
	for p in _parts:
		if is_instance_valid(p) and p.part_id == id:
			return p
	return null


func _lock_up(id: StringName) -> BossPart:
	var p: BossPart = final_lock(id)
	return p if p != null and p.alive else null


## 0..1: how much of the whole fight is left. Finale: each lock weighs FINAL_LOCK_SHARE, the core the rest, each by
## its own hull share, so a server and a phone (whose part HP differ in co-op) agree. Other bosses: core hp share.
func phase_frac() -> float:
	if not _has_locks():
		return float(hp) / float(maxi(1, max_hp))
	# every lock keeps its weight whether broken, freed or removed (a removed lock = broken), so the share never
	# jumps back up when a lock node goes away
	var n: int = FINAL_LOCKS.size()
	var f: float = 0.0
	for p in _parts:
		if is_instance_valid(p) and p.shields_core and p.alive and not p.is_queued_for_deletion():
			f += FINAL_LOCK_SHARE * clampf(float(p.hp) / float(maxi(1, p.max_hp)), 0.0, 1.0)
	f += maxf(0.0, 1.0 - FINAL_LOCK_SHARE * float(n)) * clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	return f


## Phase for a share of the fight (same thresholds as phase_for).
static func phase_of_frac(pct: float) -> int:
	if pct < 0.33:
		return 2
	if pct < 0.66:
		return 1
	return 0


## THE LOCKS FIGHT BACK (supervisor fix round 28/11): the live locks take turns, and the wait after each volley
## is its shot count over the phase's target rate, so the incoming fire per phase stays at about 92% of the old
## boss's (measured: 85 to 100% required) however many locks are left. The surviving locks fire faster as their
## friends break; a broken lock's weapon is gone. Bullets per second at fire_cd_mul 1.
const FINAL_FIRE_RATE: Array = [9.0, 13.6, 22.4]
## Turn order of the lock weapons (homing only in the last third or once two locks or fewer stand, as before).
const FINAL_TURNS: Array = [&"ring", &"spiral", &"shell", &"homing"]
const FINAL_WEAPON_LOCK := {&"ring": &"lock_ur", &"spiral": &"lock_lr", &"shell": &"lock_ll", &"homing": &"lock_ul"}
var _final_turn: int = -1


## Fire the next live lock's weapon; returns how many shots left (0 = nothing could fire).
func _final_lock_fire() -> int:
	if giant_free:
		return 0   # the giant itself fires nothing (BOSS_BIBLE 2.8)
	for step in FINAL_TURNS.size():
		_final_turn = (_final_turn + 1) % FINAL_TURNS.size()
		var w: StringName = FINAL_TURNS[_final_turn]
		var lk: BossPart = _lock_up(FINAL_WEAPON_LOCK[w])
		if lk == null:
			continue
		if w == &"homing" and not (_phase >= 2 or shell_plates_left() <= 2):
			continue
		var o: Vector2 = lk.global_position
		match w:
			&"ring":
				for i in 16:
					var d := Vector2.RIGHT.rotated((TAU / 16.0) * float(i) + _time * 0.4)
					_spawn_bullet_at(o + d * FINAL_MUZZLE, d, 5, EnemyBullet.Style.ORB)
				return 16
			&"spiral":
				var base_ang: float = _time * 1.5
				for i in 5:
					var d2 := Vector2.RIGHT.rotated(base_ang + (TAU / 5.0) * float(i))
					_spawn_bullet_at(o + d2 * FINAL_MUZZLE, d2, 4, EnemyBullet.Style.SPARK)
				return 5
			&"shell":
				for off in [-0.30, -0.10, 0.10, 0.30]:
					var d3: Vector2 = Vector2.DOWN.rotated(off)
					_spawn_bullet_at(o + d3 * FINAL_MUZZLE, d3, 7, EnemyBullet.Style.SHELL)
				return 4
			&"homing":
				_final_homing(o, 2)
				return 2
	return 0


## The old _pattern_homing pair, launched from a lock instead of the hull edge.
func _final_homing(at: Vector2, count: int) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	for i in count:
		var k: float = 0.0 if count == 1 else float(i) / float(count - 1) * 2.0 - 1.0
		var m: EnemyBullet = EnemyBulletScript.new()
		m.position = at + Vector2(k * FINAL_MUZZLE, FINAL_MUZZLE)
		m.direction = Vector2.DOWN.rotated(-k * 0.9)
		m.damage = maxi(1, int(round(7.0 * bullet_dmg_mul)))
		m.style = EnemyBullet.Style.DART
		m.speed_override = 270.0
		m.radius_override = 8.0
		m.color_override = Color(1.0, 0.55, 0.20)
		m.homing_turn_rate = 1.7
		m.homing_secs = 2.4
		m.from_boss = true
		host.add_child(m)


## The fourth lock broke: the giant is free. A banner, a gold burst, then the open-core finish (the core takes
## hits at once, so there is never a moment where nothing can be damaged). Runs on a co-op phone too, when the
## server's last lock arrives broken, so both devices see it.
func _free_giant() -> void:
	giant_free = true
	_lock_bursts()
	if not net_puppet:
		# the victory: the normal boss death, through the normal path (score, drops, sector end, ending, co-op KILL)
		hp = 0
		_die()
	# a co-op phone waits for the server's KILL (net_kill), which plays the same show


## Gold bursts where the four locks were (display only).
func _lock_bursts() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var s: float = boss_size / FINAL_SPRITE_PX
	for spec in FINAL_LOCKS:
		var burst: EnemyExplosion = EnemyExplosionScript.new()
		burst.position = global_position + (spec[1] - Vector2(FINAL_SPRITE_PX, FINAL_SPRITE_PX) * 0.5) * s
		burst.burst_radius = 70.0
		burst.sound = &"none"
		burst.spark_count = 22
		burst.debris_count = 6
		burst.smoke_count = 2
		burst.base_color = Color(1.0, 0.82, 0.25)
		host.add_child.call_deferred(burst)


## Text Main's end card shows for this boss ("" = the usual BOSS DEFEATED!).
func victory_card_text() -> String:
	return "THE GIANT IS FREE!" if giant_free else ""


## The finale's death show (display only; the death itself is the normal one): no blasts and no DESTROYED!, the
## freed giant fades away gently, THE GIANT IS FREE! where DESTROYED! would be.
func _finale_victory_show(host: Node) -> void:
	Juice.flash(Color(1.0, 0.96, 0.85), 0.45, 0.45)
	Juice.shake(10.0, 0.6)
	Juice.hit_stop(Juice.HIT_STOP_BOSS_SECS)
	AudioManager.haptic_heavy()
	if host == null or not is_instance_valid(host):
		return
	Juice.callout(host, global_position + Vector2(0, -boss_size * 0.55), tr("THE GIANT IS FREE!"), Color(1.0, 0.86, 0.30), SbTheme.TITLE, 1.6)
	if _sprite == null or OS.has_feature("dedicated_server"):
		return
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.scale = _sprite.scale
	ghost.material = _sprite.material
	ghost.position = global_position
	ghost.z_index = z_index
	host.add_child(ghost)
	var tw := SbKit.tween(ghost)
	if tw == null:
		ghost.queue_free()
		return
	tw.tween_property(ghost, "modulate:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ghost, "position:y", ghost.position.y - 60.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(ghost.queue_free)


## Display only (HUD): canvas rects of the live gold locks' painted discs with their brackets. Empty for every
## other boss.
func live_lock_canvas_rects() -> Array:
	var out: Array = []
	if not _has_locks():
		return out
	for p in _parts:
		if is_instance_valid(p) and p.alive and p.shields_core and p.is_inside_tree():
			var xf: Transform2D = p.get_global_transform_with_canvas()
			var h: float = (p.look_side * 0.5 + 4.0) * absf(xf.get_scale().x)
			out.append(Rect2(xf.origin - Vector2(h, h), Vector2(h, h) * 2.0))
	return out


## Finale torpedo rule (supervisor fix round 28/11): one blast must not hit the giant AND every lock (5x its old
## worth). True while this boss takes a torpedo as one blast (Torpedo._detonate then calls torpedo_blast once).
func takes_torpedo_whole() -> bool:
	return _has_locks()


## Share of a torpedo's damage for every lock in the blast after the nearest one.
const FINAL_TORPEDO_SPLASH: float = 0.25


## One torpedo against the finale: full damage to the nearest standing lock in the radius, 25% to each other lock
## in it, nothing to the shielded giant; once the giant is free, the old rule (full to the core in the radius).
## At most 1 + 3 x 0.25 = 1.75 x the old single-target hit. Every hit goes through take_damage (armour, co-op report).
func torpedo_blast(at: Vector2, radius: float, dmg: int) -> void:
	if not core_shielded():
		if at.distance_to(global_position) <= radius:
			take_damage(dmg)
		return
	var near: Array = []
	for p in live_parts():
		if p.shields_core and at.distance_to(p.global_position) <= radius:
			near.append(p)
	near.sort_custom(func(a, b) -> bool: return at.distance_to(a.global_position) < at.distance_to(b.global_position))
	if net_puppet and near.size() > 1 and int(near[0].hp) <= 1:
		# co-op phone: the nearest lock's last snapshot says it is all but gone (the byte never shows 0), so the
		# server has likely broken it already; give the full share to the next lock instead
		near.push_back(near.pop_front())
	for i in near.size():
		if is_instance_valid(near[i]) and near[i].alive:
			near[i].take_damage(dmg if i == 0 else maxi(1, int(round(float(dmg) * FINAL_TORPEDO_SPLASH))))


## CO-OP: a phone met a server that built this boss without its parts (an older server build): the locks the
## server never named are removed, so the phone plays the server's old single-body fight. Finale only.
func drop_unsynced_parts() -> void:
	if not _has_locks() or not net_puppet:
		return
	var keep: Array = []
	for p in _parts:
		if is_instance_valid(p) and p.net_id == 0:
			p.queue_free()
		elif is_instance_valid(p):
			keep.append(p)
	_parts = keep
	if _has_locks():
		return
	# the old server's giant stops at the old height: arrive there (a mid-fight join arrives at once, like _ready)
	_target_y = BASE_TARGET_Y
	while _hp_notches.size() > 2:   # its old three-part bar
		var nn: Node = _hp_notches.pop_back()
		if is_instance_valid(nn):
			nn.queue_free()
	if not shown_arrived and position.y >= _target_y - 4.0:
		shown_arrived = true
		arrive_t = 99.0
		bar_fill = 1.0
		bar_trail = 1.0
		_set_bar_visible(true)
		if _sprite != null:
			_sprite.material = cel_material(type)
			_sprite.scale = _sprite_base_scale
		_reveal_mat = null


func _build_hp_bar() -> void:
	# 27/11 boss feel: a framed, thicker bar (frame, dark back, white recent-damage
	# strip, fill) and the name at SbTheme.SMALL. Hidden until the arrival show.
	_hp_frame = ColorRect.new()
	_hp_frame.color = Color(1.0, 1.0, 1.0, 0.85)
	_hp_frame.top_level = true
	add_child(_hp_frame)
	_hp_bar_bg = ColorRect.new()
	_hp_bar_bg.color = Color(0.03, 0.04, 0.12, 0.92)
	_hp_bar_bg.size = Vector2(_viewport_size.x * 0.7, HP_BAR_H)
	_hp_bar_bg.position = Vector2(_viewport_size.x * 0.15, 150)
	_hp_bar_bg.top_level = true
	add_child(_hp_bar_bg)
	for i in (FINAL_LOCKS.size() - 1 if _has_locks() else 2):   # finale: four segments, one per lock
		var n := ColorRect.new()
		n.color = Color(0.0, 0.0, 0.0, 0.55)
		n.top_level = true
		n.z_index = 1
		_hp_notches.append(n)
	_hp_trail = ColorRect.new()
	_hp_trail.color = Color(1.0, 0.86, 0.86, 0.85)
	_hp_trail.top_level = true
	add_child(_hp_trail)
	# Fill
	_hp_bar = ColorRect.new()
	_hp_bar.color = Color(0.95, 0.25, 0.25)
	_hp_bar.size = Vector2(_viewport_size.x * 0.7, HP_BAR_H)
	_hp_bar.position = Vector2(_viewport_size.x * 0.15, 150)
	_hp_bar.top_level = true
	add_child(_hp_bar)
	for n in _hp_notches:
		add_child(n)
	# Label (kit label: shrinks to fit one line, never under SMALL, never clipped)
	_hp_label = SbKit.label(tr(boss_name), SbTheme.SMALL, Color.WHITE, "center", "line")   # boss_name stays English (compared in code/tests)
	_hp_label.add_theme_font_override(&"font", SbTheme.strong_font())
	_hp_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_hp_label.add_theme_constant_override("outline_size", 8)
	_hp_label.size = Vector2(_viewport_size.x, 40)
	_hp_label.position = Vector2(0, 118)
	_hp_label.top_level = true
	_hp_label.z_index = 20		# final round 28/11: the boss name sits above the boss and its parts
	add_child(_hp_label)
	_set_bar_visible(false)


func _set_bar_visible(on: bool) -> void:
	for n in [_hp_frame, _hp_bar_bg, _hp_trail, _hp_bar] + _hp_notches:
		if n != null:
			n.visible = on
	if _hp_label != null:
		_hp_label.visible = on and arrive_t >= BAR_LABEL_AT


func _process(delta: float) -> void:
	_time += delta
	_update_hit_flash(delta)
	if _has_locks() and not giant_free:
		_reconcile_locks()
	if net_puppet:
		# Position, HP and every shot come from the server.
		var dp: int = Boss.phase_for(hp, max_hp) if not _has_locks() else Boss.phase_of_frac(phase_frac())
		if dp >= 2 and _disp_phase < 2 and shown_arrived:
			_banner(tr("THE LOCKS FIGHT BACK!") if type == Type.FINAL else tr("ENRAGED!"), 1.8, SbTheme.DANGER, SbTheme.HEADING)   # display only (the server runs the phase)
		_disp_phase = dp
		if not shown_arrived and position.y >= _target_y - 4.0:
			_on_arrived()
			if _has_locks() and core_shielded():
				_banner(tr("SHOOT THE GOLD LOCKS!"), 2.6)   # the same hint a solo player gets
		_update_feel(delta)
		_update_smoke(delta)
		_update_hp_bar()
		queue_redraw()
		return
	_update_feel(delta)
	_update_movement(delta)
	_update_smoke(delta)
	_update_phase()
	_update_firing(delta)
	_update_hp_bar()
	queue_redraw()


# --- Boss feel (27/11): entrance reveal, arrival, bar fill, enraged pulse ---

## Dark silhouette that lights up from the bottom of the sprite to the top as the
## boss slides in (sprite material only; parts dim with it). Not for a boss that is
## already in place.
func _setup_reveal() -> void:
	if shown_arrived or _sprite == null or OS.has_feature("dedicated_server"):
		return
	var sh := Shader.new()
	sh.code = REVEAL_SHADER
	_reveal_mat = ShaderMaterial.new()
	_reveal_mat.shader = sh
	_reveal_mat.set_shader_parameter(&"reveal", 0.0)
	_reveal_mat.set_shader_parameter(&"rim", accent_color)
	_sprite.material = _reveal_mat


## Slide progress 0..1 (1 once arrived).
func reveal_progress() -> float:
	if shown_arrived:
		return 1.0
	var span: float = _target_y - _spawn_y
	if span <= 1.0:
		return 1.0
	return clampf((position.y - _spawn_y) / span, 0.0, 1.0)


func _on_arrived() -> void:
	if shown_arrived:
		return
	shown_arrived = true
	arrive_t = 0.0
	if _sprite != null:
		_sprite.material = cel_material(type)
		_sprite.scale = _sprite_base_scale
	for p in _parts:
		if is_instance_valid(p):
			p.modulate = Color.WHITE
	arrived.emit(self)


func _update_feel(delta: float) -> void:
	if not shown_arrived:
		var k: float = reveal_progress()
		if _reveal_mat != null:
			# the first third of the slide is above the screen: light up over the rest
			_reveal_mat.set_shader_parameter(&"reveal", clampf((k - 0.35) / 0.65, 0.0, 1.0))
		if _sprite != null and _parts.is_empty() and SbKit.animating():
			# sprite only: the hitbox (hit_half, collision) never changes
			_sprite.scale = _sprite_base_scale * lerpf(SLIDE_SCALE, 1.0, k)
		var dim: float = lerpf(0.12, 1.0, k * k)
		for p in _parts:
			if is_instance_valid(p):
				p.modulate = Color(dim, dim, dim)
		return
	if arrive_t < 99.0:
		var was: float = arrive_t
		arrive_t += delta
		if was < BAR_FILL_AT and arrive_t >= BAR_FILL_AT:
			_set_bar_visible(true)
			if SbKit.animating():
				AudioManager.event(&"boss_bar_fill")
			else:
				bar_fill = 1.0
		if was < BAR_LABEL_AT and arrive_t >= BAR_LABEL_AT and _hp_label != null:
			_hp_label.visible = true
			if SbKit.animating():
				_hp_label.modulate.a = 0.0
				var tw := SbKit.tween(_hp_label)
				if tw != null:
					tw.tween_property(_hp_label, "modulate:a", 1.0, 0.15)
				else:
					_hp_label.modulate.a = 1.0
	if arrive_t >= BAR_FILL_AT and bar_fill < 1.0:
		bar_fill = 1.0 if not SbKit.animating() else minf(1.0, bar_fill + delta / BAR_FILL_SECS)


## Share of the bar the player sees: the fill count, never more than the real value.
func bar_real_frac() -> float:
	if _has_locks():
		return clampf(phase_frac(), 0.0, 1.0)   # finale: the bar is the whole fight, so its notches are the phases
	if shell_plates_left() > 0:
		return clampf(shell_fraction(), 0.0, 1.0)
	return clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)


func bar_shown_frac() -> float:
	return minf(bar_fill, bar_real_frac())


func _update_hit_flash(delta: float) -> void:
	if _shield_ping > 0.0:
		_shield_ping = max(0.0, _shield_ping - delta * 4.0)
	if _hit_flash > 0.0:
		_hit_flash = max(0.0, _hit_flash - delta * 6.0)


func _update_movement(delta: float) -> void:
	# Entry: descend to fighting position, then drift L/R
	if not _entry_done:
		position.y += 130.0 * delta
		if position.y >= _target_y:
			position.y = _target_y
			_entry_done = true
			_on_arrived()
			# 21/11: say what to shoot. Playtest: "I never knew it had plates".
			if core_shielded():
				_banner(tr("SHOOT THE GOLD LOCKS!") if _has_locks() else tr("BREAK THE SHELL!"), 2.6)
		return
	# Drift sideways, bounce off the screen edges
	position.x += _drift_speed * delta * float(_drift_dir)
	# Slow vertical bob
	position.y = _target_y + sin(_time * 1.4) * 18.0
	var margin: float = boss_size * 0.5 + 20.0
	if position.x < margin:
		position.x = margin
		_drift_dir = 1
	elif position.x > _viewport_size.x - margin:
		position.x = _viewport_size.x - margin
		_drift_dir = -1


func _update_phase() -> void:
	var pct: float = float(hp) / float(max_hp) if not _has_locks() else phase_frac()
	var new_phase: int = 0
	if pct < 0.33:
		new_phase = 2
	elif pct < 0.66:
		new_phase = 1
	if new_phase != _phase:
		var rising: bool = new_phase > _phase
		_phase = new_phase
		# Phase change kicks off an immediate volley
		_fire_timer = 0.4
		if rising:
			_on_phase_up(new_phase)


## Phase for a share of hp: 0 above 66%, 1 above 33%, 2 under (same rule as _update_phase).
static func phase_for(cur_hp: int, full_hp: int) -> int:
	var pct: float = float(cur_hp) / float(maxi(1, full_hp))
	if pct < 0.33:
		return 2
	if pct < 0.66:
		return 1
	return 0


## The phase the player should see: the real one solo, the hp share on a co-op phone.
func display_phase() -> int:
	return _disp_phase if net_puppet else _phase


## 1.0.1 (22/11): boss fights are 3-10x longer now, so the phase changes at
## 66% and 33% must be felt: a banner, a shake and escorts called in (the
## playtest favourites, kamikaze REAPERs, from sector 8). Main bosses only;
## puppets leave it to the server. Escorts use randf, not GameRng, so a
## friend challenge's seeded waves stay identical whatever the boss timing.
func _on_phase_up(new_phase: int) -> void:
	if net_puppet:
		return
	EventBus.screen_shake_requested.emit(10.0, 0.35)
	var types: Array[int] = []
	if not mini:
		types = Boss.escort_types(GameState.current_level, new_phase)
	if new_phase >= 2:
		_banner(tr("THE LOCKS FIGHT BACK!") if type == Type.FINAL else tr("ENRAGED!"), 1.8, SbTheme.DANGER, SbTheme.HEADING)
	elif types.has(Enemy.Type.REAPER):
		_banner(tr("KAMIKAZES INCOMING!"))
	else:
		_banner(tr("ESCORTS INCOMING!"))
	# 22/11 audit (fairness): escorts appear BESIDE the boss after a 1 s warning
	# ring, never out of nowhere in the same instant as a boss volley; they skip
	# the 1.0.1 pace/tough hull (escort = true), so a kamikaze dies to a few shots.
	var i: int = 0
	for t in types:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var off: float = boss_size * 0.55 + 50.0 + float(i / 2) * 70.0
		var at := Vector2(clampf(global_position.x + side * off, 50.0, _viewport_size.x - 50.0), maxf(90.0, global_position.y - 20.0))
		var marker: Node2D = EscortMarkerScript.new()
		marker.position = at
		marker.secs = ESCORT_WARN_SECS
		marker.enemy_type = t
		get_parent().add_child.call_deferred(marker)
		i += 1


const FIRST_BOSS_SECTOR: int = 4
const BEAM_GIFT_LEVELS: int = 2


func _give_beam_gift() -> void:
	var p: Node = get_tree().get_first_node_in_group(&"player")
	if p == null or not "weapon_levels" in p:
		return
	var wt: int = 1   # Player.WeaponType.BEAM
	p.weapon_levels[wt] = mini(int(p.max_power_level), int(p.weapon_levels.get(wt, 1)) + BEAM_GIFT_LEVELS)
	p._refresh_derived_power()
	AudioManager.play_pickup(&"power_beam")
	# Clarity pass 27/11: the one boss tip that matters, as a big hint line under the boss (was a thin pink
	# 30 px word at the ship that most kids missed, frame 83). Same text, same moment.
	_banner(tr("BEAM +2! HOLD IT ON THE BOSS"), 3.0, MobileFireWheel.COLORS[1], HINT_PX)


## Escort types called at a phase change (1 = 66%, 2 = 33%).
static func escort_types(lvl: int, phase: int) -> Array[int]:
	var out: Array[int] = []
	var n: int = 2 if phase <= 1 else 3
	for i in n:
		if lvl < 8:
			out.append(Enemy.Type.GRUNT if i % 2 == 0 else Enemy.Type.DODGER)
		elif lvl < 16:
			out.append(Enemy.Type.REAPER if i == 0 else Enemy.Type.DODGER)
		elif lvl < 22:
			out.append(Enemy.Type.REAPER)
		else:
			out.append(Enemy.Type.SHADE if i == n - 1 else Enemy.Type.REAPER)
	return out


func _update_firing(delta: float) -> void:
	if not _entry_done:
		return
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	# Cycle through this boss's available patterns. Phase shortens cooldowns.
	# Bosses fire much more aggressively now — base interval roughly halved.
	var base_cd: float = 0.85
	if _phase == 1:
		base_cd = 0.55
	elif _phase == 2:
		base_cd = 0.35
	_fire_timer = base_cd * fire_cd_mul
	if type == Type.BOSS2 and not shell_broken:
		_fire_timer *= 1.6   # turrets carry the fight while the shell holds
	_pattern_idx = (_pattern_idx + 1) % 3
	match type:
		Type.BOSS1:
			_pattern_aimed_burst() if _pattern_idx == 0 else _pattern_light_spread()
		Type.BOSS2:
			_pattern_shell_volley() if _pattern_idx == 0 else _pattern_fan()
		Type.BOSS3:
			if _pattern_idx == 0:
				_pattern_radial(8)
			elif _pattern_idx == 1:
				_pattern_aimed_burst()
			else:
				_pattern_spread()
		Type.BOSS4:
			if _pattern_idx == 0:
				_pattern_radial(12)
			elif _pattern_idx == 1:
				_pattern_spiral()
			else:
				_pattern_aimed_burst()
		Type.BOSS5:
			if _pattern_idx == 0:
				_pattern_spiral()
			elif _pattern_idx == 1:
				_pattern_radial(10)
			else:
				_pattern_fan()
		Type.FINAL:
			if _has_locks():
				# each weapon fires from its own lock while that lock stands; the wait follows the shot count
				var n: int = _final_lock_fire()
				_fire_timer = (float(n) / float(FINAL_FIRE_RATE[_phase]) if n > 0 else 0.5) * fire_cd_mul
			elif _pattern_idx == 0:
				_pattern_radial(16)
				if _phase >= 2:
					_pattern_homing(2)   # last third: missiles join the ring
			elif _pattern_idx == 1:
				_pattern_spiral()
			else:
				_pattern_shell_volley()
		Type.ARCHON:
			if _pattern_idx == 0:
				_pattern_spiral()
			elif _pattern_idx == 1:
				_pattern_radial(14)
			else:
				# Its signature: a telegraphed beam that sweeps with the hull.
				_pattern_beam()
				_pattern_aimed_burst()
		Type.HERALD:
			if _pattern_idx == 0:
				_pattern_fan()
			elif _pattern_idx == 1:
				_pattern_radial(12)
			else:
				_pattern_homing(3)


# --- Attack patterns ---

## One telegraphed beam straight down from the hull. It follows the boss, so
## the sideways drift sweeps it. Never two at once.
var _beam: EnemyBeam = null

func _pattern_beam() -> void:
	if _beam != null and is_instance_valid(_beam) and not _beam.is_queued_for_deletion():
		return
	var beam: EnemyBeam = preload("res://scripts/EnemyBeam.gd").new()
	beam.emitter = self
	beam.offset = Vector2(0.0, boss_size * 0.30)
	beam.damage = maxi(1, int(round(10.0 * bullet_dmg_mul)))
	beam.width = 64.0
	beam.charge_secs = 1.1
	beam.fire_secs = 0.9
	beam.beam_color = accent_color.lerp(primary_color, 0.5)
	beam.from_boss = true
	get_parent().add_child(beam)
	_beam = beam


## `count` homing missiles fanned out to the sides; they curve in for ~2.4 s.
func _pattern_homing(count: int) -> void:
	for i in count:
		var k: float = 0.0 if count == 1 else float(i) / float(count - 1) * 2.0 - 1.0   # -1..1
		var m: EnemyBullet = EnemyBulletScript.new()
		m.position = global_position + Vector2(k * boss_size * 0.35, boss_size * 0.25)
		m.direction = Vector2.DOWN.rotated(-k * 0.9)
		m.damage = maxi(1, int(round(7.0 * bullet_dmg_mul)))
		m.style = EnemyBullet.Style.DART
		m.speed_override = 270.0
		m.radius_override = 8.0
		m.color_override = Color(1.0, 0.55, 0.20)
		m.homing_turn_rate = 1.7
		m.homing_secs = 2.4
		m.from_boss = true
		get_parent().add_child(m)

func _pattern_aimed_burst() -> void:
	var player := Targeting.nearest_ship(get_tree(), global_position)
	if player == null:
		return
	var dir: Vector2 = (player.global_position - global_position).normalized()
	for off in [-0.18, 0.0, 0.18]:
		_spawn_bullet(dir.rotated(off), 5, EnemyBullet.Style.DART)


func _pattern_spread() -> void:
	for off in [-0.45, -0.22, 0.0, 0.22, 0.45]:
		_spawn_bullet(Vector2.DOWN.rotated(off), 6, EnemyBullet.Style.SHELL)


func _pattern_light_spread() -> void:
	for off in [-0.40, 0.0, 0.40]:
		_spawn_bullet(Vector2.DOWN.rotated(off), 6, EnemyBullet.Style.SHELL)


func _pattern_shell_volley() -> void:
	for off in [-0.30, -0.10, 0.10, 0.30]:
		_spawn_bullet(Vector2.DOWN.rotated(off), 7, EnemyBullet.Style.SHELL)


func _pattern_fan() -> void:
	for off in [-0.55, -0.33, -0.11, 0.11, 0.33, 0.55]:
		_spawn_bullet(Vector2.DOWN.rotated(off), 5, EnemyBullet.Style.PLASMA)


func _pattern_radial(count: int) -> void:
	for i in count:
		var ang: float = (TAU / float(count)) * float(i) + _time * 0.4
		_spawn_bullet(Vector2.RIGHT.rotated(ang), 5, EnemyBullet.Style.ORB)


func _pattern_spiral() -> void:
	# Tight rotating spiral — fewer bullets, but rotates each volley for sweep
	var arms: int = 5
	var base_ang: float = _time * 1.5
	for i in arms:
		var ang: float = base_ang + (TAU / float(arms)) * float(i)
		_spawn_bullet(Vector2.RIGHT.rotated(ang), 4, EnemyBullet.Style.SPARK)


func _spawn_bullet(dir: Vector2, dmg: int, style: int) -> void:
	_spawn_bullet_at(global_position + dir * (boss_size * 0.45), dir, dmg, style)


func _spawn_bullet_at(at: Vector2, dir: Vector2, dmg: int, style: int) -> void:
	var bullet: EnemyBullet = EnemyBulletScript.new()
	bullet.position = at
	bullet.direction = dir
	bullet.damage = maxi(1, int(round(float(dmg) * bullet_dmg_mul)))
	bullet.style = style
	bullet.from_boss = true   # Beam can't vaporize boss fire
	get_parent().add_child(bullet)


# --- Damage / death ---

func take_damage(amount: int) -> void:
	if net_puppet:
		# The server applies armour and the shell shield; show which it was.
		if core_shielded():
			_shield_ping = 1.0
			AudioManager.play_boss_block()
		else:
			_hit_flash = 1.0
			AudioManager.play_boss_hit()
		Net.report_hit(net_id, amount)
		return
	# Armor reduces incoming damage but minimum 1 still chips through
	_apply_core_damage(max(1, amount - armor))


func _apply_core_damage(net: int) -> void:
	if hp <= 0:
		return
	if core_shielded():
		# 21/11 (second pass): the shell TAKES the hit. A shot that lands on
		# the core while plates stand goes to the weakest plate in full, so
		# shooting the boss anywhere breaks the shell, plate by plate. Before,
		# 85% of it vanished and the player had to find and aim at each plate
		# ("still no idea how to hit the plates"). The core loses nothing.
		# What a plate cannot hold spills to the next one, then to the core.
		_shield_ping = 1.0
		AudioManager.play_boss_block()
		var plate: BossPart = _weakest_shell_plate()
		while net > 0 and plate != null:
			var take: int = mini(net, plate.hp)
			net -= take
			plate.take_raw(take)
			plate = _weakest_shell_plate()
		if net <= 0 or hp <= 0:
			return
	hp -= net
	_hit_flash = 1.0
	if hp > 0:
		AudioManager.play_boss_hit()
	if hp <= 0:
		_die()


## CO-OP: the server says the boss died. The same show as _die(), but the
## drops arrive from the server as pickups and only the phone that landed
## the kill gets the score and the popup.
func net_kill(mine: bool) -> void:
	_dying = true
	if _has_locks() and not giant_free:
		giant_free = true   # the server's last lock broke: the KILL can come before its snapshot
		_lock_bursts()
	for p in live_parts():
		p.destroy(true)
	if mine:
		GameState.add_score(reward)
		GameState.mission_kills += 1
	var host: Node = get_parent()
	if host != null:
		AudioManager.play_explosion(&"boss")
		if giant_free:
			_finale_victory_show(host)
		else:
			Juice.boss_death(global_position, boss_size, primary_color, host)
		for i in (0 if giant_free else 5):
			var burst: EnemyExplosion = EnemyExplosionScript.new()
			burst.position = global_position + Vector2(randf_range(-60, 60), randf_range(-40, 40))
			burst.burst_radius = boss_size * 0.55
			burst.sound = &"none"
			burst.spark_count = 22
			burst.debris_count = 12
			burst.smoke_count = 10
			burst.base_color = primary_color
			host.add_child(burst)
		if mine:
			var popup: ScorePopup = ScorePopupScript.new()
			popup.amount = reward
			popup.position = global_position + Vector2(0, -boss_size * 0.4)
			host.add_child(popup)
	EventBus.screen_shake_requested.emit(12.0 if mini else 18.0, 0.6 if mini else 0.8)
	_feel_death()
	queue_free()


func _die() -> void:
	if _dying and giant_free:
		return   # the finale's victory runs once
	_dying = true
	for p in live_parts():
		p.destroy(true)
	GameState.add_score(reward)
	GameState.mission_kills += 1
	# Big multi-stage explosion: five bursts now, a string of blasts after,
	# a flash, a freeze and one long boom
	AudioManager.play_explosion(&"boss")
	if giant_free:
		_finale_victory_show(get_parent())
	else:
		Juice.boss_death(global_position, boss_size, primary_color, get_parent())
	for i in (0 if giant_free else 5):
		var burst: EnemyExplosion = EnemyExplosionScript.new()
		burst.position = global_position + Vector2(randf_range(-60, 60), randf_range(-40, 40))
		burst.burst_radius = boss_size * 0.55
		burst.sound = &"none"
		burst.spark_count = 22
		burst.debris_count = 12
		burst.smoke_count = 10
		burst.base_color = primary_color
		get_parent().add_child(burst)
	# Score popup — extra big
	var popup: ScorePopup = ScorePopupScript.new()
	popup.amount = reward
	popup.position = global_position + Vector2(0, -boss_size * 0.4)
	get_parent().add_child(popup)
	# Reward shower — multiple drops so the player feels it
	# Boss reward shower — one POWER pickup of EACH weapon type so the kill
	# meaningfully levels the player regardless of which weapon they're
	# currently using. WEAPON_CHANGE pickup is gone (player switches manually
	# now via middle mouse button).
	if mini:
		# Mini-boss: a torpedo, a health patch and pocket money. No power-up
		# (the soft power cap and the sector economy stay as tuned).
		_drop(Pickup.Type.HEALTH_MEDIUM, Vector2(-40, 20))
		_drop(Pickup.Type.TORPEDO, Vector2(40, 20))
		_drop_money(150, Vector2(0, 40))
		EventBus.screen_shake_requested.emit(12.0, 0.6)
		_feel_death()
		queue_free()
		return
	_drop(Pickup.Type.HEALTH_FULL, Vector2(-60, 20))
	# 6/11: one power-up for the weakest weapon (was one of each); the
	# difference is paid in money so the starbase shop matters.
	var bp: int = Pickup.boss_power_drop(get_tree())
	if bp >= 0:
		_drop(bp, Vector2(0, 20))
	_drop(Pickup.Type.TORPEDO, Vector2(60, 20))
	_drop_money(200, Vector2(20, 40))
	_drop_money(200, Vector2(-40, 40))
	_drop_money(200, Vector2(-20, -10))
	EventBus.screen_shake_requested.emit(18.0, 0.8)
	# Cleanup HUD bits
	_feel_death()
	queue_free()


## Death show (display only): the bar shatters, `defeated` tells the HUD and the
## music, and the bar pieces are freed.
func _feel_death() -> void:
	if _hp_bar_bg != null and _hp_bar_bg.visible and is_inside_tree():
		var rect := Rect2(_hp_bar_bg.position, _hp_bar_bg.size)
		Juice.bar_shatter(get_parent(), rect, [Color(1, 1, 1), _hp_bar.color, Color(0.95, 0.25, 0.25), Color(0.2, 0.22, 0.4)], _fx_rng)
	defeated.emit(self)
	for n in [_hp_bar, _hp_bar_bg, _hp_label, _hp_trail, _hp_frame] + _hp_notches:
		if n != null and is_instance_valid(n):
			n.queue_free()


func _drop(t: int, off: Vector2) -> void:
	var pickup: Pickup = PickupScript.new()
	pickup.type = t
	pickup.position = global_position + off
	# Deferred: drops usually spawn from inside an area_entered callback
	# (bullet / ram kill), where adding an Area2D trips "Can't change this
	# state while flushing queries".
	get_parent().add_child.call_deferred(pickup)


func _drop_money(value: int, off: Vector2) -> void:
	if Pickup.merge_into_existing(get_tree(), global_position + off, value):
		return
	var pickup: Pickup = PickupScript.new()
	pickup.type = Pickup.Type.MONEY
	pickup.money_value = value
	pickup.position = global_position + off
	# Deferred: drops usually spawn from inside an area_entered callback
	# (bullet / ram kill), where adding an Area2D trips "Can't change this
	# state while flushing queries".
	get_parent().add_child.call_deferred(pickup)


func _on_area_entered(_area: Area2D) -> void:
	pass


# --- HUD bar ---

const HP_BAR_H: float = 18.0   ## 14 -> 18 (27/11 boss feel)

func _hp_bar_width() -> float:
	return clampf(boss_size * 1.15, 240.0, _viewport_size.x * 0.7)


func _update_hp_bar() -> void:
	if _hp_bar == null:
		return
	var pct: float = clamp(float(hp) / float(max_hp), 0.0, 1.0) if not _has_locks() else bar_real_frac()
	# 6/11: the bar rides just under the boss (where the player is looking)
	# instead of a strip at the top of the screen. Kept on screen.
	var w: float = _hp_bar_width()
	var x: float = clampf(global_position.x - w * 0.5, 8.0, _viewport_size.x - 8.0 - w)
	var y: float = clampf(global_position.y + boss_size * 0.5 + 10.0, 70.0, _viewport_size.y * 0.62)
	var f: float = 3.0   # frame
	_hp_frame.size = Vector2(w + 2.0 * f + 4.0, HP_BAR_H + 2.0 * f + 4.0)
	_hp_frame.position = Vector2(x - f - 2.0, y - f - 2.0)
	_hp_bar_bg.size = Vector2(w + 4.0, HP_BAR_H + 4.0)
	_hp_bar_bg.position = Vector2(x - 2.0, y - 2.0)
	_hp_bar.position = Vector2(x, y)
	if _hp_label != null:
		_hp_label.size = Vector2(minf(w + 160.0, _viewport_size.x - 16.0), 40)
		_hp_label.position = Vector2(clampf(x + w * 0.5 - _hp_label.size.x * 0.5, 8.0, _viewport_size.x - 8.0 - _hp_label.size.x), y + HP_BAR_H + f + 4.0)
	# 27/11: the fill is a DRAWN value: it counts up from empty after the arrival
	# and always shows the smaller of that count and the real share.
	var shown: float = bar_shown_frac()
	_hp_bar.size = Vector2(w * shown, HP_BAR_H)
	# Recent damage: a white strip holds where the bar was, then catches up.
	var dt: float = get_process_delta_time()
	if shown >= bar_trail:
		bar_trail = shown
		_bar_trail_hold = 0.0
	else:
		_bar_trail_hold += dt
		if _bar_trail_hold >= TRAIL_HOLD:
			bar_trail = maxf(shown, bar_trail - TRAIL_SPEED * dt * maxf(0.35, bar_trail - shown + 0.2))
	_hp_trail.position = Vector2(x, y)
	_hp_trail.size = Vector2(w * bar_trail, HP_BAR_H)
	for i in _hp_notches.size():
		var n: ColorRect = _hp_notches[i]
		var at: float = [0.66, 0.33][i] if _hp_notches.size() == 2 else float(i + 1) / float(_hp_notches.size() + 1)
		n.position = Vector2(x + w * at - 1.5, y)
		n.size = Vector2(3.0, HP_BAR_H)
	# phase 2: the frame glows red with the boss's pulse
	if display_phase() >= 2 and not giant_free:
		var k: float = 0.5 + 0.5 * sin(_time * TAU * ENRAGED_PULSE_HZ) if SbKit.animating() else 0.5
		_hp_frame.color = Color(1.0, lerpf(0.75, 0.25, k), lerpf(0.75, 0.25, k), 0.95)
	else:
		_hp_frame.color = Color(1.0, 1.0, 1.0, 0.85)
	# Color shifts red→orange as boss is hurt
	if pct > 0.66:
		_hp_bar.color = Color(0.95, 0.25, 0.25)
	elif pct > 0.33:
		_hp_bar.color = Color(1.0, 0.55, 0.20)
	else:
		_hp_bar.color = Color(1.0, 0.85, 0.20)
	# 21/11: while the shell holds, the bar turns steel blue and the label
	# counts the plates, so "my shots do nothing" has a visible reason.
	var plates: int = shell_plates_left()
	if _has_locks():
		_hp_bar.color = FINAL_BAR_GOLD   # the finale's bar is the locks' gold, never the red of a hurt boss
	elif plates > 0:
		# The bar shows the SHELL while it holds, so every hit visibly counts.
		_hp_bar.color = Color(0.45, 0.62, 0.80)
	if _hp_label != null:
		var want: String = tr(boss_name) if plates <= 0 else (tr("%s  ·  LOCKS %d") if _has_locks() else tr("%s  ·  SHELL %d")) % [tr(boss_name), plates]
		if _hp_label.text != want:
			SbKit.set_text(_hp_label, want)


# --- Smoke (reuses Enemy's idea but bigger) ---

func _update_smoke(delta: float) -> void:
	if not _smoke.is_empty():
		var alive: Array = []
		for puff in _smoke:
			puff.age += delta
			if puff.age < puff.life:
				puff.pos += puff.drift * delta
				alive.append(puff)
		_smoke = alive
	if hp <= 0 or hp >= max_hp:
		return
	var damage_pct: float = 1.0 - (float(hp) / float(max_hp))
	var interval: float = lerp(0.20, 0.05, damage_pct)
	_smoke_emit_timer -= delta
	if _smoke_emit_timer > 0.0:
		return
	_smoke_emit_timer = interval
	var half: float = boss_size * 0.4
	_smoke.append({
		"pos": Vector2(randf_range(-half, half), randf_range(-half * 0.6, half * 0.4)),
		"age": 0.0,
		"life": randf_range(0.8, 1.4),
		"radius": randf_range(boss_size * 0.06, boss_size * 0.12) * (0.7 + damage_pct * 0.7),
		"drift": Vector2(randf_range(-15, 15), randf_range(-50, -25)),
	})


# --- Drawing ---

## Sprite tint with the enraged look (phase 2): a slow red pulse, a steady red
## tint with reduce-motion.
func _feel_tint() -> Color:
	if display_phase() < 2 or not shown_arrived or giant_free:   # a freed giant is not enraged (finale)
		return _sprite_tint
	var k: float = 0.5
	if SbKit.animating():
		k = 0.5 + 0.5 * sin(_time * TAU * ENRAGED_PULSE_HZ)
	return _sprite_tint * Color(1.0, lerpf(0.7, 0.38, k), lerpf(0.64, 0.32, k))


func _draw() -> void:
	var body_color: Color = primary_color.lerp(Color(1, 1, 1), _hit_flash)
	if _sprite != null:
		# Sprite handles the body — just keep hit flash + smoke overlay alive.
		_sprite.modulate = _feel_tint().lerp(Color(2.5, 2.5, 2.5), _hit_flash)
	else:
		match type:
			Type.BOSS1:
				_draw_boss1(body_color)
			Type.BOSS2:
				_draw_boss2(body_color)
			Type.BOSS3:
				_draw_boss3(body_color)
			Type.BOSS4:
				_draw_boss4(body_color)
			Type.BOSS5:
				_draw_boss5(body_color)
			Type.FINAL:
				_draw_final(body_color)
	# Shield bubble over the core while plates hold; flares on a blocked hit
	if not _parts.is_empty() and core_shielded():
		var sr: float = maxf(hit_half.x, hit_half.y) * 1.35
		var sa: float = 0.18 + 0.10 * sin(_time * 3.0) + 0.45 * _shield_ping
		draw_arc(Vector2.ZERO, sr, 0.0, TAU, 40, Color(accent_color.r, accent_color.g, accent_color.b, sa), 3.0 + 3.0 * _shield_ping, true)
	# Smoke overlay
	for puff in _smoke:
		var k: float = 1.0 - (puff.age / puff.life)
		if k <= 0.0:
			continue
		var r: float = puff.radius * (0.7 + 1.1 * (1.0 - k))
		var a: float = clamp(k, 0.0, 1.0)
		draw_circle(puff.pos, r * 1.7, Color(0.78, 0.78, 0.82, a * 0.55))
		draw_circle(puff.pos, r, Color(0.92, 0.90, 0.90, a * 0.85))
		var ember: float = clamp(k * 1.4 - 0.2, 0.0, 1.0)
		if ember > 0.0:
			draw_circle(puff.pos, r * 0.5, Color(1.0, 0.55, 0.20, ember * 0.9))


# --- Per-boss draw routines (all procedural, no sprite assets) ---

func _draw_boss1(c: Color) -> void:
	# Hornet Queen — wide insectoid frame, twin wing fins, glowing eye row
	var w: float = boss_size
	var h: float = boss_size * 0.7
	# Wings
	var wing_l := PackedVector2Array([
		Vector2(-w * 0.15, 0), Vector2(-w * 0.55, -h * 0.35),
		Vector2(-w * 0.55, h * 0.05), Vector2(-w * 0.20, h * 0.20),
	])
	var wing_r := PackedVector2Array([
		Vector2(w * 0.15, 0), Vector2(w * 0.55, -h * 0.35),
		Vector2(w * 0.55, h * 0.05), Vector2(w * 0.20, h * 0.20),
	])
	draw_colored_polygon(wing_l, Color(c.r * 0.6, c.g * 0.6, c.b * 0.6))
	draw_colored_polygon(wing_r, Color(c.r * 0.6, c.g * 0.6, c.b * 0.6))
	# Body
	draw_circle(Vector2.ZERO, w * 0.22, c)
	draw_circle(Vector2(0, h * 0.20), w * 0.18, Color(c.r * 0.85, c.g * 0.85, c.b * 0.85))
	draw_circle(Vector2(0, h * 0.35), w * 0.13, Color(c.r * 0.7, c.g * 0.7, c.b * 0.7))
	# Eye row — five glowing eyes
	for i in 5:
		var ex: float = (-2.0 + float(i)) * w * 0.06
		draw_circle(Vector2(ex, -w * 0.05), 5, Color(1.0, 1.0, 0.5))
		draw_circle(Vector2(ex, -w * 0.05), 2.5, Color.WHITE)
	# Mandibles
	draw_line(Vector2(-w * 0.08, h * 0.40), Vector2(-w * 0.18, h * 0.50), accent_color, 4)
	draw_line(Vector2(w * 0.08, h * 0.40), Vector2(w * 0.18, h * 0.50), accent_color, 4)


func _draw_boss2(c: Color) -> void:
	# Iron Tortoise — armored hex shell with rivets and central cannon
	var r: float = boss_size * 0.45
	# Outer hex shell
	var hex := PackedVector2Array()
	for i in 6:
		var a: float = TAU / 6.0 * float(i) + PI / 6.0
		hex.append(Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(hex, Color(c.r * 0.7, c.g * 0.7, c.b * 0.7))
	# Inner hex highlight
	var hex2 := PackedVector2Array()
	for i in 6:
		var a2: float = TAU / 6.0 * float(i) + PI / 6.0
		hex2.append(Vector2(cos(a2), sin(a2)) * r * 0.78)
	draw_colored_polygon(hex2, c)
	# Rivets
	for i in 6:
		var a3: float = TAU / 6.0 * float(i) + PI / 6.0
		var p: Vector2 = Vector2(cos(a3), sin(a3)) * r * 0.88
		draw_circle(p, 5, Color(0.2, 0.2, 0.22))
	# Central armored core
	draw_circle(Vector2.ZERO, r * 0.40, Color(0.3, 0.3, 0.35))
	draw_circle(Vector2.ZERO, r * 0.32, accent_color)
	draw_circle(Vector2.ZERO, r * 0.18, Color(1, 1, 1, 0.85))
	# Cannon barrels (4)
	for ang in [-0.45, -0.15, 0.15, 0.45]:
		var d: Vector2 = Vector2.DOWN.rotated(ang)
		draw_line(d * r * 0.4, d * r * 0.95, Color(0.25, 0.25, 0.28), 8)
		draw_circle(d * r * 0.95, 6, accent_color)


func _draw_boss3(c: Color) -> void:
	# Hive Mother — bulbous abdomen with orbiting drone-eggs
	var r: float = boss_size * 0.40
	# Abdomen (large oval)
	for i in 5:
		var k: float = 1.0 - float(i) * 0.15
		draw_circle(Vector2(0, float(i) * 6), r * k, Color(c.r * (0.7 + float(i) * 0.05), c.g * (0.7 + float(i) * 0.05), c.b * (0.7 + float(i) * 0.05)))
	# Glowing brood spots
	for i in 7:
		var ang: float = float(i) * 0.9 + _time * 0.3
		var d: float = r * 0.55
		var p: Vector2 = Vector2(cos(ang) * d, sin(ang) * d * 0.7 + 6)
		draw_circle(p, 8, accent_color)
		draw_circle(p, 4, Color(1, 1, 1, 0.95))
	# Mandible head
	draw_circle(Vector2(0, -r * 0.85), r * 0.35, Color(c.r * 0.8, c.g * 0.8, c.b * 0.8))
	draw_circle(Vector2(-r * 0.12, -r * 0.85), 5, Color(1, 0.4, 0.4))
	draw_circle(Vector2(r * 0.12, -r * 0.85), 5, Color(1, 0.4, 0.4))
	# Orbiting drone-eggs (cosmetic, animated)
	for i in 4:
		var oang: float = _time * 1.2 + float(i) * (TAU / 4.0)
		var op: Vector2 = Vector2(cos(oang), sin(oang)) * r * 1.25
		draw_circle(op, 9, accent_color)
		draw_circle(op, 5, c)


func _draw_boss4(c: Color) -> void:
	# Crystal Prism — rotating diamond facets with rainbow inner glow
	var r: float = boss_size * 0.45
	var spin: float = _time * 0.7
	# Outer shards (8 facets)
	for i in 8:
		var a1: float = spin + TAU / 8.0 * float(i)
		var a2: float = spin + TAU / 8.0 * float(i + 1)
		var p1: Vector2 = Vector2(cos(a1), sin(a1)) * r
		var p2: Vector2 = Vector2(cos(a2), sin(a2)) * r
		var poly := PackedVector2Array([Vector2.ZERO, p1, p2])
		var shade: float = 0.6 + 0.4 * sin(_time * 2.0 + float(i))
		draw_colored_polygon(poly, Color(c.r * shade, c.g * shade, c.b * shade, 0.85))
	# Inner core
	draw_circle(Vector2.ZERO, r * 0.45, Color(c.r * 1.2, c.g * 1.2, c.b * 1.2, 0.95))
	draw_circle(Vector2.ZERO, r * 0.30, Color.WHITE)
	# Outline
	for i in 8:
		var a3: float = spin + TAU / 8.0 * float(i)
		var p: Vector2 = Vector2(cos(a3), sin(a3)) * r
		draw_line(Vector2.ZERO, p, accent_color, 2)


func _draw_boss5(c: Color) -> void:
	# Void Reaper — sinister scythe-shaped silhouette with red eye
	var r: float = boss_size * 0.45
	# Cloak/body
	var cloak := PackedVector2Array([
		Vector2(-r * 0.7, -r * 0.5),
		Vector2(r * 0.7, -r * 0.5),
		Vector2(r * 0.95, r * 0.4),
		Vector2(0, r * 0.85),
		Vector2(-r * 0.95, r * 0.4),
	])
	draw_colored_polygon(cloak, Color(c.r * 0.5, c.g * 0.5, c.b * 0.5))
	# Inner cloak
	var cloak2 := PackedVector2Array([
		Vector2(-r * 0.55, -r * 0.35),
		Vector2(r * 0.55, -r * 0.35),
		Vector2(r * 0.75, r * 0.30),
		Vector2(0, r * 0.65),
		Vector2(-r * 0.75, r * 0.30),
	])
	draw_colored_polygon(cloak2, c)
	# Hood opening (dark)
	draw_circle(Vector2(0, -r * 0.10), r * 0.32, Color(0.05, 0.0, 0.10))
	# Single glowing red eye
	draw_circle(Vector2(0, -r * 0.10), r * 0.13, Color(1, 0.15, 0.15))
	draw_circle(Vector2(0, -r * 0.10), r * 0.06, Color(1, 0.6, 0.6))
	# Scythe blades on each side (curved arcs)
	draw_arc(Vector2(-r * 0.85, 0), r * 0.55, -PI * 0.3, PI * 0.6, 22, accent_color, 6, true)
	draw_arc(Vector2(r * 0.85, 0), r * 0.55, PI * 0.4, PI * 1.3, 22, accent_color, 6, true)


func _draw_final(c: Color) -> void:
	# The Skybreaker — massive multi-ring battle station
	var r: float = boss_size * 0.48
	# Outer ring
	draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color(c.r * 0.5, c.g * 0.5, c.b * 0.5), 8, true)
	draw_arc(Vector2.ZERO, r * 0.92, 0, TAU, 64, Color(c.r * 0.7, c.g * 0.7, c.b * 0.7), 4, true)
	# Spokes (8) — rotating
	var spin: float = _time * 0.4
	for i in 8:
		var a: float = spin + TAU / 8.0 * float(i)
		var p1: Vector2 = Vector2(cos(a), sin(a)) * r * 0.40
		var p2: Vector2 = Vector2(cos(a), sin(a)) * r * 0.92
		draw_line(p1, p2, Color(c.r * 0.6, c.g * 0.6, c.b * 0.6), 10)
		# Turret at the end
		draw_circle(p2, 9, Color(0.3, 0.3, 0.32))
		draw_circle(p2, 5, accent_color)
	# Core hub
	draw_circle(Vector2.ZERO, r * 0.40, Color(c.r * 0.8, c.g * 0.8, c.b * 0.8))
	draw_circle(Vector2.ZERO, r * 0.32, c)
	draw_circle(Vector2.ZERO, r * 0.22, Color(c.r * 1.3, c.g * 1.3, c.b * 1.3))
	# Pulsing core eye
	var pulse: float = 0.85 + 0.15 * sin(_time * 4.0)
	draw_circle(Vector2.ZERO, r * 0.13 * pulse, accent_color)
	draw_circle(Vector2.ZERO, r * 0.07 * pulse, Color.WHITE)
	# Counter-rotating outer shards
	var spin2: float = -_time * 0.6
	for i in 6:
		var a4: float = spin2 + TAU / 6.0 * float(i)
		var sp: Vector2 = Vector2(cos(a4), sin(a4)) * r * 1.10
		draw_circle(sp, 7, accent_color)
