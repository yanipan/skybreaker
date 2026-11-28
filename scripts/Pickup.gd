extends Area2D
class_name Pickup
## Drop from destroyed enemies. Falls slowly, picked up on player overlap.
## Visuals are fully procedural — each type has a glowing capsule with an
## animated halo, a rotating accent ring, an icon, and shimmer highlights.

## NOTE: POWER (legacy generic) is kept for save compatibility and the boss
## drop fallback, but normal enemy/asteroid drops now roll one of the three
## per-weapon variants below. Each variant levels its matching weapon slot
## independently — the player picks which one matters by switching weapons.
enum Type {
	HEALTH_SMALL,
	HEALTH_MEDIUM,
	HEALTH_FULL,
	POWER,
	TORPEDO,
	MONEY,
	WEAPON_CHANGE,
	LIFE,
	SIDEKICK,
	POWER_PHASER,
	POWER_BEAM,
	POWER_MISSILE,
}

@export var type: Type = Type.HEALTH_SMALL
@export var fall_speed: float = 140.0
@export var pickup_size: float = 32.0
## Range at which the pickup starts drifting toward the player. Inside this
## radius, attraction strength scales up sharply so close pickups snap in.
@export var magnet_radius: float = 180.0
@export var magnet_strength: float = 900.0
var money_value: int = 0  ## Set by Enemy when type == MONEY
## 22/11: a jackpot coin (4% of drops, x3) looks different and says so on pickup.
var jackpot: bool = false
## CO-OP: server pickup id (0 = local). Touching a networked pickup only
## CLAIMS it; the server grants it to the first phone that asked.
var net_id: int = 0
var net_claimed: bool = false
## Sideways throw when the pickup spawns (a drop scattering into several coins).
## Fades out within about half a second, then the normal fall and magnet take over.
var scatter: Vector2 = Vector2.ZERO

var _viewport_size: Vector2
var _time: float = 0.0
# Cached visual properties for the current type — set in _ready
var _radius: float = 18.0
var _color: Color = Color.WHITE
var _accent: Color = Color.WHITE
## 20/11: pickups are 37.5% bigger (25%, then 10% more on 21/11) and turn like discs seen in 3D (a visible edge,
## a front and a back), with twinkles around them. Each one gets its own spin
## speed and starting angle so a scatter of coins does not turn in step.
const SIZE_SCALE: float = 1.375
## The touch button script (no class_name): its torpedo picture is shared with the pickup and its tag.
const _BTN := preload("res://scripts/MobileControlsButton.gd")
## Coin denominations (22/11): silver below GOLD_VALUE, gold, gem from GEM_VALUE.
const GOLD_VALUE: int = 15
const GEM_VALUE: int = 60
## Coin luck (22/11): value x0.7..1.3, and a JACKPOT_CHANCE drop is a 3x gem.
## Base is divided by the jackpot's extra so the average stays `base`.
const JACKPOT_CHANCE: float = 0.04
const JACKPOT_MUL: float = 3.0


static func roll_coin_value(base: int, spread_roll: float, jackpot_roll: float) -> int:
	if base <= 0:
		return base
	var mean_mul: float = 1.0 + JACKPOT_CHANCE * (JACKPOT_MUL - 1.0)
	var v: float = float(base) / mean_mul * lerpf(0.7, 1.3, spread_roll)
	if jackpot_roll < JACKPOT_CHANCE:
		v *= JACKPOT_MUL
	return maxi(1, int(round(v)))


## Solo only: with this many coins already on screen, a new drop adds its value
## to an existing coin instead of spawning another (same money, calmer screen).
const MAX_COINS_ON_SCREEN: int = 16   # 10 -> 16 (Yaniv 22/11: "a bit more coins")
## 0 silver, 1 gold, 2 gem. Only meaningful for MONEY.
var _metal: int = 1


static func coin_metal(value: int) -> int:
	if value >= GEM_VALUE:
		return 2
	if value >= GOLD_VALUE:
		return 1
	return 0


## Coin colour for the current metal: gold colours pass through, silver keeps
## the brightness with a cool grey, gem turns them sapphire blue.
func _mc(c: Color) -> Color:
	match _metal:
		0:
			var l: float = c.r * 0.30 + c.g * 0.59 + c.b * 0.11
			return Color(l * 0.92, l * 0.96, minf(1.0, l * 1.08), c.a)
		2:
			return Color.from_hsv(0.62, minf(1.0, c.s * 0.95), c.v, c.a)
	return c


## Solo: when MAX_COINS_ON_SCREEN coins are already falling, add `value` to the
## coin nearest `pos` and return true (caller spawns nothing). Co-op and the
## room server never merge: the server owns drops there.
static func merge_into_existing(tree: SceneTree, pos: Vector2, value: int) -> bool:
	if tree == null or Net.mode != Net.Mode.OFF or OS.has_feature("dedicated_server"):
		return false
	var coins: Array = []
	for n in tree.get_nodes_in_group(&"pickups"):
		if is_instance_valid(n) and n is Pickup and n.type == Type.MONEY and not n.is_queued_for_deletion():
			coins.append(n)
	if coins.size() < MAX_COINS_ON_SCREEN:
		return false
	var best: Pickup = null
	var best_d: float = INF
	for c in coins:
		var d: float = (c as Pickup).global_position.distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = c
	if best == null:
		return false
	best.add_money_value(value)
	return true


## Grow this coin by `value` (merge). Recolours / resizes for the new denomination.
func add_money_value(value: int) -> void:
	money_value += value
	_resolve_visuals()
	_radius *= SIZE_SCALE
	queue_redraw()
var _spin_phase: float = 0.0
var _spin_speed: float = 1.0
var _twinkle_seed: float = 0.0


## --- Power drop economy (6/11 playtest: everything maxed too fast, shop
## felt optional) ---
## Base drop chances are multiplied by these, and a weapon at or above the
## sector soft cap (3 + sector) gets money instead of a power-up, so levels
## past the curve have to be bought at the starbase.
const ENEMY_POWER_DROP_SCALE: float = 0.6
const ASTEROID_POWER_DROP_SCALE: float = 0.4
const SOFT_CAP_BASE: int = 3

static func power_soft_cap(sector: int) -> int:
	return SOFT_CAP_BASE + sector


static func power_type_for(wt: int) -> int:
	match wt:
		0: return Type.POWER_PHASER
		1: return Type.POWER_BEAM
		_: return Type.POWER_MISSILE


## Roll which power-up to drop. Returns -1 when the rolled weapon is already
## at the sector soft cap (caller drops money instead).
static func roll_power_drop(tree: SceneTree) -> int:
	# 22/11 audit: roll only among weapons still under the cap, so a capped
	# phaser never turns a power-up into money while the beam still needs it.
	var player: Node = tree.get_first_node_in_group(&"player") if tree != null else null
	var open: Array[int] = [0, 1, 2]
	if player != null and "weapon_levels" in player:
		open = []
		for wt in 3:
			if int(player.weapon_levels.get(wt, 1)) < power_soft_cap(GameState.current_level):
				open.append(wt)
	if open.is_empty():
		return -1
	return power_type_for(open[randi() % open.size()])


