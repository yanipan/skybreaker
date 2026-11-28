extends Control
class_name MobileFireWheel
## One round fire control split into three coloured wedges (9/11 playtest):
## PHASER on top, BEAM toward the middle of the screen, MISSILE curling back
## toward the screen corner. The thumb never has to find a button: touch
## anywhere on the wheel to fire that wedge's weapon, slide to another wedge
## to switch on the spot. The torpedo is NOT a wedge: it is limited ammo and a
## one-shot tap, so it keeps its own button in the corner pocket beside the
## wheel (a firing thumb can still curl onto it, see MobileControls).
## MobileControls owns the touches and the player calls; this node only knows
## geometry and how to draw itself.
##
## Slots: 0 phaser, 1 beam, 2 missile = Player.WeaponType.

const SLOTS: int = 3
const COLORS: Array = [
	Color(0.45, 0.90, 1.00),   # phaser  — cyan
	Color(0.55, 1.00, 0.50),   # beam    — green
	Color(1.00, 0.82, 0.35),   # missile — gold
]
const TORPEDO_COLOR: Color = Color(1.00, 0.42, 0.36)   ## the separate button uses this
const LETTERS: Array = ["P", "B", "M"]
## Display round 2 (28/11): the guns' names, as a new player sees them once beside the wheel (MobileControls
## wheel names) and under a weapon pickup. English keys, translated at the call site.
const NAMES: Array = ["PHASER", "BEAM", "MISSILE"]
## Inner hub as a fraction of the radius. A touch inside it keeps the wedge
## the finger came from, so crossing the middle never flickers.
const HUB_FRAC: float = 0.24
## A finger must travel this far past a wedge border before the wedge changes.
const HYSTERESIS_DEG: float = 10.0
## Touches count this far outside the drawn rim.
const HIT_SLACK: float = 1.25   # a thumb landing a little past the rim still counts
const HALF_WEDGE_DEG: float = 60.0

var radius: float = 140.0
## true = the wheel sits in the bottom-RIGHT corner (beam then points left).
var right_side: bool = false

var _weapon: int = 0            ## ship's current weapon (0..2)
var _held_slot: int = -1        ## wedge under a finger right now, -1 = none
var _levels: Array = [1, 1, 1]
var _time: float = 0.0
var _flash: Array = [0.0, 0.0, 0.0]   ## per-wedge press flash, decays
## Display round 2 (28/11): true while the fire guide points here. A ring pulses round the wheel, so a new
## player who only drags the ship sees where the second thumb goes. Display only.
var teach: bool = false:
	set(v):
		if v != teach:
			teach = v
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= radius * HIT_SLACK


## Unit direction of each wedge's centre line, in screen space (y down):
## phaser straight up, beam inward and slightly down, missile outward and
## down (toward the screen corner, where the thumb curls).
static func slot_dir(slot: int, right: bool) -> Vector2:
	var inward: float = -1.0 if right else 1.0
	match slot:
		0: return Vector2.UP
		1: return Vector2(inward * cos(deg_to_rad(30.0)), sin(deg_to_rad(30.0)))
		_: return Vector2(-inward * cos(deg_to_rad(30.0)), sin(deg_to_rad(30.0)))


## Wedge under `offset` (finger position minus wheel centre). `current` is the
## wedge that finger is already on (-1 = fresh touch); it wins inside the hub
## and within the hysteresis band. Static so the layout is testable headless.
static func slot_at(offset: Vector2, wheel_radius: float, current: int, right: bool) -> int:
	if offset.length() < wheel_radius * HUB_FRAC and current >= 0:
		return current
	if offset.length() < 1.0:
		return current if current >= 0 else 0
	var dir: Vector2 = offset.normalized()
	if current >= 0:
		var keep: float = rad_to_deg(dir.angle_to(slot_dir(current, right)))
		if absf(keep) <= HALF_WEDGE_DEG + HYSTERESIS_DEG:
			return current
	var best: int = 0
	var best_dot: float = -2.0
	for s in SLOTS:
		var d: float = dir.dot(slot_dir(s, right))
		if d > best_dot:
			best_dot = d
			best = s
	return best


## Screen-space point in the middle of a wedge (where its label sits).
func slot_center(slot: int) -> Vector2:
	return position + size * 0.5 + slot_dir(slot, right_side) * radius * 0.62


