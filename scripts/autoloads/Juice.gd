extends Node
## Game feel: the "more dramatic, less predictable" layer (20/11).
##
## Everything here is picture and sound only. It never changes score, damage,
## the total value of a drop, or anything the leaderboard server checks. Kill
## combos are a display: they pay nothing.
##
## One place decides how big a reaction is, so the game stays in proportion:
## a grunt gets a pop, a tank gets a short freeze, a boss gets the whole show.

const ScorePopupScript := preload("res://scripts/ScorePopup.gd")
const SparkleBurstScript := preload("res://scripts/SparkleBurst.gd")
const EnemyExplosionScript := preload("res://scripts/EnemyExplosion.gd")

## Kills closer together than this keep the combo alive.
const COMBO_WINDOW_MS: int = 1700
## A callout appears when the combo reaches one of these, then every 10 kills.
const COMBO_MILESTONES: Array[int] = [3, 5, 8, 12, 16, 20]
## Callout words by tier; one is picked at random so the same combo does not
## always say the same thing. English keys: translated at use (combo_text).
const COMBO_WORDS: Array = [
	["NICE!", "SWEET!", "BOOM!"],
	["GREAT!", "ON FIRE!", "SMASH!"],
	["AWESOME!", "WILD!", "SAVAGE!"],
	["UNSTOPPABLE!", "RAMPAGE!", "LEGEND!"],
]
const COMBO_COLORS: Array[Color] = [
	Color(1.0, 0.95, 0.55), Color(1.0, 0.75, 0.25), Color(1.0, 0.5, 0.25), Color(1.0, 0.35, 0.75),
]
## Enemies at least this big freeze the game for a moment when they die.
const HEAVY_SIZE: float = 108.0
const HIT_STOP_HEAVY_SECS: float = 0.045
const HIT_STOP_BOSS_SECS: float = 0.12
const HIT_STOP_SCALE: float = 0.08
## A money drop worth at least this much may scatter into several coins.
const SPLIT_MIN_VALUE: int = 10
## Chance that a scattering drop becomes a "jackpot" with two extra coins.
## Same total money either way.
const JACKPOT_CHANCE: float = 0.15

## 1.0 = full effects, 0.0 = none. Hook for a "reduce effects" setting: shake,
## freeze and flash all multiply by it. Not in the settings screen yet.
var effects_scale: float = 1.0