## Boss reward: one power-up for the weakest weapon still under the cap
## (was one of each). -1 when all three are capped.
static func boss_power_drop(tree: SceneTree) -> int:
	var player: Node = tree.get_first_node_in_group(&"player") if tree != null else null
	if player == null or not "weapon_levels" in player:
		return Type.POWER_PHASER
	var best: int = -1
	var best_lvl: int = 1 << 20
	for wt in 3:
		var lvl: int = int(player.weapon_levels.get(wt, 1))
		if lvl < power_soft_cap(GameState.current_level) and lvl < best_lvl:
			best = wt
			best_lvl = lvl
	return -1 if best < 0 else power_type_for(best)


func _ready() -> void:
	_viewport_size = get_viewport().get_visible_rect().size
	add_to_group(&"pickups")
	_spin_phase = randf() * TAU
	_spin_speed = randf_range(0.85, 1.2)
	_twinkle_seed = randf() * 100.0
	_resolve_visuals()
	_radius *= SIZE_SCALE
	_build_collision()
	_resolve_flight_tag()
	queue_redraw()


## Pick the per-type visual settings once so _draw can stay tight.
func _resolve_visuals() -> void:
	match type:
		Type.HEALTH_SMALL:
			_radius = 16.0
			_color = Color(0.30, 0.95, 0.45)
			_accent = Color(0.70, 1.0, 0.85)
		Type.HEALTH_MEDIUM:
			_radius = 19.0
			_color = Color(0.30, 1.0, 0.45)
			_accent = Color(0.80, 1.0, 0.90)
		Type.HEALTH_FULL:
			_radius = 23.0
			_color = Color(0.50, 1.0, 0.65)
			_accent = Color(0.90, 1.0, 0.95)
		Type.POWER:
			_radius = 19.0
			_color = Color(1.0, 0.85, 0.20)
			_accent = Color(1.0, 1.0, 0.75)
		Type.POWER_PHASER:
			# Cyan/teal — matches the phaser bullet tier color family
			_radius = 19.0
			_color = Color(0.30, 0.90, 1.0)
			_accent = Color(0.80, 0.98, 1.0)
		Type.POWER_BEAM:
			# Clarity pass 27/11: the beam wedge's green on the fire wheel (was magenta, which matched nothing
			# on the HUD; kid panel). The beam picture on its face sets it apart from the green repair cross.
			_radius = 19.0
			_color = MobileFireWheel.COLORS[1]
			_accent = Color(0.92, 1.0, 0.88)
		Type.POWER_MISSILE:
			# Orange/red — matches the missile flame palette
			_radius = 19.0
			_color = Color(1.0, 0.55, 0.15)
			_accent = Color(1.0, 0.90, 0.65)
		Type.TORPEDO:
			# Clarity pass 27/11: the torpedo button's red (was the missile power-up's orange).
			_radius = 19.0
			_color = MobileFireWheel.TORPEDO_COLOR
			_accent = Color(1.0, 0.85, 0.80)
		Type.MONEY:
			# Larger coins for bigger payouts so the player can spot a Tank drop at a glance.
			# 22/11 denominations: silver < 15, gold 15-59, gem 60+ (see coin_metal).
			_metal = coin_metal(money_value)
			if jackpot:
				_metal = 2
			if money_value >= GEM_VALUE:
				_radius = 18.0
			elif money_value >= 50:
				_radius = 17.0
			elif money_value >= GOLD_VALUE:
				_radius = 14.0
			else:
				_radius = 11.0
			_color = _mc(Color(1.0, 0.85, 0.10))
			_accent = _mc(Color(1.0, 0.95, 0.55))
		Type.WEAPON_CHANGE:
			_radius = 22.0
			_color = Color(0.55, 0.85, 1.0)
			_accent = Color(0.95, 0.98, 1.0)
		Type.LIFE:
			# Big rare bonus — pink heart orb. Bigger and more saturated than the
			# health pickups so it reads as exceptional at a glance.
			_radius = 26.0
			_color = Color(1.0, 0.30, 0.55)
			_accent = Color(1.0, 0.85, 0.90)
		Type.SIDEKICK:
			# Rare bonus — teal/cyan companion orb. Same scale as LIFE so the
			# player notices it as an exceptional drop.
			_radius = 26.0
			_color = Color(0.30, 0.95, 0.85)
			_accent = Color(0.85, 1.0, 0.95)


func _draw() -> void:
	# Coins get a special draw — circular metal disc with shine
	if type == Type.MONEY:
		if jackpot:
			# Rainbow halo that turns: luck you can see from across the screen.
			for k in 6:
				var a0: float = _time * 2.4 + TAU * float(k) / 6.0
				draw_arc(Vector2.ZERO, _radius * 2.1, a0, a0 + 0.7, 8, Color.from_hsv(fposmod(float(k) / 6.0 + _time * 0.3, 1.0), 0.8, 1.0, 0.9), 5.0)
		_draw_coin()
	else:
		_draw_orb()
	_draw_twinkles()
	_draw_flight_tag()


## Turn angle of the disc right now. `dwell` (0..0.45) makes it linger when a
## face points at the player and whip through the edge-on moment, so an icon
## stays readable while the thing still clearly spins.
func _spin_angle(speed: float, dwell: float = 0.0) -> float:
	var a: float = _time * speed * _spin_speed + _spin_phase
	return a - dwell * sin(2.0 * a)


## Two or three four-point stars that blink on and off at changing spots near
## the rim: the "this is treasure" glint.
func _draw_twinkles() -> void:
	var r: float = _radius
	var count: int = 3 if r >= 24.0 else 2
	for k in count:
		var clock: float = (_time + _twinkle_seed) / 0.85 + float(k) * 0.37
		var cycle: float = floor(clock)
		var f: float = clock - cycle
		# cheap repeatable "random" spot per twinkle and per cycle
		var h: float = fposmod(sin((cycle + float(k) * 7.3 + _twinkle_seed) * 12.9898) * 43758.5453, 1.0)
		var h2: float = fposmod(sin((cycle + float(k) * 3.1 + _twinkle_seed) * 78.233) * 12345.678, 1.0)
		var ang: float = h * TAU
		var pos := Vector2(cos(ang), sin(ang)) * r * (0.55 + 0.75 * h2)
		var grow: float = sin(f * PI)                      # in, then out
		var arm: float = r * (0.22 + 0.22 * h2) * grow
		if arm < 0.6:
			continue
		var col := Color(1, 1, 1, 0.95 * grow)
		draw_line(pos - Vector2(arm, 0), pos + Vector2(arm, 0), col, 1.6)
		draw_line(pos - Vector2(0, arm), pos + Vector2(0, arm), col, 1.6)
		var d: float = arm * 0.42
		draw_line(pos - Vector2(d, d), pos + Vector2(d, d), Color(1, 1, 1, 0.55 * grow), 1.0)
		draw_line(pos - Vector2(d, -d), pos + Vector2(d, -d), Color(1, 1, 1, 0.55 * grow), 1.0)
		draw_circle(pos, 1.4 * grow + 0.3, col)