## Pushed by MobileControls every frame; redraws only when something changed.
func set_state(weapon: int, levels: Array, held_slot: int) -> void:
	if weapon == _weapon and held_slot == _held_slot and levels == _levels:
		return
	_weapon = weapon
	_held_slot = held_slot
	_levels = levels.duplicate()
	queue_redraw()


## A wedge was just pressed or slid onto: short bright flash.
func flash(slot: int) -> void:
	if slot >= 0 and slot < SLOTS:
		_flash[slot] = 1.0
		queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var animating: bool = _held_slot >= 0 or teach
	for i in SLOTS:
		if _flash[i] > 0.0:
			_flash[i] = maxf(0.0, _flash[i] - delta * 4.0)
			animating = true
	if animating:
		queue_redraw()


func _sector(center: Vector2, r_in: float, r_out: float, mid: float, half: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var steps: int = 22
	for i in steps + 1:
		var a: float = mid - half + 2.0 * half * float(i) / float(steps)
		pts.append(center + Vector2(cos(a), sin(a)) * r_out)
	for i in steps + 1:
		var a2: float = mid + half - 2.0 * half * float(i) / float(steps)
		pts.append(center + Vector2(cos(a2), sin(a2)) * r_in)
	draw_colored_polygon(pts, color)


func _text(font: Font, at: Vector2, text: String, px: int, color: Color) -> void:
	var w: float = radius
	var pos := Vector2(at.x - w * 0.5, at.y + px * 0.36)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, maxi(3, px / 6), Color(0, 0, 0, 0.9))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, color)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r_in: float = radius * HUB_FRAC
	var gap: float = deg_to_rad(2.0)
	var half: float = deg_to_rad(HALF_WEDGE_DEG) - gap
	var font: Font = SbTheme.strong_font()   # upright zero; Orbitron's slashed 0 read as Ø (Q-008)
	var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
	# Backing disc so the wheel reads on any background.
	draw_circle(c, radius + 7.0, Color(0.0, 0.02, 0.05, 0.42))
	for s in SLOTS:
		var col: Color = COLORS[s]
		var mid: float = slot_dir(s, right_side).angle()
		var held: bool = s == _held_slot
		var selected: bool = s == _weapon
		var fl: float = _flash[s]
		var fill: float = 0.20
		if selected:
			fill = 0.40
		if held:
			fill = 0.72 + 0.10 * pulse
		fill = minf(1.0, fill + fl * 0.35)
		var r_out: float = radius + (7.0 if held else 0.0) + fl * 5.0
		if held or fl > 0.0:
			# soft outer glow behind the pressed wedge
			_sector(c, radius * 0.9, r_out + 12.0, mid, half, Color(col.r, col.g, col.b, 0.16 + 0.10 * pulse))
		_sector(c, r_in + 3.0, r_out, mid, half, Color(col.r, col.g, col.b, fill))
		# glassy inner band + bright rim
		_sector(c, r_in + 3.0, r_in + 3.0 + (r_out - r_in) * 0.34, mid, half, Color(1, 1, 1, 0.05 + 0.05 * fill))
		draw_arc(c, r_out, mid - half, mid + half, 26,
				Color(col.r, col.g, col.b, 0.95 if (held or selected) else 0.50), 4.0 if (held or selected) else 2.0, true)
		# 27/11 (Q-002, Q-081): a drawn weapon picture and the level as a plain
		# number under it, instead of "P / B / M" and "L1" (code, not words,
		# and the Hebrew "L" tag read backwards). Number at the kit's floor size.
		# Clarity pass 27/11: a bigger picture and the level as an "LV 3" badge (a bare "1" read as nothing).
		# Final round 28/11 (kid panels r4: "LV 1 three times, which one is my gun?"): the gun's NAME is on its
		# slice all the time, with "LV n" beside it. The picture moved off the wheel to make room.
		var lay: Dictionary = slot_labels(s)
		_name_pill(font, lay, col, held or selected)
		_level_badge(font, (lay.lv_rect as Rect2).get_center(), int(_levels[s]), col, held or selected)
	_draw_hub(c, r_in, pulse)
	if teach:
		_draw_teach_ring(c)


## The pulsing ring of the fire guide: two rings in the guide's yellow, the outer one growing and fading.
## With reduce motion: one steady ring.
func _draw_teach_ring(c: Vector2) -> void:
	var m: float = SbKit.motion_scale()
	var k: float = fposmod(_time * 1.2, 1.0) if m > 0.0 else 0.0
	var r0: float = radius + 14.0
	draw_arc(c, r0, 0.0, TAU, 64, SbTheme.OUTLINE, 12.0, true)
	draw_arc(c, r0, 0.0, TAU, 64, SbTheme.PRIMARY, 7.0, true)
	if m > 0.0:
		draw_arc(c, r0 + 26.0 * k, 0.0, TAU, 64, Color(SbTheme.PRIMARY, 0.8 * (1.0 - k)), 6.0, true)