var combo: int = 0
var best_combo: int = 0
var _combo_last_ms: int = -100000
var _hit_stop_id: int = 0
var _flash_layer: CanvasLayer
var _flash_rect: ColorRect
var _flash_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 90
	add_child(_flash_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_layer.add_child(_flash_rect)


## True where freezes and scatter are safe: a solo game on a real screen.
## Co-op must stay in step with the server, the room server has no screen,
## and headless tests count frames.
func _solo_on_screen() -> bool:
	return Net.mode == Net.Mode.OFF and DisplayServer.get_name() != "headless" \
		and not OS.has_feature("dedicated_server")


# ── combo ─────────────────────────────────────────────────────────────────────

## Counts a kill and returns the combo it brings. `now_ms` is a parameter so
## the test can drive the clock.
func register_kill(now_ms: int) -> int:
	if now_ms - _combo_last_ms <= COMBO_WINDOW_MS:
		combo += 1
	else:
		combo = 1
	_combo_last_ms = now_ms
	best_combo = maxi(best_combo, combo)
	return combo


func reset_combo() -> void:
	combo = 0
	_combo_last_ms = -100000


func is_milestone(c: int) -> bool:
	if COMBO_MILESTONES.has(c):
		return true
	return c > COMBO_MILESTONES[-1] and c % 10 == 0


## 0..3: which word list, colour and sound a combo of `c` uses.
func combo_tier(c: int) -> int:
	if c >= 20:
		return 3
	if c >= 12:
		return 2
	if c >= 5:
		return 1
	return 0


func combo_text(c: int) -> String:
	var words: Array = COMBO_WORDS[combo_tier(c)]
	return tr("x%d %s") % [c, tr(String(words[randi() % words.size()]))]


# ── reactions ─────────────────────────────────────────────────────────────────

## An enemy died at `pos`. `mine` is false for a partner's kill in co-op.
func kill_feedback(pos: Vector2, size: float, parent: Node, mine: bool = true) -> void:
	shake(clampf(size / 15.0, 2.5, 10.0) * (1.0 if mine else 0.5), 0.2)
	if not mine:
		return
	var c: int = register_kill(Time.get_ticks_msec())
	if is_milestone(c) and parent != null and is_instance_valid(parent):
		var tier: int = combo_tier(c)
		callout(parent, pos + Vector2(0, -size * 0.7), combo_text(c), COMBO_COLORS[tier], [SbTheme.BODY, SbTheme.BUTTON, SbTheme.HEADING, SbTheme.TITLE][tier], 1.25)
		AudioManager.play_combo(tier)
		shake(4.0 + 2.5 * tier, 0.22)
		if tier >= 2:
			AudioManager.haptic_medium()
		else:
			AudioManager.haptic_light()
	if size >= HEAVY_SIZE:
		hit_stop(HIT_STOP_HEAVY_SECS)
		AudioManager.haptic_medium()


## Screen shake with a little luck in it, so two identical kills differ.
func shake(intensity: float, duration: float) -> void:
	if effects_scale <= 0.0:
		return
	EventBus.screen_shake_requested.emit(intensity * randf_range(0.8, 1.25) * effects_scale, duration * randf_range(0.9, 1.2))


## Freeze the game for a moment (real time). Skipped in co-op, in headless
## runs, and whenever something else already owns the time scale (the death
## slow-motion, a soak test): only a scale of exactly 1.0 is ever changed, and
## only the newest call restores it.
func hit_stop(duration: float, slow: float = HIT_STOP_SCALE) -> void:
	if effects_scale <= 0.0 or not _solo_on_screen():
		return
	if not is_equal_approx(Engine.time_scale, 1.0) and _hit_stop_id == 0:
		return
	_hit_stop_id += 1
	var my_id: int = _hit_stop_id
	Engine.time_scale = slow
	await get_tree().create_timer(duration * effects_scale, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0
		_hit_stop_id = 0


## One soft full-screen flash. Never called more than once per boss death, so
## it stays far under three flashes a second.
func flash(color: Color, alpha: float = 0.45, secs: float = 0.3) -> void:
	if effects_scale <= 0.0 or _flash_rect == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_rect.color = Color(color.r, color.g, color.b, alpha * effects_scale)
	_flash_tween = create_tween()
	_flash_tween.set_ignore_time_scale(true)
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, secs).set_ease(Tween.EASE_OUT)


## Floating words or numbers. Returns the popup (already in the tree).
## `kind`: "" (words), "coin" (coin icon, money colour, capped) or "score".
func popup(parent: Node, pos: Vector2, text: String, color: Color, font_size: int = 28, life: float = 0.9, kind: String = "") -> Node2D:
	var p: ScorePopup = ScorePopupScript.new()
	p.text = text
	p.text_color = color
	p.font_size = font_size
	p.lifetime = life
	p.position = pos
	p.kind = kind
	parent.add_child(p)
	return p


## Big praise words (combo callouts, DESTROYED!): on the HUD's callout layer
## when there is one (27/11, Q-010 / Q-011), so they never shake with the
## camera and never land on the money, hearts or score: x kept on screen, y
## between the HUD band and the middle of the screen. Without a HUD (tests,
## server) they go to `parent` at `pos` as before.
const CALLOUT_SIDE_ROOM: float = 200.0
const CALLOUT_HUD_GAP: float = 70.0

func callout(parent: Node, pos: Vector2, text: String, color: Color, font_size: int = 36, life: float = 1.25) -> Node2D:
	var host: Node = get_tree().get_first_node_in_group(&"sb_hud_callouts") if is_inside_tree() else null
	if host == null or not is_instance_valid(host) or not (host as Node).is_inside_tree():
		return popup(parent, pos, text, color, font_size, life)
	var view: Vector2 = (host as Control).get_viewport_rect().size
	var at := pos
	if parent is CanvasItem and (parent as CanvasItem).is_inside_tree():
		at = (parent as CanvasItem).get_global_transform_with_canvas() * pos
	var side: float = minf(CALLOUT_SIDE_ROOM, view.x * 0.5)
	at.x = clampf(at.x, side, view.x - side)
	at.y = clampf(at.y, ScorePopup.hud_bottom + CALLOUT_HUD_GAP + 80.0, maxf(ScorePopup.hud_bottom + CALLOUT_HUD_GAP + 80.0, view.y * 0.55))
	# Two callouts close together never print on top of each other: the new
	# one goes a line below the one still on screen.
	# One callout at a time: the newer, bigger praise replaces the one still up,
	# so words never pile on each other (reviewer 27/11).
	if _last_callout != null and is_instance_valid(_last_callout) and _last_callout.is_inside_tree():
		_last_callout.queue_free()
	_last_callout = popup(host, at, text, color, font_size, life)
	return _last_callout


var _last_callout: Node2D = null


## A ring of bright flecks, e.g. around the ship when it collects something.
func sparkle(parent: Node, pos: Vector2, color: Color, radius: float = 46.0, count: int = 10) -> void:
	var s: Node2D = SparkleBurstScript.new()
	s.color = color
	s.radius = radius * randf_range(0.85, 1.25)
	s.count = count + randi() % 5
	s.position = pos
	parent.add_child(s)


## The boss is gone: a flash, a longer freeze, and a string of blasts that
## keeps going for most of a second instead of five bursts in one frame.
func boss_death(pos: Vector2, size: float, color: Color, parent: Node) -> void:
	flash(Color(1.0, 0.96, 0.85), 0.5, 0.45)
	shake(16.0, 0.9)
	hit_stop(HIT_STOP_BOSS_SECS)
	AudioManager.haptic_heavy()
	if parent == null or not is_instance_valid(parent):
		return
	for i in 7:
		_delayed_blast(parent, pos, size, color, 0.12 + 0.13 * i + randf_range(0.0, 0.07))
	callout(parent, pos + Vector2(0, -size * 0.75), tr("DESTROYED!"), Color(1.0, 0.85, 0.3), SbTheme.TITLE, 1.6)


func _delayed_blast(parent: Node, pos: Vector2, size: float, color: Color, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	# The level may have changed while we waited: never touch a freed parent.
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var burst: EnemyExplosion = EnemyExplosionScript.new()
	burst.position = pos + Vector2(randf_range(-size * 0.5, size * 0.5), randf_range(-size * 0.4, size * 0.4))
	burst.burst_radius = size * randf_range(0.28, 0.5)
	burst.spark_count = 16
	burst.debris_count = 8
	burst.smoke_count = 6
	burst.base_color = color
	burst.sound = &"large"
	burst.sound_gain_db = -4.0
	parent.add_child(burst)
	shake(randf_range(5.0, 10.0), 0.2)
	AudioManager.haptic_medium()


## What the ship shows and says when it collects `pickup_type` (a Pickup.Type).
func pickup_feedback(player: Node2D, pickup_type: int, value: int, color: Color) -> void:
	var parent: Node = player.get_parent()
	if parent == null:
		return
	var pos: Vector2 = player.global_position
	var text: String = ""
	var size: int = 24
	match pickup_type:
		Pickup.Type.MONEY:
			text = "+%d" % value
			color = Color(1.0, 0.86, 0.3)
			size = 22 if value < AudioManager.COIN_BIG_VALUE else 30
		Pickup.Type.POWER, Pickup.Type.POWER_PHASER, Pickup.Type.POWER_BEAM, Pickup.Type.POWER_MISSILE:
			text = tr("POWER UP!")
			size = 28
		Pickup.Type.HEALTH_SMALL, Pickup.Type.HEALTH_MEDIUM:
			text = tr("REPAIR")
		Pickup.Type.HEALTH_FULL:
			text = tr("FULL REPAIR!")
			size = 28
		Pickup.Type.TORPEDO:
			text = tr("+1 TORPEDO")
		Pickup.Type.LIFE:
			text = tr("1UP!")
			size = 34
		Pickup.Type.SIDEKICK:
			text = tr("PEPPER IS HERE!")
			size = 32
	var big: bool = size >= 28
	# A bigger kick for the big ones; Player's own light buzz is then dropped.
	if big:
		AudioManager.haptic_medium()
	sparkle(parent, pos, color, 58.0 if big else 40.0, 14 if big else 8)
	if text != "":
		popup(parent, pos + Vector2(randf_range(-18, 18), -52), text, color, size, 1.1 if big else 0.8,
				"coin" if pickup_type == Pickup.Type.MONEY else "")


# ── coins ─────────────────────────────────────────────────────────────────────

## Splits a money drop into several coins that add up to exactly `value`.
## `jackpot_roll` is a 0..1 random number (a parameter so the test can fix it).
func split_coins(value: int, jackpot_roll: float = 1.0) -> Array[int]:
	var parts: Array[int] = []
	if value < SPLIT_MIN_VALUE:
		parts.append(value)
		return parts
	var n: int = 2
	if value >= 50:
		n = 4
	elif value >= 25:
		n = 3
	if jackpot_roll < JACKPOT_CHANCE:
		n += 2
	n = mini(n, value)
	var left: int = value
	for i in n:
		var remaining: int = n - i
		if remaining == 1:
			parts.append(left)
			break
		var even: int = left / remaining
		# Uneven shares look like loot; an even split looks like accounting.
		var share: int = clampi(int(round(even * randf_range(0.6, 1.4))), 1, left - (remaining - 1))
		parts.append(share)
		left -= share
	return parts


## Whether a money drop may scatter here (see _solo_on_screen for why not always).
func coins_may_scatter() -> bool:
	return effects_scale > 0.0 and Net.mode == Net.Mode.OFF and not OS.has_feature("dedicated_server")


# ── boss feel helpers (27/11, boss feel pass) ─────────────────────────────────
# Picture only. Every helper takes the caller's own RandomNumberGenerator and never
# draws from the global generator or GameRng, so a seeded run stays the same.
# Nothing is made when effects are off or reduce-motion is on (all of it moves).

## True when a moving boss effect may be shown.
func boss_fx_allowed() -> bool:
	return effects_scale > 0.0 and SbKit.animating() and not OS.has_feature("dedicated_server")


## Shockwave ring growing out of `pos` (world space of `parent`), gone after `secs`.
func boss_ring(parent: Node, pos: Vector2, radius: float, color: Color, secs: float = 0.6, width: float = 10.0) -> Node2D:
	if not boss_fx_allowed() or parent == null or not is_instance_valid(parent):
		return null
	var fx := BossFx.new()
	fx.kind = 0
	fx.position = pos
	fx.radius = radius
	fx.width = width
	fx.color = color
	fx.life = secs
	parent.add_child(fx)
	return fx


## "The arena reacts": dust and sparks blown in from both side edges of `area`.
func boss_dust(parent: Node, area: Rect2, color: Color, rng: RandomNumberGenerator, count: int = 18, secs: float = 0.8) -> Node2D:
	if not boss_fx_allowed() or parent == null or not is_instance_valid(parent) or rng == null:
		return null
	var fx := BossFx.new()
	fx.kind = 2
	fx.color = color
	fx.life = secs
	for i in count:
		var left: bool = i % 2 == 0
		var p := Vector2(area.position.x if left else area.end.x, rng.randf_range(area.position.y, area.end.y))
		var v := Vector2(rng.randf_range(160.0, 420.0) * (1.0 if left else -1.0), rng.randf_range(-90.0, 40.0))
		fx.parts.append({"p": p, "v": v, "r": rng.randf_range(4.0, 11.0), "rot": 0.0, "spin": 0.0, "g": -40.0})
	parent.add_child(fx)
	return fx


## The boss bar breaks: pieces of `rect` (world space of `parent`) fly apart and fall.
func bar_shatter(parent: Node, rect: Rect2, colors: Array, rng: RandomNumberGenerator, pieces: int = 14, secs: float = 0.9) -> Node2D:
	if not boss_fx_allowed() or parent == null or not is_instance_valid(parent) or rng == null or colors.is_empty():
		return null
	var fx := BossFx.new()
	fx.kind = 1
	fx.life = secs
	var w: float = rect.size.x / float(pieces)
	for i in pieces:
		var c: Color = colors[i % colors.size()]
		var p := Vector2(rect.position.x + w * (float(i) + 0.5), rect.position.y + rect.size.y * 0.5)
		var out: float = (p.x - rect.get_center().x) / maxf(1.0, rect.size.x * 0.5)
		var v := Vector2(out * rng.randf_range(120.0, 260.0), rng.randf_range(-260.0, -90.0))
		fx.parts.append({"p": p, "v": v, "w": w * rng.randf_range(0.6, 0.95), "h": rect.size.y * rng.randf_range(0.7, 1.0),
				"rot": 0.0, "spin": rng.randf_range(-9.0, 9.0), "g": 900.0, "c": c})
	parent.add_child(fx)
	return fx


class BossFx extends Node2D:
	var kind: int = 0          ## 0 ring, 1 shards, 2 dust
	var life: float = 0.6
	var age: float = 0.0
	var color: Color = Color.WHITE
	var radius: float = 100.0
	var width: float = 10.0
	var parts: Array = []

	func _ready() -> void:
		z_index = 6
		if kind != 0:
			top_level = true

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			queue_free()
			return
		for q in parts:
			q.p += q.v * delta
			q.v.y += float(q.g) * delta
			q.v *= 0.985
			q.rot += float(q.spin) * delta
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(age / life, 0.0, 1.0)
		var a: float = 1.0 - k
		if kind == 0:
			var e: float = 1.0 - pow(1.0 - k, 3.0)
			var r: float = radius * (0.3 + 0.9 * e)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(color.r, color.g, color.b, 0.85 * a), maxf(2.0, width * (1.0 - 0.7 * k)), true)
			draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 72, Color(1, 1, 1, 0.45 * a), maxf(1.5, width * 0.35 * (1.0 - k)), true)
		elif kind == 1:
			for q in parts:
				var c: Color = q.c
				draw_set_transform(q.p, q.rot, Vector2.ONE)
				draw_rect(Rect2(-q.w * 0.5, -q.h * 0.5, q.w, q.h), Color(c.r, c.g, c.b, a))
				draw_rect(Rect2(-q.w * 0.5, -q.h * 0.5, q.w, q.h), Color(0, 0, 0, a * 0.8), false, 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			for q in parts:
				draw_circle(q.p, float(q.r) * (1.0 + k), Color(color.r, color.g, color.b, 0.55 * a))
				draw_circle(q.p, float(q.r) * 0.45, Color(1, 0.95, 0.8, 0.8 * a))
