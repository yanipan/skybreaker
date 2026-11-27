extends Control
## Mini-screen stick (6/11 v3). A small portrait map of the play field: the
## thumb's spot on the map is where the ship flies (Player.set_stick_target),
## and the cyan dot shows where the ship is now. A touch that starts anywhere
## in the hit square grabs it; dragging off the map clamps to its edge.
## Only a finger that STARTED here is ours: a steering finger sliding across
## passes through to the ship.

signal aimed(u: Vector2, active: bool)

var base_radius: float = 100.0    ## kept for layout compatibility (ring size)
var screen_aspect: float = 816.0 / 1452.0   ## play field width / height
var ship_u: Vector2 = Vector2(0.5, 0.8)     ## ship position on the map, set by MobileControls
var col_base: Color = Color(0.55, 0.95, 1.0, 0.85)
var _touch: int = -1
var _mouse: bool = false
var _thumb_u: Vector2 = Vector2(-1, -1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


## The map rectangle inside the control, portrait, centered.
func map_rect() -> Rect2:
	var h: float = size.y * 0.92
	var w: float = minf(h * screen_aspect, size.x * 0.92)
	h = w / screen_aspect
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point)


## Local point -> map point (0..1), clamped.
func to_map(local_pos: Vector2) -> Vector2:
	var r: Rect2 = map_rect()
	return ((local_pos - r.position) / r.size).clamp(Vector2.ZERO, Vector2.ONE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch == -1:
			_touch = event.index
			_aim(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _touch:
			_aim(event.position)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_mouse = event.pressed
		if event.pressed:
			_aim(event.position)
		else:
			_release()
		accept_event()
	elif event is InputEventMouseMotion and _mouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_aim(event.position)
		accept_event()


func _aim(local_pos: Vector2) -> void:
	_thumb_u = to_map(local_pos)
	aimed.emit(_thumb_u, true)
	queue_redraw()


func _release() -> void:
	_touch = -1
	_mouse = false
	_thumb_u = Vector2(-1, -1)
	aimed.emit(Vector2.ZERO, false)
	queue_redraw()


## Drop a stuck finger (pause / focus loss never delivers the release).
func reset() -> void:
	if _touch != -1 or _mouse:
		_release()


func is_active() -> bool:
	return _touch != -1 or _mouse


func set_ship_u(u: Vector2) -> void:
	if u.distance_squared_to(ship_u) > 0.00001:
		ship_u = u
		queue_redraw()


## 27/11 (Q-007): the box must read as a control, not an empty map. A filled
## panel like the wheel's, a ship marker, a thumb knob with four arrows, and
## a soft pulse until the first touch of the session. Drawing only.
static var touched_once: bool = false
var _t: float = 0.0
var _panel: StyleBoxFlat = StyleBoxFlat.new()


## Clarity pass 27/11: two ways to move confused new players ("DRAG TO MOVE" while a box sat on screen). The
## stick works exactly as before, but until it is first used in a session it is drawn faded and still, so the
## first thing taught is dragging; the first touch brings it up to full strength.
const IDLE_ALPHA: float = 0.38


func _process(_delta: float) -> void:
	set_process(false)		# no idle pulse any more (it invited taps on the box)


func idle_look() -> bool:
	return not touched_once and not is_active()


func _draw() -> void:
	if is_active():
		touched_once = true
	modulate.a = IDLE_ALPHA if idle_look() else 1.0
	var r: Rect2 = map_rect()
	var active: bool = is_active()
	var panel := _panel		# one box, reused: this redraws every frame the ship moves
	panel.bg_color = Color(SbTheme.PANEL, 0.62 if active else 0.48)
	panel.set_corner_radius_all(SbTheme.RADIUS)
	panel.set_border_width_all(SbTheme.OUTLINE_W)
	panel.border_color = Color(col_base, 0.95 if active else 0.6)
	draw_style_box(panel, r)
	var ship_p: Vector2 = r.position + r.size * ship_u
	# Thumb knob: where the thumb is, or resting in the middle with arrows.
	var knob: Vector2 = r.position + r.size * (_thumb_u if (active and _thumb_u.x >= 0.0) else Vector2(0.5, 0.5))
	var kr: float = minf(r.size.x, r.size.y) * 0.2
	if active and _thumb_u.x >= 0.0:
		draw_line(ship_p, knob, Color(col_base, 0.45), 3.0, true)
	draw_circle(knob, kr + 3.0, SbTheme.OUTLINE)
	draw_circle(knob, kr, Color(col_base, 0.55 if active else 0.35))
	draw_circle(knob, kr * 0.55, Color(SbTheme.TEXT, 0.85 if active else 0.6))
	if not active:
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var tip: Vector2 = knob + d * (kr + 22.0)
			var side := Vector2(-d.y, d.x) * 9.0
			var tri := PackedVector2Array([tip, tip - d * 13.0 + side, tip - d * 13.0 - side])
			draw_colored_polygon(tri, Color(col_base, 0.85))
	# The ship, as a small arrow head pointing up.
	var s: float = 11.0
	var ship := PackedVector2Array([ship_p + Vector2(0, -s), ship_p + Vector2(s * 0.8, s * 0.7), ship_p + Vector2(0, s * 0.35), ship_p + Vector2(-s * 0.8, s * 0.7)])
	var ring := ship.duplicate()
	ring.append(ship[0])
	draw_polyline(ring, SbTheme.OUTLINE, 5.0, true)
	draw_colored_polygon(ship, SbTheme.SECONDARY.lightened(0.3))
