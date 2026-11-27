extends Control
## Round action button used by MobileControls (torpedo + weapon switch).
##
## Renders a circular panel with a glowing border. The parent
## (MobileControls) sets metadata on us each frame:
##   * "ready" (bool)  — true = bright glow, false = dim red border
##   * "pulse" (float) — 0..1 phase used for the breathing glow
##   * "col_panel" / "col_border" / "col_glow" — palette colors
##
## We deliberately don't use a Button + StyleBox because the rounded
## radius + animated border glow is much cleaner with a custom _draw().

const COL_RED_DIM := Color(1.0, 0.45, 0.45, 0.85)


func _ready() -> void:
	set_process(true)


func _process(_delta: float) -> void:
	# Parent calls queue_redraw via metadata changes; nothing to do here.
	pass


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = min(size.x, size.y) * 0.5

	var panel_col: Color = get_meta("col_panel", Color(0, 0, 0, 0.55))
	var border_col: Color = get_meta("col_border", Color(1, 1, 1, 0.5))
	var glow_col: Color = get_meta("col_glow", Color(0.55, 0.95, 1.0))
	var ready: bool = get_meta("ready", true)
	var pulse: float = get_meta("pulse", 0.0)

	# --- Soft outer halo ---
	# A few concentric translucent circles fake a glow without needing a
	# shader. Brighter when the button is ready, dimmer otherwise.
	var halo_strength: float = (0.55 if ready else 0.18) + pulse * 0.20
	for i in 5:
		var t: float = float(i) / 4.0
		var r: float = radius * (1.04 + t * 0.18)
		var a: float = halo_strength * (1.0 - t) * 0.18
		draw_circle(center, r, Color(glow_col.r, glow_col.g, glow_col.b, a))

	# --- Filled panel background ---
	draw_circle(center, radius, panel_col)

	# --- Border ring ---
	# Two strokes for a "thick + soft" look. Color shifts to red-dim when
	# the button is unavailable (e.g. torpedo with zero ammo).
	var ring_outer_col: Color = border_col if ready else COL_RED_DIM
	if ready:
		ring_outer_col.a = clamp(0.55 + pulse * 0.40, 0.0, 1.0)
	draw_arc(center, radius - 2.0, 0.0, TAU, 64, ring_outer_col, 4.0, true)
	draw_arc(center, radius - 8.0, 0.0, TAU, 64, Color(ring_outer_col.r, ring_outer_col.g, ring_outer_col.b, ring_outer_col.a * 0.45), 2.0, true)

	# --- Inner shine arc ---
	# A short bright arc near the top edge sells the "polished glass" look.
	if ready:
		var shine_col := Color(1, 1, 1, 0.18 + pulse * 0.10)
		draw_arc(center, radius - 4.0, -PI * 0.85, -PI * 0.35, 24, shine_col, 3.0, true)

	# --- Drawn icon (27/11): "pause" from the kit, or the torpedo picture ---
	var icon: String = str(get_meta("icon", ""))
	if icon == "" or not bool(get_meta("icon_on", true)):
		return
	if icon == "torpedo":
		draw_torpedo(self, center + Vector2(0, -radius * 0.30), radius * 0.36, glow_col if ready else Color(0.6, 0.6, 0.65))
	else:
		SbKit.draw_glyph(self, icon, center, radius * 0.5, SbTheme.TEXT)


## A torpedo picture lying on its side, nose to the right (no letters, so it
## reads the same in every language). `r` is half its length.
static func draw_torpedo(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var h: float = r * 0.42
	var body := PackedVector2Array([
		c + Vector2(-r * 0.75, -h), c + Vector2(r * 0.55, -h), c + Vector2(r, 0),
		c + Vector2(r * 0.55, h), c + Vector2(-r * 0.75, h),
	])
	var fin_top := PackedVector2Array([c + Vector2(-r * 0.75, -h), c + Vector2(-r, -h * 2.0), c + Vector2(-r * 0.45, -h)])
	var fin_bot := PackedVector2Array([c + Vector2(-r * 0.75, h), c + Vector2(-r, h * 2.0), c + Vector2(-r * 0.45, h)])
	for poly in [fin_top, fin_bot, body]:
		var ring: PackedVector2Array = (poly as PackedVector2Array).duplicate()
		ring.append(poly[0])
		ci.draw_polyline(ring, SbTheme.OUTLINE, 6.0, true)
	ci.draw_colored_polygon(fin_top, col.darkened(0.25))
	ci.draw_colored_polygon(fin_bot, col.darkened(0.25))
	ci.draw_colored_polygon(body, col)
	ci.draw_rect(Rect2(c + Vector2(-r * 0.2, -h), Vector2(r * 0.14, h * 2.0)), col.darkened(0.35))
	ci.draw_circle(c + Vector2(r * 0.45, -h * 0.35), h * 0.3, Color(1, 1, 1, 0.8))
