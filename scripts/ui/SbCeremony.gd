class_name SbCeremony
extends Control
## Purchase ceremony on one item picture (shop feel pass 27/11): PAY (the screen flies the coins), CHARGE (the
## picture glows and shakes harder and harder), POP (white flash, scale bounce, light burst on big buys), then the
## GAIN chip "old > new" counts up and fades. Big buys also dim the rest of the screen for a moment.
## RULES: display only, like the rest of the kit (the screen has already bought, charged and saved before it calls
## start). Never takes a tap (every node ignores the mouse). All motion runs on one kit tween, so reduce-motion
## gives the end state at once (on_pop runs inside start, the chip shows its final number, then goes by timer).
## A new ceremony on the same picture: call cancel() on the old one first (the screen carries its gain_from).
##
##   var c := SbCeremony.start(pic, icon_node, {"big": false, "color": SbTheme.GOOD, "spot": card,
##       "gain": {"from": 120, "to": 170, "icon": "torpedo"}, "on_pop": _on_pop.bind(kind)})

## Seconds since the start (the tween writes it).
var t := 0.0
var big := false
var color := SbTheme.PRIMARY
var has_gain := false
var gain_from := 0
var gain_to := 0
var gain_icon := ""
var popped := false
var ended := false
var pop_sec := SbTheme.CER_POP_SMALL_SEC
var total_sec := 0.0
var target: Control = null		## what charges and bounces (the item picture)
var spot: Control = null		## big: what stays lit while the rest dims (the card)
var on_pop: Callable = Callable()
var chip: Control = null		## the gain chip, once popped
var chip_host: Control = null	## where the chip sits (centred on it); null = on the picture's lower edge
var chip_counter: SbKit.SbCounter = null
var _dim: _Dim = null
var _seed := 0.0


## Starts a ceremony on `host` (the picture's plain Control parent). opts: big (bool), color, spot (Control),
## gain {from, to, icon} (omit for no chip), chip_at (Control the chip is centred on, e.g. the card's text line, so
## the picture stays in view; default the picture's lower edge), on_pop (Callable, runs once at the pop, or at once with reduce-motion).
static func start(host: Control, target_node: Control, opts: Dictionary = {}) -> SbCeremony:
	var c := SbCeremony.new()
	c.big = bool(opts.get("big", false))
	c.color = opts.get("color", SbTheme.PRIMARY)
	c.target = target_node
	c.spot = opts.get("spot", null)
	c.on_pop = opts.get("on_pop", Callable())
	c.chip_host = opts.get("chip_at", null)
	var g: Variant = opts.get("gain", null)
	if g is Dictionary:
		c.has_gain = true
		c.gain_from = int(g.get("from", 0))
		c.gain_to = int(g.get("to", 0))
		c.gain_icon = str(g.get("icon", ""))
	c.pop_sec = SbTheme.CER_POP_BIG_SEC if c.big else SbTheme.CER_POP_SMALL_SEC
	c.total_sec = c.pop_sec + SbTheme.CER_SETTLE_SEC + (SbTheme.CER_HOLD_BIG_SEC if c.big else SbTheme.CER_HOLD_SMALL_SEC) + SbTheme.CER_FADE_SEC
	host.add_child(c)
	c._begin()
	return c


func _init() -> void:
	name = "SbCeremony"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD		# glow and flash brighten the picture under them
	material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _begin() -> void:
	_seed = float(get_instance_id() % 97)
	if target != null and is_instance_valid(target):
		SbKit._stop(target, &"_sb_press")		# a picture tap's spring-back would fight the bounce
	var tw := SbKit.tween(self)
	if tw == null:
		# reduce-motion: the end state at once, the chip leaves by timer
		_pop()
		_rest()
		if is_inside_tree():
			get_tree().create_timer(total_sec - pop_sec, true, false, true).timeout.connect(_end)
		return
	set_meta(&"_cer", tw)
	if big and spot != null and is_instance_valid(spot):
		_dim = _Dim.claim(spot, self)
	tw.tween_method(_set_t, 0.0, total_sec, total_sec)
	tw.tween_callback(_end)


## The seconds the charge starts (the coins are still flying).
func charge_from() -> float:
	return maxf(0.0, pop_sec - SbTheme.CER_CHARGE_SEC)