# --- Generic glowing orb (shared by health/power/torpedo/weapon-change) ---

func _draw_orb() -> void:
	var pulse: float = 0.92 + 0.08 * sin(_time * 4.0)
	var r: float = _radius * pulse

	# Outer atmospheric halo (very soft)
	draw_circle(Vector2.ZERO, r * 2.4, Color(_color.r, _color.g, _color.b, 0.10))
	draw_circle(Vector2.ZERO, r * 1.8, Color(_color.r, _color.g, _color.b, 0.20))

	# Mid body — translucent fill
	draw_circle(Vector2.ZERO, r * 1.3, Color(_color.r, _color.g, _color.b, 0.45))

	# The token itself: a thick disc turning around its vertical axis. Everything
	# drawn between the two draw_set_transform calls is squeezed sideways by the
	# cosine of the turn, and mirrored when the back faces us, which is exactly
	# what a real turning disc does.
	var turn: float = _spin_angle(2.1, 0.34)
	var c: float = cos(turn)
	var side: float = sin(turn)
	var sx: float = maxf(absf(c), 0.09) * (1.0 if c >= 0.0 else -1.0)
	var lit: float = 0.72 + 0.28 * absf(c)          # edge-on catches less light
	# Thickness: the far rim shows as a darker disc sliding out behind the face
	draw_set_transform(Vector2(-side * r * 0.20, 0.0), 0.0, Vector2(absf(sx), 1.0))
	draw_circle(Vector2.ZERO, r, Color(_color.r * 0.42, _color.g * 0.42, _color.b * 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
	# Face
	draw_circle(Vector2.ZERO, r, Color(_color.r * lit, _color.g * lit, _color.b * lit))
	draw_arc(Vector2.ZERO, r * 0.93, 0.0, TAU, 40, Color(_accent.r, _accent.g, _accent.b, 0.9), maxf(1.5, r * 0.09), true)
	draw_circle(Vector2.ZERO, r * 0.7, Color(minf(_color.r * 1.2, 1.0) * lit, minf(_color.g * 1.2, 1.0) * lit, minf(_color.b * 1.2, 1.0) * lit, 0.9))
	# Specular highlight, rides the face
	draw_circle(Vector2(-r * 0.35, -r * 0.40), r * 0.20, Color(1, 1, 1, 0.75 * absf(c)))
	draw_circle(Vector2(-r * 0.35, -r * 0.40), r * 0.10, Color(1, 1, 1, 0.95 * absf(c)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Nearly edge-on: show the disc's thickness as a solid bar, the strongest 3D cue there is
	if absf(c) < 0.38:
		var w: float = r * 0.24 * (1.0 - absf(c) / 0.38)
		draw_rect(Rect2(-w * 0.5, -r * 0.96, w, r * 1.92), Color(_color.r * 0.5, _color.g * 0.5, _color.b * 0.5), true)
		draw_rect(Rect2(-w * 0.5, -r * 0.96, w * 0.35, r * 1.92), Color(_accent.r, _accent.g, _accent.b, 0.85), true)
	# A flash of light along the leading edge as it whips round
	if absf(side) > 0.55:
		var ex: float = signf(side) * r * absf(sx)
		draw_line(Vector2(ex, -r * 0.8), Vector2(ex, r * 0.8), Color(1, 1, 1, 0.55 * absf(side)), 2.0)

	# Clarity pass 27/11: the picture never turns edge-on. Only the disc spins; what the pickup IS sits on a
	# dark badge that always faces the camera (kid panels: three of five read only by colour, two kids dodged
	# them as enemies). Weapon power shows the same gun picture as the fire wheel plus a green "up" arrow.
	_draw_face_badge(r)

	# Rotating accent ring — orbits the orb so the eye is drawn to it
	var spin: float = _time * 3.5
	var ring_r: float = r * 1.55
	draw_arc(Vector2.ZERO, ring_r, spin, spin + PI * 0.45, 18, _accent, 2.5, true)
	draw_arc(Vector2.ZERO, ring_r, spin + PI, spin + PI * 1.45, 18, _accent, 2.5, true)
	# Small orbital sparks at the ends of the arcs
	for ang in [spin, spin + PI * 0.45, spin + PI, spin + PI * 1.45]:
		var p := Vector2(cos(ang), sin(ang)) * ring_r
		draw_circle(p, 2.2, Color(1, 1, 1, 0.95))

	# HEALTH_FULL gets an extra outer ring + shimmering second halo
	if type == Type.HEALTH_FULL:
		draw_arc(Vector2.ZERO, r * 2.0, 0, TAU, 48, Color(0.70, 1.0, 0.80, 0.55), 2.0, true)
	# WEAPON_CHANGE gets a fast counter-rotating second ring so it reads as "different"
	if type == Type.WEAPON_CHANGE:
		var spin2: float = -_time * 5.5
		draw_arc(Vector2.ZERO, r * 1.85, spin2, spin2 + PI * 0.6, 22, Color(1, 1, 1, 0.7), 2.0, true)
		draw_arc(Vector2.ZERO, r * 1.85, spin2 + PI, spin2 + PI * 1.6, 22, Color(1, 1, 1, 0.7), 2.0, true)


# --- Face-on badge (clarity pass 27/11) ---

## Fire-wheel slot of the gun a power pickup feeds (-1 = not a weapon power).
func weapon_slot() -> int:
	match type:
		Type.POWER_PHASER: return 0
		Type.POWER_BEAM: return 1
		Type.POWER_MISSILE: return 2
		Type.POWER:
			var p := get_tree().get_first_node_in_group(&"player") if is_inside_tree() else null
			return int(p.get("weapon_type")) if p != null and "weapon_type" in p else 0
	return -1


## Art round (28/11, art review finding 5): the face shows a filled, bold picture with its own SHAPE, so
## the kinds no longer differ only by colour. Navy plate with a ring in the pickup's colour (the colour
## family stays), and on it: the cartoon icon set (ui/icons_q, the same pictures as the shop cards) for
## the guns, the torpedo and Pepper; a chunky outlined cross for repairs; the kit's heart for a life; two
## chasing arrows for a weapon change. The "up" arrow and "+1" chips stay. Picture only, no random draws.
const ICON_PHASER: Texture2D = preload("res://assets/sprites/ui/icons_q/phaser.png")
const ICON_BEAM: Texture2D = preload("res://assets/sprites/ui/icons_q/beam.png")
const ICON_MISSILE: Texture2D = preload("res://assets/sprites/ui/icons_q/missile.png")
const ICON_TORPEDO: Texture2D = preload("res://assets/sprites/ui/icons_q/torpedo.png")
const ICON_SIDEKICK: Texture2D = preload("res://assets/sprites/ui/icons_q/sidekick.png")
const PLATE := Color(0.075, 0.09, 0.23)
## Icon square, as a share of the plate's radius (the art fills about 80% of its square, so it pops a
## little past the plate like a sticker).
const ICON_SPAN: float = 2.6


func _draw_face_badge(r: float) -> void:
	var br: float = r * 0.95
	draw_circle(Vector2.ZERO, br + 5.0, SbTheme.OUTLINE)
	draw_circle(Vector2.ZERO, br + 2.5, _color.lightened(0.2))			# ring in the pickup's colour
	draw_circle(Vector2.ZERO, br - 1.0, PLATE)
	var slot := weapon_slot()
	if slot >= 0:
		_draw_icon_tex([ICON_PHASER, ICON_BEAM, ICON_MISSILE][clampi(slot, 0, 2)], Vector2(-br * 0.06, br * 0.04), br)
		_draw_up_arrow(Vector2(br * 0.78, -br * 0.78), br * 0.42)
		return
	match type:
		Type.TORPEDO:
			_draw_icon_tex(ICON_TORPEDO, Vector2(-br * 0.04, br * 0.06), br)
			_draw_plus_one(Vector2(br * 0.7, -br * 0.7), br * 0.6)
		Type.HEALTH_SMALL, Type.HEALTH_MEDIUM, Type.HEALTH_FULL:
			_draw_bold_cross(br * 0.78)
		Type.LIFE:
			SbKit.draw_glyph(self, "heart", Vector2.ZERO, br * 0.78, SbTheme.DANGER)
		Type.SIDEKICK:
			_draw_icon_tex(ICON_SIDEKICK, Vector2.ZERO, br)
		Type.WEAPON_CHANGE:
			_draw_cycle_arrows(br * 0.66)
		_:
			_draw_icon()


func _draw_icon_tex(tex: Texture2D, c: Vector2, br: float) -> void:
	var side: float = br * ICON_SPAN
	draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)


## A chunky repair cross: navy outline, green body, one hard shade and a white gloss (bible 2).
func _draw_bold_cross(s: float) -> void:
	var t: float = s * 0.62
	for pass_i in 2:
		var grow: float = 4.0 if pass_i == 0 else 0.0
		var col: Color = SbTheme.OUTLINE if pass_i == 0 else SbTheme.GOOD
		draw_rect(Rect2(-t * 0.5 - grow, -s - grow, t + grow * 2.0, s * 2.0 + grow * 2.0), col)
		draw_rect(Rect2(-s - grow, -t * 0.5 - grow, s * 2.0 + grow * 2.0, t + grow * 2.0), col)
	var shade := SbTheme.GOOD.darkened(0.3)
	draw_rect(Rect2(t * 0.22, -s, t * 0.28, s * 2.0), shade)
	draw_rect(Rect2(-s, t * 0.22, s * 2.0, t * 0.28), shade)
	draw_rect(Rect2(-t * 0.36, -s + t * 0.16, t * 0.2, s * 0.55), Color(1, 1, 1, 0.85))


## Two arrows chasing each other round a circle: "switch weapon".
func _draw_cycle_arrows(s: float) -> void:
	for k in 2:
		var a0: float = PI * float(k) + 0.35
		var a1: float = a0 + PI - 0.7
		draw_arc(Vector2.ZERO, s * 0.72, a0, a1, 16, SbTheme.OUTLINE, s * 0.42 + 4.0, true)
		draw_arc(Vector2.ZERO, s * 0.72, a0, a1, 16, Color.WHITE, s * 0.42, true)
		var tip := Vector2(cos(a1), sin(a1)) * s * 0.72
		var fwd := Vector2(-sin(a1), cos(a1))
		var out := Vector2(cos(a1), sin(a1))
		var head := PackedVector2Array([tip + fwd * s * 0.55, tip + out * s * 0.42, tip - out * s * 0.42])
		var ring := head.duplicate()
		ring.append(head[0])
		draw_polyline(ring, SbTheme.OUTLINE, 4.0, true)
		draw_colored_polygon(head, Color.WHITE)


## Display round 2 (28/11): the torpedo pickup is a "+1" item, not a second torpedo button (a kid tapped the
## sky, panel B frame 57). A green chip with "+1" sits on its corner, like the weapon pickups' up arrow.
const PLUS_ONE_TEXT := "+1"

static func badge_text(t: int) -> String:
	return PLUS_ONE_TEXT if t == Type.TORPEDO else ""


func _draw_plus_one(c: Vector2, s: float) -> void:
	draw_circle(c, s + 3.0, SbTheme.OUTLINE)
	draw_circle(c, s, SbTheme.GOOD)
	var f: Font = SbTheme.strong_font()
	var px: int = maxi(12, int(s * 1.25))
	var tw: Vector2 = f.get_string_size(PLUS_ONE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_string(f, c + Vector2(-tw.x * 0.5, f.get_ascent(px) * 0.5 - f.get_descent(px) * 0.5), PLUS_ONE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, px, SbTheme.OUTLINE)


## A small green "level up" arrow on a dark disc.
func _draw_up_arrow(c: Vector2, s: float) -> void:
	draw_circle(c, s + 2.0, SbTheme.OUTLINE)
	draw_circle(c, s - 1.0, SbTheme.GOOD)
	var tri := PackedVector2Array([c + Vector2(0, -s * 0.62), c + Vector2(s * 0.55, s * 0.05), c + Vector2(-s * 0.55, s * 0.05)])
	draw_colored_polygon(tri, SbTheme.OUTLINE)
	draw_rect(Rect2(c + Vector2(-s * 0.2, 0), Vector2(s * 0.4, s * 0.55)), SbTheme.OUTLINE)


# --- Per-type icon overlay ---

func _draw_icon() -> void:
	match type:
		Type.HEALTH_SMALL, Type.HEALTH_MEDIUM, Type.HEALTH_FULL:
			_draw_cross_icon()
		Type.POWER:
			_draw_bolt_icon()
		Type.POWER_PHASER:
			# Bolt + small "P" pip so the player learns "blue bolt = phaser"
			_draw_bolt_icon()
		Type.POWER_BEAM:
			# Bolt only — the magenta color does the type-signaling
			_draw_bolt_icon()
		Type.POWER_MISSILE:
			# Bolt only — orange color signals missile family
			_draw_bolt_icon()
		Type.TORPEDO:
			_draw_torpedo_icon()
		Type.WEAPON_CHANGE:
			_draw_weapon_change_icon()
		Type.LIFE:
			_draw_heart_icon()
		Type.SIDEKICK:
			_draw_sidekick_icon()


func _draw_cross_icon() -> void:
	var arm: float = _radius * 0.65
	var thick: float = _radius * 0.28
	# White cross with a subtle drop shadow
	draw_rect(Rect2(-thick * 0.5 + 1, -arm + 1, thick, arm * 2), Color(0, 0, 0, 0.45), true)
	draw_rect(Rect2(-arm + 1, -thick * 0.5 + 1, arm * 2, thick), Color(0, 0, 0, 0.45), true)
	draw_rect(Rect2(-thick * 0.5, -arm, thick, arm * 2), Color.WHITE, true)
	draw_rect(Rect2(-arm, -thick * 0.5, arm * 2, thick), Color.WHITE, true)


func _draw_bolt_icon() -> void:
	# Lightning bolt zigzag
	var s: float = _radius * 0.85
	var pts := PackedVector2Array([
		Vector2(-s * 0.25, -s),
		Vector2(s * 0.45, -s * 0.10),
		Vector2(s * 0.05, -s * 0.10),
		Vector2(s * 0.40, s),
		Vector2(-s * 0.40, s * 0.15),
		Vector2(-s * 0.05, s * 0.15),
	])
	# Drop shadow
	var shadow := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(1.5, 1.5))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.5))
	draw_colored_polygon(pts, Color.WHITE)


func _draw_torpedo_icon() -> void:
	var w: float = _radius * 0.45
	var h: float = _radius * 1.10
	# Body
	draw_rect(Rect2(-w * 0.5, -h * 0.4, w, h), Color.WHITE, true)
	# Nose triangle
	var nose := PackedVector2Array([
		Vector2(-w * 0.5, -h * 0.4),
		Vector2(w * 0.5, -h * 0.4),
		Vector2(0, -h * 0.75),
	])
	draw_colored_polygon(nose, Color.WHITE)
	# Fins
	draw_rect(Rect2(-w * 0.9, h * 0.45, w * 0.4, h * 0.30), Color.WHITE, true)
	draw_rect(Rect2(w * 0.5, h * 0.45, w * 0.4, h * 0.30), Color.WHITE, true)


func _draw_heart_icon() -> void:
	# Plump white heart shape, drawn as two top circles + a bottom triangle.
	var s: float = _radius * 0.55
	# Drop shadow first
	draw_circle(Vector2(-s * 0.50 + 1, -s * 0.18 + 1), s * 0.55, Color(0, 0, 0, 0.45))
	draw_circle(Vector2(s * 0.50 + 1, -s * 0.18 + 1), s * 0.55, Color(0, 0, 0, 0.45))
	var shadow_tri := PackedVector2Array([
		Vector2(-s * 1.05 + 1, -s * 0.10 + 1),
		Vector2(s * 1.05 + 1, -s * 0.10 + 1),
		Vector2(0 + 1, s * 1.05 + 1),
	])
	draw_colored_polygon(shadow_tri, Color(0, 0, 0, 0.45))
	# Heart body
	draw_circle(Vector2(-s * 0.50, -s * 0.18), s * 0.55, Color.WHITE)
	draw_circle(Vector2(s * 0.50, -s * 0.18), s * 0.55, Color.WHITE)
	var tri := PackedVector2Array([
		Vector2(-s * 1.05, -s * 0.10),
		Vector2(s * 1.05, -s * 0.10),
		Vector2(0, s * 1.05),
	])
	draw_colored_polygon(tri, Color.WHITE)


func _draw_sidekick_icon() -> void:
	# Two small ship triangles side-by-side — a "wingmate" silhouette.
	var s: float = _radius * 0.55
	var offsets := [Vector2(-s * 0.55, 0), Vector2(s * 0.55, 0)]
	for o in offsets:
		var tri := PackedVector2Array([
			o + Vector2(0, -s * 0.7),
			o + Vector2(-s * 0.45, s * 0.45),
			o + Vector2(s * 0.45, s * 0.45),
		])
		var shadow := PackedVector2Array()
		for p in tri:
			shadow.append(p + Vector2(1, 1))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.45))
		draw_colored_polygon(tri, Color.WHITE)


