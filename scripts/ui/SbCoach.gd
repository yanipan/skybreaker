class_name SbCoach
extends Control
## One-time guides: a short bubble and a bouncing arrow at a control (or a point). Modelled on FleetDuel Coach.
## Rules: one on screen at a time; at most MAX_NEW_PER_SESSION new guides per app session; never during a
## cutscene, while the tree is paused or behind a popup (group "sb_modal"); closed by doing the thing (opts
## "action": a Signal) or by a tap; remembered in SbPrefs (ui_prefs.cfg); the Tips switch (SbPrefs.tips_on)
## turns them all off. Text arrives translated at the call site (tr with the English key, see docs/UI_KIT.md).
## Display only: never touches game state.


signal closed(guide_id: String, how: String)

const MAX_NEW_PER_SESSION := 2
const HOLD_SEC := 0.6			# a tap closes it only after this (a tap that was already on its way does not)
const MIN_SEEN_SEC := 1.5		# closed by something else before this: not remembered, it may come back
const TIMEOUT_SEC := 8.0
const BUBBLE_MAX_W := 640.0
const GAP := 70.0				# bubble edge to target edge: the arrow lives here
const BOUNCE_PX := 14.0
const BOUNCE_SEC := 0.6
## Group a cutscene root may join; SbCoach also recognises any node running scripts/Cutscene.gd.
const CUTSCENE_GROUP := &"sb_cutscene"

static var session_new := 0
static var _current: SbCoach = null

var guide_id := ""
var target: Control = null
var point := Vector2.ZERO		# used when target is null (canvas coordinates)
var opts: Dictionary = {}
var _text := ""
var _age := 0.0
var _closing := false
var _bubble: PanelContainer
var _label: Label
var _tip := Vector2.ZERO
var _tail := Vector2.ZERO
var _dir := Vector2.DOWN


# ================================================================ public API

## Shows guide `guide_id` now if every rule allows it. `at`: a Control or a Vector2 (canvas point).
## options: "action" (Signal that means "done"), "side" ("above" / "below" / "auto"), "timeout" (sec),
## "while_paused" (true: may show and stay while the tree is paused, for a screen that holds the pause itself,
## such as the shop), "info" (true: a pure info bubble, the tap that closes it is eaten; default false: a "do
## this" guide, taps outside the bubble go through so the player can do the thing), "budget" (false: does not count toward MAX_NEW_PER_SESSION and is not refused by it, for a
## guide the game needs, such as the fire guide).
static func offer(host: Control, guide_id: String, text: String, at: Variant, options: Dictionary = {}) -> bool:
	return try_offer(host, guide_id, text, at, options) == "shown"


## Same as offer, returns "shown" or why not: off, seen, paused, cutscene, modal, busy, budget, target, host.
static func try_offer(host: Control, guide_id: String, text: String, at: Variant, options: Dictionary = {}) -> String:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return "host"
	if not SbPrefs.tips_on():
		return "off"
	if SbPrefs.is_seen(guide_id):
		return "seen"
	if host.get_tree().paused and not bool(options.get("while_paused", false)):
		return "paused"
	if in_cutscene(host.get_tree()):
		return "cutscene"
	if modal_up(host.get_tree()):
		return "modal"
	if is_up():
		return "busy"
	var counts := bool(options.get("budget", true))
	if counts and session_new >= MAX_NEW_PER_SESSION:
		return "budget"
	var c := SbCoach.new()
	if at is Control:
		if not _target_ok(at as Control):
			c.free()
			return "target"
		c.target = at as Control
	elif at is Vector2:
		c.point = at as Vector2
	else:
		c.free()
		return "target"
	c.guide_id = guide_id
	c._text = text
	c.opts = options
	if counts:
		session_new += 1
	_current = c
	host.add_child(c)
	return "shown"


## Like offer, but waits (up to `give_up` s) while a popup, another guide, a pause or a cutscene is in the way.
static func offer_later(host: Control, guide_id: String, text: String, at: Variant, options: Dictionary = {}, first_wait: float = 0.9, give_up: float = 20.0) -> void:
	if host == null or not is_instance_valid(host):
		return
	var w := _Waiter.new()
	w.args = [guide_id, text, at, options]
	w.wait = first_wait
	w.give_up = give_up
	host.add_child(w)


static func is_up() -> bool:
	return _current != null and is_instance_valid(_current) and not _current._closing