func _set_t(v: float) -> void:
	t = v
	if not popped and t >= pop_sec:
		_pop()
	_pose()
	if _dim != null and is_instance_valid(_dim) and _dim.owner_cer == self:
		var a_in := clampf(t / SbTheme.CER_DIM_SEC, 0.0, 1.0)
		var a_out := 1.0 - clampf((t - pop_sec - SbTheme.CER_DIM_SEC) / (2.0 * SbTheme.CER_DIM_SEC), 0.0, 1.0)
		_dim.alpha = SbTheme.CER_DIM * minf(a_in, a_out)
		_dim.queue_redraw()
	if chip != null and is_instance_valid(chip):
		var fade_at := total_sec - SbTheme.CER_FADE_SEC
		chip.modulate.a = 1.0 - clampf((t - fade_at) / SbTheme.CER_FADE_SEC, 0.0, 1.0)
	queue_redraw()


## 0..1 build-up of the charge (0 after the pop).
func charge() -> float:
	if popped:
		return 0.0
	return clampf((t - charge_from()) / SbTheme.CER_CHARGE_SEC, 0.0, 1.0)


## 1 at the pop, falling to 0 over the settle.
func after_pop() -> float:
	if not popped:
		return 0.0
	return 1.0 - clampf((t - pop_sec) / SbTheme.CER_SETTLE_SEC, 0.0, 1.0)


func _pose() -> void:
	if target == null or not is_instance_valid(target):
		return
	var settle_end := pop_sec + SbTheme.CER_SETTLE_SEC
	if t > settle_end + 0.05:
		return		# at rest: leave the picture to its own press squash
	target.pivot_offset = target.size * 0.5
	var k := charge()
	if not popped:
		var shake := (SbTheme.CER_SHAKE_BIG if big else SbTheme.CER_SHAKE_SMALL) * k * k
		target.rotation = shake * sin((t + _seed) * TAU * 13.0)
		target.scale = Vector2.ONE * (1.0 + (0.12 if big else 0.06) * k)
		return
	var u := clampf((t - pop_sec) / SbTheme.CER_SETTLE_SEC, 0.0, 1.0)
	var amp := SbTheme.CER_POP_BIG if big else SbTheme.CER_POP_SMALL
	# damped spring: up big, a small dip, settle exactly on 1 at u = 1
	var s := 1.0 + amp * (1.0 - u) * (1.0 - u) * cos(u * PI * 1.5)
	target.scale = Vector2.ONE * s
	target.rotation = 0.0
	if u >= 1.0:
		_rest()


func _rest() -> void:
	if target != null and is_instance_valid(target):
		target.scale = Vector2.ONE
		target.rotation = 0.0


func _pop() -> void:
	if popped:
		return
	popped = true
	if has_gain:
		_make_chip()
	if on_pop.is_valid():
		on_pop.call()
	if big:
		SbKit.ui_sound(&"reward", false)


## "(icon) 120 > 170 +50": the old value small and muted, the new one counting up in GOOD. Left to right in
## every language (the project keeps LTR layout), so in Hebrew / Arabic the order is reversed: new < old.
func _chip_parent() -> Control:
	if chip_host != null and is_instance_valid(chip_host):
		return chip_host
	return get_parent() as Control


func _make_chip() -> void:
	var host := _chip_parent()
	if host == null:
		return
	var p := PanelContainer.new()
	p.name = "Gain"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := SbKit.panel_style("inset")
	st.border_color = SbTheme.GOOD
	st.set_content_margin_all(2)
	st.content_margin_left = SbTheme.SPACE_S
	st.content_margin_right = SbTheme.SPACE_S
	p.add_theme_stylebox_override(&"panel", st)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	p.add_child(row)
	var parts: Array = []
	if gain_icon != "":
		parts.append(SbKit.icon(gain_icon, 36.0, SbTheme.TEXT))
	var old := Label.new()
	old.name = "Old"
	old.text = SbKit.fmt_int(gain_from)
	old.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	old.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SbKit._type(old, SbTheme.strong_font(), SbTheme.SMALL, SbTheme.MUTED, true)
	parts.append(old)
	var arrow := SbKit.icon("play", 36.0, SbTheme.GOOD)		# "goes to": big enough to read as an arrow
	arrow.name = "Arrow"
	parts.append(arrow)
	chip_counter = SbKit.counter(gain_from, "plain", SbTheme.HEADING)
	chip_counter.name = "New"
	chip_counter.value_label.add_theme_color_override(&"font_color", SbTheme.GOOD)
	parts.append(chip_counter)
	if gain_to - gain_from > 1:
		var plus := Label.new()
		plus.name = "Plus"
		plus.text = "+" + SbKit.fmt_int(gain_to - gain_from)
		plus.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SbKit._type(plus, SbTheme.strong_font(), SbTheme.BODY, SbTheme.GOOD, true)
		parts.append(plus)
	if SbTheme.is_rtl():
		parts.reverse()
		arrow.pivot_offset = arrow.custom_minimum_size * 0.5
		arrow.rotation = PI
	for c in parts:
		row.add_child(c)
	host.add_child(p)
	chip = p
	# bottom middle of the picture, a little over its lower edge; too wide for the picture = drop the "+N"
	var w := p.get_combined_minimum_size().x
	if w > host.size.x - 8.0 and row.get_node_or_null("Plus") != null:
		row.get_node("Plus").free()
	p.resized.connect(_place_chip)
	_place_chip()
	SbKit.pop_in(p, 0.0, 0.5, SbTheme.POP_SEC)
	# a one-step gain (2 > 3) pops straight in: counting through a value that did not change reads as a glitch
	chip_counter.set_value(gain_to, SbKit.animating() and gain_to - gain_from > 1)