func _draw_weapon_change_icon() -> void:
	# Three pips arranged as a triangle — represents three weapon types
	var d: float = _radius * 0.50
	var dot_r: float = _radius * 0.16
	for p in [Vector2(0, -d), Vector2(-d * 0.85, d * 0.5), Vector2(d * 0.85, d * 0.5)]:
		draw_circle(p + Vector2(1, 1), dot_r, Color(0, 0, 0, 0.5))
		draw_circle(p, dot_r, Color.WHITE)
	# Connecting arrows hint at cycling
	for ang_offset in [-PI / 6, PI - PI / 6, PI + PI / 2]:
		var c: Vector2 = Vector2.ZERO
		# Just an inner orbiting arc to suggest "cycle"
	draw_arc(Vector2.ZERO, _radius * 0.42, 0, TAU, 18, Color(1, 1, 1, 0.75), 1.5, true)


# --- Coin draw (kept from previous version, polished slightly) ---

func _draw_coin() -> void:
	# Coin spin — animate the horizontal scale so it reads as a flipping disc.
	# Squish factor goes 1.0 → 0.15 → 1.0 over the spin cycle.
	var spin_phase: float = fposmod(_spin_angle(3.0, 0.2), TAU)
	var facing: float = cos(spin_phase)          # > 0 = front ("$"), < 0 = back (star)
	var squish: float = abs(facing)
	squish = max(0.1, squish)  # almost edge-on: the rim drawn below carries that moment
	var r: float = _radius
	var rx: float = r * squish        # horizontal radius
	var ry: float = r                  # vertical radius
	# The face is brightest when it points at us, on either side
	var face_lit: float = 0.55 + 0.45 * abs(facing)

	# --- Outer glow halo (always round) ---
	draw_circle(Vector2.ZERO, r * 1.9, _mc(Color(1.0, 0.80, 0.10, 0.15)))
	draw_circle(Vector2.ZERO, r * 1.45, _mc(Color(1.0, 0.85, 0.15, 0.30)))

	# --- Coin face: build an oval as a fan polygon ---
	var oval := PackedVector2Array()
	var seg: int = 28
	for i in seg:
		var a: float = TAU * float(i) / float(seg)
		oval.append(Vector2(cos(a) * rx, sin(a) * ry))
	# Thickness: the far rim, a darker oval sliding out behind the face as it turns
	var rim_shift: float = -sin(spin_phase) * r * 0.22
	var back := PackedVector2Array()
	for i in seg:
		var ab: float = TAU * float(i) / float(seg)
		back.append(Vector2(cos(ab) * rx + rim_shift, sin(ab) * ry))
	draw_colored_polygon(back, _mc(Color(0.55, 0.33, 0.02)))
	# Outer rim ring (darker gold)
	draw_colored_polygon(oval, _mc(Color(0.85, 0.55, 0.05)))
	# Inner face
	var inner := PackedVector2Array()
	for i in seg:
		var a2: float = TAU * float(i) / float(seg)
		inner.append(Vector2(cos(a2) * rx * 0.86, sin(a2) * ry * 0.86))
	var face_color := _mc(Color(_color.r * face_lit + 0.25, _color.g * face_lit + 0.20, _color.b * face_lit * 0.5))
	face_color = face_color.clamp()
	draw_colored_polygon(inner, face_color)
	# Brighter inner ring (sells the coined edge)
	var inner2 := PackedVector2Array()
	for i in seg:
		var a3: float = TAU * float(i) / float(seg)
		inner2.append(Vector2(cos(a3) * rx * 0.70, sin(a3) * ry * 0.70))
	draw_colored_polygon(inner2, _accent)

	# --- "$" stamp on the face — squished with the spin so it spins WITH the coin ---
	# Skip drawing the stamp when the coin is near-edge-on (illegible anyway).
	# The back of the coin carries a star instead.
	if squish > 0.30 and facing < 0.0:
		var star := PackedVector2Array()
		for i in 10:
			var sa: float = -PI * 0.5 + TAU * float(i) / 10.0
			var sr: float = 0.52 if i % 2 == 0 else 0.22
			star.append(Vector2(cos(sa) * rx * sr, sin(sa) * ry * sr))
		draw_colored_polygon(star, _mc(Color(0.45, 0.22, 0.02)))
	if squish > 0.30 and facing >= 0.0:
		var mark_color := _mc(Color(0.45, 0.22, 0.02))
		# Vertical bar
		draw_rect(Rect2(-rx * 0.07, -ry * 0.50, rx * 0.14, ry * 1.00), mark_color, true)
		# S-curve made from two arcs (stretched horizontally with the squish)
		var top_pts := PackedVector2Array()
		var bot_pts := PackedVector2Array()
		var arc_seg: int = 12
		for i in arc_seg + 1:
			var t1: float = float(i) / float(arc_seg)
			var ang_t: float = lerp(PI * 0.20, PI * 1.20, t1)
			top_pts.append(Vector2(cos(ang_t) * rx * 0.32, -ry * 0.20 + sin(ang_t) * ry * 0.30))
		for i in arc_seg + 1:
			var t2: float = float(i) / float(arc_seg)
			var ang_b: float = lerp(PI * 1.20, PI * 2.20, t2)
			bot_pts.append(Vector2(cos(ang_b) * rx * 0.32, ry * 0.20 + sin(ang_b) * ry * 0.30))
		for i in top_pts.size() - 1:
			draw_line(top_pts[i], top_pts[i + 1], mark_color, max(1.5, rx * 0.10))
		for i in bot_pts.size() - 1:
			draw_line(bot_pts[i], bot_pts[i + 1], mark_color, max(1.5, rx * 0.10))

	# --- Specular highlight on the lit side ---
	if squish > 0.25:
		# Highlight slides across the face as the coin spins
		var hx: float = sin(spin_phase) * rx * 0.45
		draw_circle(Vector2(hx - rx * 0.20, -ry * 0.45), max(rx, ry) * 0.18, Color(1, 1, 1, 0.70))
		draw_circle(Vector2(hx - rx * 0.20, -ry * 0.45), max(rx, ry) * 0.09, Color(1, 1, 1, 0.95))

	# --- Nearly edge-on: the coin's thickness as a solid gold bar ---
	if abs(facing) < 0.38:
		var bw: float = r * 0.26 * (1.0 - abs(facing) / 0.38)
		draw_rect(Rect2(-bw * 0.5, -ry * 0.97, bw, ry * 1.94), _mc(Color(0.72, 0.45, 0.04)), true)
		draw_rect(Rect2(-bw * 0.5, -ry * 0.97, bw * 0.35, ry * 1.94), _mc(Color(1.0, 0.92, 0.55)), true)

	# --- Edge highlight — thin bright arc on the leading edge of the spin ---
	var edge_x: float = sign(sin(spin_phase)) * rx
	if abs(sin(spin_phase)) > 0.25:
		draw_line(Vector2(edge_x, -ry * 0.85), Vector2(edge_x, ry * 0.85), _mc(Color(1, 1, 0.85, 0.85)), 2.0)