## "LV n" (translated once per language) on a dark pill in the wedge's colour, at the kit's floor size or
## bigger. If a language makes it wider than the wedge, only the number stays (still on the pill).
var _lv_fmt: String = ""
var _badge_sb: StyleBoxFlat = StyleBoxFlat.new()

func level_text(level: int) -> String:
	if _lv_fmt == "":
		_lv_fmt = tr("LV %d")
	return _lv_fmt % level


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_lv_fmt = ""
		_name_cache.clear()
		queue_redraw()


## Widest a badge may be: the wedge's width at the badge line, less a margin.
func badge_room() -> float:
	return radius * 0.62 * 2.0 * sin(deg_to_rad(HALF_WEDGE_DEG)) * 0.86


## Text size of the names and levels on the wheel: the kit's floor, bigger on a big wheel (tablet).
func label_px() -> int:
	return maxi(SbTheme.SMALL, int(radius * 0.25))


## Widest a name may be drawn before it is narrowed (kept on the wheel and on screen at 750 px wide).
func name_room() -> float:
	return radius * 0.95


var _name_cache: Dictionary = {}		## slot -> [translated name, width at label_px], per language


## Where slot `s` draws its name and its level, in this control's coordinates. Phaser (top): name over
## the level along the wedge's middle. Beam / missile (the two lower slices): the level near the hub,
## the name under it, pushed outward so the two names never meet. Keys: name, name_w (drawn width),
## squeeze (horizontal scale, 1 = none), name_rect (the pill), lv_rect (room for the level badge).
func slot_labels(s: int) -> Dictionary:
	var font: Font = SbTheme.strong_font()
	var px: int = label_px()
	if not _name_cache.has(s):
		var t: String = tr(String(NAMES[s]))
		_name_cache[s] = [t, font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x]
	var name: String = _name_cache[s][0]
	var w: float = float(_name_cache[s][1])
	var squeeze: float = minf(1.0, name_room() / maxf(1.0, w))
	var dw: float = w * squeeze
	var pad: float = 8.0
	var h: float = float(px) * 1.12
	var c: Vector2 = size * 0.5
	var r: float = radius
	var name_c: Vector2
	var lv_c: Vector2
	if s == 0:
		name_c = c + Vector2(0, -r * 0.70)
		lv_c = c + Vector2(0, -r * 0.70 + h + 2.0)
	else:
		var side: float = slot_dir(s, right_side).x
		side = 1.0 if side > 0.0 else -1.0
		lv_c = c + Vector2(side * r * 0.60, r * 0.13)
		name_c = c + Vector2(side * maxf(r * 0.50, dw * 0.5 + pad + 6.0), r * 0.13 + h + 2.0)
	# keep the whole pill on screen (the missile slice points at the screen corner)
	var gx: float = get_global_rect().position.x if is_inside_tree() else position.x
	var vw: float = get_viewport_rect().size.x if is_inside_tree() else 816.0
	var half_w: float = dw * 0.5 + pad
	name_c.x = clampf(name_c.x, SbTheme.SPACE_XS - gx + half_w, maxf(SbTheme.SPACE_XS - gx + half_w, vw - gx - SbTheme.SPACE_XS - half_w))
	return {"name": name, "name_w": dw, "squeeze": squeeze, "px": px,
		"name_rect": Rect2(name_c - Vector2(dw * 0.5 + pad, h * 0.5), Vector2(dw + pad * 2.0, h)),
		"lv_rect": Rect2(lv_c - Vector2(h, h * 0.5), Vector2(h * 2.0, h))}