func _place_chip() -> void:
	if chip == null or not is_instance_valid(chip):
		return
	var host := _chip_parent()
	var ms := chip.get_combined_minimum_size()
	chip.size = ms
	if host == chip_host:
		chip.position = (host.size - ms) * 0.5
	else:
		chip.position = Vector2((host.size.x - ms.x) * 0.5, host.size.y - ms.y - 4.0)		# inside the picture
	chip.pivot_offset = ms * 0.5


## Ends at once: no pop, no chip, the picture at rest, the dim released. For a new ceremony on the same picture.
func cancel() -> void:
	if ended:
		return
	ended = true
	SbKit._stop(self, &"_cer")
	_rest()
	if chip != null and is_instance_valid(chip):
		chip.queue_free()
	_release_dim()
	queue_free()


func _end() -> void:
	if ended:
		return
	ended = true
	_rest()
	if chip != null and is_instance_valid(chip):
		chip.queue_free()
	_release_dim()
	queue_free()


func _release_dim() -> void:
	if _dim != null and is_instance_valid(_dim) and _dim.owner_cer == self:
		_dim.owner_cer = null
		_dim.alpha = 0.0
		_dim.queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var k := charge()
	var f := after_pop()
	if k > 0.0:
		# charge: rings of light close in and the plate warms up
		for i in 3:
			draw_circle(c, r * (1.05 - 0.18 * float(i)) * (1.0 - 0.15 * k), Color(color, 0.10 * k))
		draw_rect(Rect2(Vector2.ZERO, size).grow(-SbTheme.SPACE_XS), Color(color, 0.22 * k * k))
	if f > 0.0:
		# pop: a white flash on the picture that is gone within about 0.2 s, a ring flying out
		var flash := clampf((f - 0.4) / 0.6, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-SbTheme.SPACE_XS), Color(1, 1, 1, 0.75 * flash))
		var e := 1.0 - f
		draw_arc(c, r * (0.6 + 0.9 * e), 0.0, TAU, 48, Color(color.lightened(0.3), 0.9 * f), 6.0 * f + 1.0)
		if big:
			# light burst: rays turning slowly, sparkles flying out
			for i in 12:
				var a := TAU * float(i) / 12.0 + e * 0.6
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * r * (0.3 + 0.4 * e), c + d * r * (0.9 + 1.3 * e), Color(color.lightened(0.5), 0.55 * f), 10.0 * f + 2.0)
			for i in 8:
				var a2 := TAU * (float(i) + 0.5) / 8.0
				SbKit.draw_glyph(self, "star", c + Vector2(cos(a2), sin(a2)) * r * (0.5 + 1.1 * e), 14.0 * f + 4.0, Color(1, 1, 1, f))