# --- Collect tag (clarity pass 27/11) ---
# When the ship takes a pickup, one short word with the pickup's picture pops above the ship on the HUD layer
# (no shake), so a child learns WHAT it was: "REPAIR", "+1 TORPEDO", the gun's picture and "LV 4", "1UP!".
# It replaces the small floating word the ship's pickup feedback prints for the same pickup (that one is
# hidden, never two words). Coins keep their own "+12" with the coin. Display only: reads the ship after
# the pickup was applied, never changes it, and uses no random numbers.

## Name of the tag node and of its word (tests read them).
const TAG_NAME := "PickupTag"
const TAG_WORD := "PickupWord"
const TAG_SECS: float = 1.15
const TAG_ABOVE_SHIP: float = 150.0
static var _last_tag: WeakRef = null


## The word for a pickup, already translated. `level` = the gun's level after a weapon power.
static func collect_word(t: int, level: int = 1) -> String:
	match t:
		Type.HEALTH_SMALL, Type.HEALTH_MEDIUM:
			return TranslationServer.translate("REPAIR")
		Type.HEALTH_FULL:
			return TranslationServer.translate("FULL REPAIR!")
		Type.POWER, Type.POWER_PHASER, Type.POWER_BEAM, Type.POWER_MISSILE, Type.WEAPON_CHANGE:
			return TranslationServer.translate("LV %d") % level
		Type.TORPEDO:
			return TranslationServer.translate("+1 TORPEDO")
		Type.LIFE:
			return TranslationServer.translate("1UP!")
		Type.SIDEKICK:
			return TranslationServer.translate("PEPPER IS HERE!")
	return ""