static func current() -> SbCoach:
	return _current if is_up() else null


static func dismiss_all() -> void:
	if is_up():
		_current.close("dismissed")


## Tests: forget this session's count and close what is up. Seen guides live in SbPrefs (reset_seen).
static func reset_session() -> void:
	dismiss_all()
	session_new = 0


static func in_cutscene(tree: SceneTree) -> bool:
	if not tree.get_nodes_in_group(CUTSCENE_GROUP).is_empty():
		return true
	return _has_cutscene(tree.root, 0)


static func modal_up(tree: SceneTree) -> bool:
	for n in tree.get_nodes_in_group(&"sb_modal"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return true
	return false


static func _has_cutscene(n: Node, depth: int) -> bool:
	if depth > 4:
		return false
	for child in n.get_children():
		var s: Variant = child.get_script()
		if s is Script and str((s as Script).resource_path).ends_with("/Cutscene.gd"):
			return true
		if _has_cutscene(child, depth + 1):
			return true
	return false


static func _target_ok(t: Control) -> bool:
	if t == null or not is_instance_valid(t) or not t.is_inside_tree() or not t.is_visible_in_tree():
		return false
	var r := t.get_global_rect()
	return r.size.x >= 2.0 and r.size.y >= 2.0 and t.get_viewport().get_visible_rect().intersects(r)


# ================================================================ on screen

func _ready() -> void:
	name = "SbCoach"
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS		# so it can see a pause start and step aside
	z_index = 90
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP		# a tap on the bubble never reaches what is under it
	var s := SbKit.panel_style("panel")
	s.border_color = SbTheme.PRIMARY
	s.set_content_margin_all(SbTheme.SPACE_S)
	s.content_margin_left = SbTheme.SPACE_M
	s.content_margin_right = SbTheme.SPACE_M
	_bubble.add_theme_stylebox_override(&"panel", s)
	add_child(_bubble)
	_label = SbKit.label(_text, SbTheme.BODY, SbTheme.PRIMARY, "center", "para")
	_label.name = "CoachText"
	_bubble.add_child(_label)
	var w := minf(BUBBLE_MAX_W, size.x - 2.0 * SbTheme.SPACE_M)
	var font := _label.get_theme_font(&"font")
	var one_line := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.BODY).x + 2.0 * SbTheme.SPACE_M + SbTheme.TEXT_OUTLINE + 8.0
	_label.custom_minimum_size.x = minf(w, one_line) - 2.0 * SbTheme.SPACE_M
	var action: Variant = opts.get("action", null)
	if action is Signal and not (action as Signal).is_null():
		(action as Signal).connect(_on_action, CONNECT_ONE_SHOT)
	_layout()
	if target != null:
		SbKit.bump(target, 0.1)
	SbKit.pop_in(_bubble, 0.0, 0.7)
	SbKit.event_sound(&"coach_show")


func _exit_tree() -> void:
	if not _closing:
		_closing = true
		_remember(_age >= MIN_SEEN_SEC)
		closed.emit(guide_id, "gone")
	if _current == self:
		_current = null


const SCAN_SEC := 0.12
var _scan_left := 0.0


func _process(delta: float) -> void:
	if _closing:
		return
	_age += delta
	if target != null and not _target_ok(target):
		close("target_gone")
		return
	if get_tree().paused and not bool(opts.get("while_paused", false)):
		close("interrupted")
		return
	_scan_left -= delta		# the cutscene and popup checks walk the tree: a few times a second is enough
	if _scan_left <= 0.0:
		_scan_left = SCAN_SEC
		if SbCoach.in_cutscene(get_tree()) or SbCoach.modal_up(get_tree()):
			close("interrupted")
			return
	if _age >= float(opts.get("timeout", TIMEOUT_SEC)):
		close("timeout")
		return
	_layout()
	queue_redraw()


## Taps, per guide type (a press is a left click or a touch; the mouse wheel never counts):
## - On the bubble itself: always eaten (it looks like a panel, so nothing under it may fire). It closes the
##   guide once HOLD_SEC has passed.
## - Elsewhere, a "do this" guide (the default: every guide in the game points at what to do) lets the tap
##   through, so doing the thing works and also closes it.
## - Elsewhere, a pure info bubble (option "info": true) eats the tap that closes it.
func _input(event: InputEvent) -> void:
	if _closing:
		return
	var down := false
	var at := Vector2.ZERO
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		down = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
		at = mb.position
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		down = st.pressed
		at = st.position
	if not down:
		return
	var on_bubble := _bubble != null and _bubble.get_global_rect().has_point(get_canvas_transform().affine_inverse() * at)
	var info := bool(opts.get("info", false))
	if on_bubble or (info and _age >= HOLD_SEC):
		get_viewport().set_input_as_handled()
	if _age >= HOLD_SEC:
		close.call_deferred("tap")