## Big buys: the whole screen darkens except a hole around the spot (the bought card). Drawn on the screen's top
## Control, under the flying coins; never takes a tap. One per screen; the newest big ceremony owns it.
class _Dim extends Control:
	var spot: Control = null
	var owner_cer: SbCeremony = null
	var area: Control = null		## the clipping list the dim is limited to (null = the whole screen)
	var alpha := 0.0

	static func claim(spot_node: Control, by: SbCeremony) -> _Dim:
		var top := spot_node
		while top.get_parent() is Control:
			top = top.get_parent() as Control
		var d: _Dim = null
		if top.has_meta(&"_sb_dim") and is_instance_valid(top.get_meta(&"_sb_dim")):
			d = top.get_meta(&"_sb_dim") as _Dim
		else:
			d = _Dim.new()
			top.add_child(d, false, Node.INTERNAL_MODE_FRONT)
			top.set_meta(&"_sb_dim", d)
		d.spot = spot_node
		d.owner_cer = by
		# only the scrolling list around the card darkens: header (keeper, coins) and footer (LEAVE) stay lit
		d.area = null
		var up := spot_node.get_parent()
		while up is Control:
			if (up as Control).clip_contents:
				d.area = up as Control
				break
			up = up.get_parent()
		return d

	func _init() -> void:
		name = "SbDim"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		z_index = 90		# under SbFx (100): the coins fly over the dark
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _draw() -> void:
		if alpha <= 0.0 or spot == null or not is_instance_valid(spot):
			return
		var inv := get_global_transform().affine_inverse()
		var g := spot.get_global_rect().grow(SbTheme.SPACE_XS)
		var hole := Rect2(inv * g.position, g.size)
		var full := Rect2(Vector2.ZERO, size)
		if area != null and is_instance_valid(area):
			var ag := area.get_global_rect()
			full = Rect2(inv * ag.position, ag.size)
			hole = hole.intersection(full)
		var col := Color(SbTheme.BG.darkened(0.5), alpha)
		if hole.size.x <= 0.0 or hole.size.y <= 0.0:
			draw_rect(full, col)
			return
		draw_rect(Rect2(full.position, Vector2(full.size.x, maxf(0.0, hole.position.y - full.position.y))), col)
		draw_rect(Rect2(Vector2(full.position.x, hole.end.y), Vector2(full.size.x, maxf(0.0, full.end.y - hole.end.y))), col)
		draw_rect(Rect2(Vector2(full.position.x, hole.position.y), Vector2(maxf(0.0, hole.position.x - full.position.x), hole.size.y)), col)
		draw_rect(Rect2(Vector2(hole.end.x, hole.position.y), Vector2(maxf(0.0, full.end.x - hole.end.x), hole.size.y)), col)


## The picture's look at its level (EVOLVE, drawn, no new art): a frame of light inside the plate, 0-3 steps thick,
## in the item's tier colour, a soft glow behind the item, 1-3 stars in the top-right corner, and two sparkles in
## the bottom corners at the top level. Static (no motion), so reduce-motion changes nothing.
class Aura extends Control:
	var rings := 0
	var tint := SbTheme.SECONDARY
	var maxed := false

	func _init() -> void:
		name = "Aura"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func set_look(n: int, col: Color, top: bool) -> void:
		if n == rings and col == tint and top == maxed:
			return
		rings = clampi(n, 0, 3)
		tint = col
		maxed = top
		queue_redraw()

	func _draw() -> void:
		if rings <= 0:
			return
		# a frame of light inside the plate, thicker and brighter per ring, plus a soft glow behind the item
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		draw_circle(c, r * 0.95, Color(tint, 0.08 + 0.05 * float(rings)))
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.set_corner_radius_all(SbTheme.RADIUS - 4)
		box.set_border_width_all(2 + 2 * rings)
		box.border_color = Color(tint, 0.55 + 0.15 * float(rings))
		box.shadow_color = Color(tint, 0.25 * float(rings))
		box.shadow_size = 0
		draw_style_box(box, Rect2(Vector2.ZERO, size).grow(-SbTheme.SPACE_XS * 0.5))
		# tier badge: 1-3 pale stars in the top-right corner (the GOOD PICK tag sits top-left)
		var sr := 13.0
		for i in rings:
			var p := Vector2(size.x - SbTheme.SPACE_S - sr - float(i) * (2.0 * sr + 4.0), SbTheme.SPACE_S + sr)
			SbKit.draw_glyph(self, "star", p, sr, Color(1, 1, 1, 1))
		if maxed:
			var inset := SbTheme.SPACE_S + 4.0
			for q in [Vector2(inset, size.y - inset), Vector2(size.x - inset, size.y - inset)]:
				SbKit.draw_glyph(self, "star", q, 12.0, Color(1, 1, 1, 0.95))