## The small floating words the ship's own feedback prints for this pickup type (hidden under the tag).
static func feedback_words(t: int) -> Array[String]:
	match t:
		Type.POWER, Type.POWER_PHASER, Type.POWER_BEAM, Type.POWER_MISSILE:
			return [TranslationServer.translate("POWER UP!")]
		Type.HEALTH_SMALL, Type.HEALTH_MEDIUM:
			return [TranslationServer.translate("REPAIR")]
		Type.HEALTH_FULL:
			return [TranslationServer.translate("FULL REPAIR!")]
		Type.TORPEDO:
			return [TranslationServer.translate("+1 TORPEDO")]
		Type.LIFE:
			return [TranslationServer.translate("1UP!")]
		Type.SIDEKICK:
			return [TranslationServer.translate("PEPPER IS HERE!")]
	return []


func _exit_tree() -> void:
	if not visible or not is_queued_for_deletion():
		return
	var p := get_tree().get_first_node_in_group(&"player") as Node2D if get_tree() != null else null
	if p == null or not is_instance_valid(p) or p.global_position.distance_to(global_position) > COLLECT_NEAR:
		return		# fell off the screen, or freed with the field: not taken
	note_collected(tag_kind(type, _tag_slot))
	if type == Type.MONEY:
		return
	show_collect_tag(p, type)


## How close to the ship a pickup must be when it goes for it to count as taken.
const COLLECT_NEAR: float = 220.0