func _name_pill(font: Font, lay: Dictionary, col: Color, bright: bool) -> void:
	var r: Rect2 = lay.name_rect
	var px: int = int(lay.px)
	var sb := _name_sb
	sb.bg_color = Color(SbTheme.OUTLINE, 0.88)
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	sb.set_border_width_all(3)
	sb.border_color = Color(col, 1.0 if bright else 0.75)
	draw_style_box(sb, r)
	var k: float = float(lay.squeeze)
	var base_y: float = r.get_center().y + font.get_ascent(px) * 0.5 - font.get_descent(px) * 0.5
	var x0: float = r.get_center().x - float(lay.name_w) * 0.5
	draw_set_transform(Vector2(x0, base_y), 0.0, Vector2(k, 1.0))
	draw_string(font, Vector2.ZERO, String(lay.name), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col.lightened(0.55) if bright else Color(1, 1, 1, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


var _name_sb: StyleBoxFlat = StyleBoxFlat.new()


func _level_badge(font: Font, at: Vector2, level: int, col: Color, bright: bool) -> void:
	var px: int = label_px()
	var txt: String = level_text(level)
	var room: float = badge_room()
	var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if tw + 20.0 > room:
		txt = str(level)
		tw = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var h: float = float(px) * 1.12
	var r := Rect2(at - Vector2(tw * 0.5 + 10.0, h * 0.5), Vector2(tw + 20.0, h))
	var sb := _badge_sb		# one box, reused (the wheel redraws every frame while held)
	sb.bg_color = Color(SbTheme.OUTLINE, 0.85)
	sb.set_corner_radius_all(int(h * 0.5))
	sb.set_border_width_all(3)
	sb.border_color = Color(col, 1.0 if bright else 0.7)
	draw_style_box(sb, r)
	var pos := Vector2(r.position.x + 10.0, at.y + font.get_ascent(px) * 0.5 - font.get_descent(px) * 0.5)
	draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 1.0 if bright else 0.9))


## A small drawn picture of weapon `slot` (no letters: Q-002, the same in all
## 20 languages). Shared with the HUD weapon chips so the two always match.
## phaser = three bullets, beam = a light column, missile = a rocket.
static func draw_weapon_icon(ci: CanvasItem, slot: int, c: Vector2, r: float, col: Color) -> void:
	var ol: Color = SbTheme.OUTLINE
	match slot:
		0:
			for i in 3:
				var dx: float = (float(i) - 1.0) * r * 0.62
				var top := c + Vector2(dx, -r * 0.85 + absf(dx) * 0.35)
				var bot := c + Vector2(dx, r * 0.75)
				ci.draw_line(top, bot, ol, r * 0.42 + 5.0, true)
				ci.draw_line(top, bot, col, r * 0.42, true)
				ci.draw_circle(top, r * 0.21, col.lightened(0.45))
		1:
			ci.draw_rect(Rect2(c + Vector2(-r * 0.42, -r), Vector2(r * 0.84, r * 2.0)), Color(col, 0.35))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.24 - 2.5, -r - 2.5), Vector2(r * 0.48 + 5.0, r * 2.0 + 5.0)), ol)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.24, -r), Vector2(r * 0.48, r * 2.0)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.08, -r), Vector2(r * 0.16, r * 2.0)), Color(1, 1, 1, 0.9))
		_:
			var body := PackedVector2Array([
				c + Vector2(0, -r), c + Vector2(r * 0.34, -r * 0.45), c + Vector2(r * 0.34, r * 0.45),
				c + Vector2(r * 0.7, r * 0.85), c + Vector2(r * 0.2, r * 0.7), c + Vector2(-r * 0.2, r * 0.7),
				c + Vector2(-r * 0.7, r * 0.85), c + Vector2(-r * 0.34, r * 0.45), c + Vector2(-r * 0.34, -r * 0.45),
			])
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.16, r * 0.7), c + Vector2(r * 0.16, r * 0.7), c + Vector2(0, r * 1.15)]), SbTheme.WARNING)
			ci.draw_colored_polygon(body, col)
			var ring := body.duplicate()
			ring.append(body[0])
			ci.draw_polyline(ring, ol, 3.0, true)
			ci.draw_circle(c + Vector2(0, -r * 0.2), r * 0.14, Color(1, 1, 1, 0.9))


func _draw_hub(c: Vector2, r_in: float, pulse: float) -> void:
	# Hub: dark core, ring in the active weapon's colour, hot dot while firing.
	var wc: Color = COLORS[clampi(_weapon, 0, 2)]
	draw_circle(c, r_in, Color(0.02, 0.05, 0.09, 0.92))
	draw_arc(c, r_in, 0.0, TAU, 28, Color(wc.r, wc.g, wc.b, 0.9), 3.0, true)
	var firing: bool = _held_slot >= 0
	draw_circle(c, r_in * (0.42 + (0.14 * pulse if firing else 0.0)), Color(wc.r, wc.g, wc.b, 0.95 if firing else 0.55))
	draw_circle(c, r_in * 0.18, Color(1, 1, 1, 0.9 if firing else 0.5))