func _on_action(_a: Variant = null, _b: Variant = null) -> void:
	close("action")


## how: "action", "tap", "timeout" (remembered) or anything else (remembered only if it was up MIN_SEEN_SEC).
func close(how: String) -> void:
	if _closing:
		return
	_closing = true
	_remember(how == "action" or how == "tap" or how == "timeout" or _age >= MIN_SEEN_SEC)
	if _current == self:
		_current = null
	closed.emit(guide_id, how)
	queue_free()


func text() -> String:
	return _text


func _remember(yes: bool) -> void:
	if yes:
		SbPrefs.mark_seen(guide_id)


func _layout() -> void:
	if _bubble == null:
		return
	var view := get_viewport_rect().size
	size = view
	var r := Rect2(point - Vector2(4, 4), Vector2(8, 8))
	if target != null and is_instance_valid(target):
		r = target.get_global_rect()
	var bs := _bubble.get_combined_minimum_size()
	_bubble.size = bs
	var ins := SbKit.safe_insets(get_viewport())
	var top_lim := float(ins.top) + SbTheme.SPACE_M
	var bot_lim := view.y - float(ins.bottom) - SbTheme.SPACE_M
	var side := str(opts.get("side", "auto"))
	if side == "auto":
		side = "above" if r.position.y - GAP - bs.y >= top_lim else "below"
	var pos := Vector2(r.get_center().x - bs.x * 0.5, 0.0)
	if side == "above":
		pos.y = r.position.y - GAP - bs.y
		_dir = Vector2.DOWN
	else:
		pos.y = r.end.y + GAP
		_dir = Vector2.UP
	var lo := float(ins.left) + SbTheme.SPACE_M
	var hi := view.x - float(ins.right) - SbTheme.SPACE_M - bs.x
	pos.x = clampf(pos.x, lo, maxf(lo, hi))
	pos.y = clampf(pos.y, top_lim, maxf(top_lim, bot_lim - bs.y))
	_bubble.position = pos
	var b := Rect2(pos, bs)
	var x := clampf(r.get_center().x, b.position.x + 34.0, b.end.x - 34.0)
	if side == "above":
		_tip = Vector2(x, r.position.y - 6.0)
		_tail = Vector2(x, b.end.y)
	else:
		_tip = Vector2(x, r.end.y + 6.0)
		_tail = Vector2(x, b.position.y)


func _draw() -> void:
	var bounce := (0.5 - 0.5 * cos(_age * TAU / BOUNCE_SEC)) * BOUNCE_PX * SbKit.motion_scale()
	var tip := _tip - _dir * (BOUNCE_PX - bounce)
	var head := 30.0
	var half := 24.0
	var base := tip - _dir * head
	var tail := _tail
	if (base - tail).dot(_dir) < 6.0:
		tail = base - _dir * 6.0
	var side := Vector2(-_dir.y, _dir.x)
	draw_line(tail, base, SbTheme.OUTLINE, 22.0, true)
	draw_colored_polygon(PackedVector2Array([tip + _dir * 5.0, base + side * (half + 6.0) - _dir * 3.0, base - side * (half + 6.0) - _dir * 3.0]), SbTheme.OUTLINE)
	draw_line(tail, base + _dir * 2.0, SbTheme.PRIMARY, 13.0, true)
	draw_colored_polygon(PackedVector2Array([tip, base + side * half, base - side * half]), SbTheme.PRIMARY)


class _Waiter extends Node:
	var args: Array = []
	var wait := 0.9
	var give_up := 20.0
	var _t := 0.0
	var _next := 0.0

	func _ready() -> void:
		_next = wait
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		_t += delta
		if _t < _next:
			return
		_next = _t + 0.3
		var host := get_parent() as Control
		if host == null or _t > give_up:
			queue_free()
			return
		var got := SbCoach.try_offer(host, str(args[0]), str(args[1]), args[2], args[3] as Dictionary)
		if got in ["paused", "cutscene", "modal", "busy", "target"]:
			return
		queue_free()