## Pops the tag for pickup type `t` taken by ship `p`. Static so tests and tools can call it.
static func show_collect_tag(p: Node2D, t: int) -> Control:
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return null
	var slot: int = -1
	match t:
		Type.POWER_PHASER: slot = 0
		Type.POWER_BEAM: slot = 1
		Type.POWER_MISSILE: slot = 2
		Type.POWER, Type.WEAPON_CHANGE: slot = int(p.get("weapon_type")) if "weapon_type" in p else 0
	var level: int = 1
	if slot >= 0 and "weapon_levels" in p:
		level = int((p.weapon_levels as Dictionary).get(slot, 1))
	var word: String = collect_word(t, level)
	if word == "":
		return null
	# the small word from the ship's feedback, if it is there, gives way to the tag
	var hide: Array[String] = feedback_words(t)
	if p.get_parent() != null:
		for c in p.get_parent().get_children():
			if c is ScorePopup and hide.has((c as ScorePopup).text) and (c as Node2D).global_position.distance_to(p.global_position) < 200.0:
				(c as Node2D).visible = false
	var host: Control = p.get_tree().get_first_node_in_group(&"sb_hud_callouts") as Control
	if host == null:
		return null
	if _last_tag != null:
		var old: Variant = _last_tag.get_ref()
		if old != null and is_instance_valid(old):
			(old as Node).queue_free()
	var tag := PanelContainer.new()
	tag.name = TAG_NAME
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := SbKit.panel_style("panel")
	st.border_color = tag_color(t, slot)
	st.set_content_margin_all(SbTheme.SPACE_XS)
	st.content_margin_left = SbTheme.SPACE_S
	st.content_margin_right = SbTheme.SPACE_M
	tag.add_theme_stylebox_override(&"panel", st)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	tag.add_child(row)
	var pic := TagPicture.new()
	pic.kind = t
	pic.slot = slot
	pic.custom_minimum_size = Vector2(52, 52)
	row.add_child(pic)
	var l := SbKit.label(word, SbTheme.BODY, SbTheme.TEXT, "center", "line")
	l.name = TAG_WORD
	l.add_theme_font_override(&"font", SbTheme.strong_font())
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	host.add_child(tag)
	tag.size = tag.get_combined_minimum_size()
	var view: Vector2 = host.get_viewport_rect().size
	var at: Vector2 = p.get_global_transform_with_canvas().origin + Vector2(0, -TAG_ABOVE_SHIP)
	var pos := at - tag.size * 0.5
	pos.x = clampf(pos.x, SbTheme.SPACE_M, maxf(SbTheme.SPACE_M, view.x - SbTheme.SPACE_M - tag.size.x))
	pos.y = clampf(pos.y, ScorePopup.hud_bottom + SbTheme.SPACE_S, maxf(ScorePopup.hud_bottom + SbTheme.SPACE_S, view.y - tag.size.y - SbTheme.SPACE_M))
	tag.position = pos
	_last_tag = weakref(tag)
	SbKit.pop_in(tag, 0.0, 0.7, SbTheme.POP_SEC)
	var tw := SbKit.tween(tag)
	if tw != null:
		tw.tween_interval(TAG_SECS * 0.6)
		tw.tween_property(tag, "position:y", pos.y - 40.0, TAG_SECS * 0.4)
		tw.parallel().tween_property(tag, "modulate:a", 0.0, TAG_SECS * 0.4)
		tw.tween_callback(tag.queue_free)
	else:
		tag.get_tree().create_timer(TAG_SECS, false).timeout.connect(tag.queue_free)
	return tag


static func tag_color(t: int, slot: int) -> Color:
	if slot >= 0:
		return MobileFireWheel.COLORS[slot]
	match t:
		Type.TORPEDO: return MobileFireWheel.TORPEDO_COLOR
		Type.LIFE: return SbTheme.DANGER
		Type.SIDEKICK: return SbTheme.SECONDARY
	return SbTheme.GOOD


## The tag's picture: the same face-on picture the pickup carries.
class TagPicture extends Control:
	var kind: int = 0
	var slot: int = -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		if slot >= 0:
			MobileFireWheel.draw_weapon_icon(self, slot, c, r * 0.8, MobileFireWheel.COLORS[slot])
			return
		match kind:
			Type.TORPEDO:
				_BTN.draw_torpedo(self, c + Vector2(r * 0.2, 0), r * 0.8, MobileFireWheel.TORPEDO_COLOR)
			Type.LIFE:
				SbKit.draw_glyph(self, "heart", c, r * 0.9, SbTheme.DANGER)
			Type.SIDEKICK:
				SbKit.draw_glyph(self, "star", c, r * 0.9, SbTheme.SECONDARY)
			_:
				SbKit.draw_glyph(self, "plus", c, r * 0.85, SbTheme.GOOD)


# --- Flight tag (display round 2, 28/11) ---
# A new player sees a short word under each pickup while it floats (all six kids of panel B could not name
# the floating circles): the same words the ship pops when it takes one (REPAIR, +1 TORPEDO, 1UP!), the gun's
# name with an up arrow, COIN. Each kind keeps its tag until the player has taken it FLIGHT_TAG_COLLECTS
# times (a display pref in SbPrefs, never the save), then the screen stays clean. The tag faces the camera
# (no wobble), stays on screen, moves above the pickup when the pickup nears the ship and goes when it is
# close, so it never covers the ship. Display only: no random number, nothing the game reads.

const FLIGHT_TAG_COLLECTS: int = 2
## Final round 28/11, text layers (boss > guide > combo > tags), set by Main every frame: true while a boss
## banner is up (no tag at all), and the canvas boxes of the guide and combo words a tag must not touch.
static var tags_held: bool = false
static var tag_blockers: Array[Rect2] = []


static func _tag_blocked(r: Rect2) -> bool:
	for b in tag_blockers:
		if b.intersects(r):
			return true
	return false

const PREF_COLLECTS := "pickup_collects_"
## Clear space kept between a tag and the ship's box.
const FLIGHT_TAG_SHIP_GAP: float = 24.0
const FLIGHT_TAG_GAP: float = 8.0
const FLIGHT_TAG_FADE_PER_SEC: float = 6.0
var _tag_slot: int = -1
var _flight_word: String = ""
var _flight_w: float = 0.0
var _flight_alpha: float = 0.0
var _flight_up: bool = false
var _flight_rect: Rect2 = Rect2()		## local, unrotated
var _flight_sb: StyleBoxFlat = null


## Which counter a pickup type feeds ("" = none).
static func tag_kind(t: int, slot: int) -> String:
	match t:
		Type.HEALTH_SMALL, Type.HEALTH_MEDIUM, Type.HEALTH_FULL: return "repair"
		Type.TORPEDO: return "torpedo"
		Type.MONEY: return "coin"
		Type.LIFE: return "life"
		Type.SIDEKICK: return "sidekick"
		Type.POWER, Type.POWER_PHASER, Type.POWER_BEAM, Type.POWER_MISSILE, Type.WEAPON_CHANGE:
			return "power%d" % clampi(slot, 0, 2)
	return ""


static func collects(kind: String) -> int:
	return int(SbPrefs.get_value(PREF_COLLECTS + kind, 0)) if kind != "" else FLIGHT_TAG_COLLECTS


## One more of `kind` taken. Written only while it still matters (the first FLIGHT_TAG_COLLECTS times).
static func note_collected(kind: String) -> void:
	if kind == "":
		return
	var n: int = collects(kind)
	if n < FLIGHT_TAG_COLLECTS:
		SbPrefs.set_value(PREF_COLLECTS + kind, n + 1)


## The word under a floating pickup, already translated ("" = none).
static func flight_word(t: int, slot: int) -> String:
	match t:
		Type.POWER, Type.POWER_PHASER, Type.POWER_BEAM, Type.POWER_MISSILE, Type.WEAPON_CHANGE:
			return TranslationServer.translate(String(MobileFireWheel.NAMES[clampi(slot, 0, 2)]))
		Type.MONEY:
			return ""		# final round 28/11: no COIN tag (the coin is obvious; panels r4 + art director)
	return collect_word(t)


## Weapon tags end in a drawn up arrow (a picture, no word).
static func flight_has_arrow(t: int) -> bool:
	return t in [Type.POWER, Type.POWER_PHASER, Type.POWER_BEAM, Type.POWER_MISSILE, Type.WEAPON_CHANGE]


func _resolve_flight_tag() -> void:
	_tag_slot = weapon_slot()
	_flight_word = ""
	if collects(tag_kind(type, _tag_slot)) >= FLIGHT_TAG_COLLECTS:
		return
	_flight_word = flight_word(type, _tag_slot)
	if _flight_word == "":
		return
	var f: Font = SbTheme.strong_font()
	_flight_w = f.get_string_size(_flight_word, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x + 2.0 * SbTheme.SPACE_S
	if flight_has_arrow(type):
		_flight_w += float(SbTheme.SMALL) * 0.9 + SbTheme.SPACE_XS
	_flight_sb = SbKit.panel_style("panel")
	_flight_sb.border_color = tag_color(type, _tag_slot)
	_flight_sb.set_border_width_all(3)
	_flight_sb.set_corner_radius_all(int(SbTheme.SMALL * 0.6))
	_flight_sb.bg_color = Color(SbTheme.OUTLINE, 0.88)


## The word shown under this pickup now ("" = none: an experienced player, or hidden near the ship).
func flight_tag_text() -> String:
	return _flight_word if _flight_alpha > 0.01 else ""


## The tag's box in canvas coordinates even while it waits hidden under a higher text layer (empty when this
## pickup has no word). Guides use it to pick a spot clear of the tags.
func flight_tag_box() -> Rect2:
	if _flight_word == "" or _flight_rect.size.x <= 0.0:
		return Rect2()
	var xf: Transform2D = get_global_transform_with_canvas()
	return Rect2(xf.origin + _flight_rect.position * xf.get_scale(), _flight_rect.size * xf.get_scale())


## The tag's box in canvas coordinates (empty when hidden). Tests read it.
func flight_tag_canvas_rect() -> Rect2:
	if flight_tag_text() == "":
		return Rect2()
	var xf: Transform2D = get_global_transform_with_canvas()
	var c: Vector2 = xf.origin
	return Rect2(c + _flight_rect.position * xf.get_scale(), _flight_rect.size * xf.get_scale())


func _update_flight_tag(delta: float) -> void:
	if _flight_word == "":
		_flight_alpha = 0.0
		return
	var h: float = float(SbTheme.SMALL) * 1.3
	var halo: float = _radius * 1.35
	var below := Rect2(Vector2(-_flight_w * 0.5, halo + FLIGHT_TAG_GAP), Vector2(_flight_w, h))
	var above := Rect2(Vector2(-_flight_w * 0.5, -halo - FLIGHT_TAG_GAP - h), Vector2(_flight_w, h))
	# keep it on screen sideways (local x = canvas x minus this pickup's x; the field is not scaled)
	var cx: float = global_position.x
	var lo: float = float(SbTheme.SPACE_XS) - (cx - _flight_w * 0.5)
	var hi: float = (_viewport_size.x - SbTheme.SPACE_XS) - (cx + _flight_w * 0.5)
	var dx: float = clampf(0.0, lo, maxf(lo, hi))
	below.position.x += dx
	above.position.x += dx
	var want: float = 1.0
	var pick: Rect2 = below
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p != null and is_instance_valid(p):
		var half: float = 0.5 * float(p.get("ship_size")) if "ship_size" in p else 40.0
		var ship := Rect2(p.global_position - Vector2(half, half), Vector2(half, half) * 2.0).grow(FLIGHT_TAG_SHIP_GAP)
		var me: Vector2 = global_position
		if ship.intersects(Rect2(me + below.position, below.size)):
			pick = above
			if ship.intersects(Rect2(me + above.position, above.size)):
				want = 0.0		# right at the ship: no tag at all
	_flight_rect = pick
	# Final round 28/11: text layers. A tag is the lowest layer: it gives way to a boss banner (all tags go),
	# a guide box or a combo word it would touch (Main sets these every frame).
	if want > 0.0 and (tags_held or _tag_blocked(Rect2(get_global_transform_with_canvas().origin + pick.position, pick.size))):
		want = 0.0
		_flight_alpha = 0.0
	if not SbKit.animating():
		_flight_alpha = want
	else:
		_flight_alpha = move_toward(_flight_alpha, want, FLIGHT_TAG_FADE_PER_SEC * delta)
	# never over the ship, even while fading: a box that would touch it is dropped at once
	if want == 0.0 and _flight_alpha > 0.0 and p != null:
		_flight_alpha = 0.0


func _draw_flight_tag() -> void:
	if _flight_alpha <= 0.01 or _flight_word == "" or _flight_sb == null:
		return
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)		# upright: the pickup wobbles, its word does not
	var r := _flight_rect
	var a: float = _flight_alpha
	_flight_sb.bg_color.a = 0.88 * a
	_flight_sb.border_color.a = a
	draw_style_box(_flight_sb, r)
	var f: Font = SbTheme.strong_font()
	var px: int = SbTheme.SMALL
	var base := Vector2(r.position.x + SbTheme.SPACE_S, r.get_center().y + f.get_ascent(px) * 0.5 - f.get_descent(px) * 0.5)
	draw_string_outline(f, base, _flight_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(SbTheme.OUTLINE, a))
	draw_string(f, base, _flight_word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(SbTheme.TEXT, a))
	if flight_has_arrow(type):
		var s: float = float(px) * 0.45
		var ac := Vector2(r.end.x - SbTheme.SPACE_S - s, r.get_center().y)
		draw_circle(ac, s + 2.0, Color(SbTheme.OUTLINE, a))
		draw_circle(ac, s - 1.0, Color(SbTheme.GOOD, a))
		draw_colored_polygon(PackedVector2Array([ac + Vector2(0, -s * 0.62), ac + Vector2(s * 0.55, s * 0.05), ac + Vector2(-s * 0.55, s * 0.05)]), Color(SbTheme.OUTLINE, a))
		draw_rect(Rect2(ac + Vector2(-s * 0.2, 0), Vector2(s * 0.4, s * 0.55)), Color(SbTheme.OUTLINE, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = max(_radius, 14.0)
	shape.shape = circle
	add_child(shape)


func _process(delta: float) -> void:
	_time += delta
	position.y += fall_speed * delta
	if scatter != Vector2.ZERO:
		position += scatter * delta
		scatter = scatter.move_toward(Vector2.ZERO, 420.0 * delta)
		position.x = clampf(position.x, 20.0, _viewport_size.x - 20.0)

	# Magnetism — within magnet_radius the pickup accelerates toward the player.
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null:
		var to_player: Vector2 = player.global_position - global_position
		var dist: float = to_player.length()
		if dist > 0.0 and dist < magnet_radius:
			var k: float = 1.0 - (dist / magnet_radius)
			var pull: float = magnet_strength * (k * k)
			position += to_player.normalized() * pull * delta

	# Gentle bob (vertical) plus wobble (rotation) — reads as "alive"
	rotation = sin(_time * 4.0) * 0.10
	_update_flight_tag(delta)
	queue_redraw()
	if position.y > _viewport_size.y + 50:
		queue_free()
