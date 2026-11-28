extends CanvasLayer
class_name ControlsGuide
## First-run controls guide (final round 28/11, owner decision: teach HOLD-to-fire before the first run instead
## of auto-fire). One screen: the fight screen's own controls, drawn where the fight puts them, on a dark
## field. Kid panel r5: CONTROLS ONLY, at most four callouts: the ship (drag, or the stick when it is on),
## the wheel (ONE box: hold to shoot, slide to switch, each with a drawn hint), the torpedo button (drawn by the
## real button script, with its ammo pips). The HUD stays drawn but dimmed, with no box, so nothing invites
## a tap there. A small hand shows press-and-hold on the wheel (kit motion: still with reduce motion).
## One big GOT IT. Shown once to a NEW player when NEW GAME is tapped (StartScreen), and again from SETTINGS > HOW TO
## PLAY. Display only: it never starts, pauses or changes a run, never draws a random number, never touches
## a timer; the seen flag lives in SbPrefs (ui_prefs.cfg), never in the run save.

## how: "got_it" (the button) or "back" (Android back / Escape).
signal closed(how: String)

## SbPrefs "seen" id.
const SEEN_ID := "controls_guide"
const LAYER := 45
const MainScript := preload("res://scripts/Main.gd")
const ButtonScript := preload("res://scripts/MobileControlsButton.gd")
const SHIP_TEX := "res://assets/sprites/playership.png"

var _root: Control
var _rings: Array[Rect2] = []		## highlighted controls, canvas coordinates
var _links: Array = []				## [chip, target point] pairs for the pointer lines
var _closing := false
## The label chips by what they explain (tests read them): move, fire, switch, torpedo, bars, coins.
var chips: Dictionary = {}
var got_it: Button = null
var title: Label = null


## A new player is one who has never played: no intro watched, no record, no saved run, never won.
## Existing players (anyone with a save from an earlier run) never get the guide on their own.
static func is_new_player() -> bool:
	return not GameState.intro_seen and GameState.high_score <= 0 and not GameState.has_active_run and not GameState.won_once


static func should_show_first() -> bool:
	return is_new_player() and not SbPrefs.is_seen(SEEN_ID)


## Opens the guide on `host`. `then` runs once after it closes: only on GOT IT, or on any close when
## `on_any_close` (back cancels a NEW GAME, but always returns to SETTINGS).
static func open(host: Node, then: Callable = Callable(), on_any_close: bool = false) -> ControlsGuide:
	var g := ControlsGuide.new()
	g.name = "ControlsGuide"
	if then.is_valid():
		g.closed.connect(func(how: String) -> void:
			if on_any_close or how == "got_it":
				then.call(), CONNECT_ONE_SHOT)
	host.add_child(g)
	return g


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "GuideRoot"
	_root.theme = SbTheme.make_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP		# nothing under the guide takes a tap
	_root.add_to_group(&"sb_modal")
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := SbKit.back_catcher()
	back.back_unhandled.connect(close.bind("back"))
	add_child(back)
	_build()
	(func() -> void: _layout()).call_deferred()		# kit labels measure their text a frame late


func close(how: String = "got_it") -> void:
	if _closing:
		return
	_closing = true
	SbPrefs.mark_seen(SEEN_ID)
	closed.emit(how)
	queue_free()


func _build() -> void:
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.color = Color(SbTheme.BG, 0.96)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lines := _Lines.new()
	lines.name = "Lines"
	lines.guide = self
	_root.add_child(lines)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title = SbKit.label(tr("HOW TO PLAY"), SbTheme.TITLE, SbTheme.PRIMARY, "center", "line")
	title.name = "Title"
	title.add_theme_font_override(&"font", SbTheme.strong_font())
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_root.add_child(title)
	got_it = SbKit.button(tr("GOT IT"), "primary")
	got_it.name = "GotItButton"
	got_it.pressed.connect(close.bind("got_it"))
	_root.add_child(got_it)
	chips["move"] = _chip("move", [["", tr("DRAG TO MOVE")]])
	if GameState.joystick_enabled:
		chips["stick"] = _chip("stick", [["", tr("OR USE THE STICK")]])
	chips["wheel"] = _chip("wheel", [["hold", tr("HOLD HERE TO FIRE")], ["slide", tr("SLIDE TO SWITCH GUNS")]])
	chips["torpedo"] = _chip("torpedo", [["", tr("TAP TO FIRE A TORPEDO")]])


## A label box: one row per [hint, text]; hint "hold" / "slide" draws a small picture before the words
## (after them in a right-to-left language).
func _chip(k: String, rows: Array) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "Chip_" + k
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := SbKit.panel_style("panel")
	st.bg_color = Color(SbTheme.OUTLINE, 0.94)
	st.border_color = SbTheme.PRIMARY
	st.set_border_width_all(4)
	st.set_corner_radius_all(SbTheme.SPACE_M)
	st.content_margin_left = SbTheme.SPACE_S
	st.content_margin_right = SbTheme.SPACE_S
	st.content_margin_top = SbTheme.SPACE_XS
	st.content_margin_bottom = SbTheme.SPACE_XS
	box.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	box.add_child(col)
	var rtl: bool = TranslationServer.get_locale().begins_with("he") or TranslationServer.get_locale().begins_with("ar")
	for i in rows.size():
		var hint: String = rows[i][0]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
		var l := SbKit.label(String(rows[i][1]), SbTheme.BODY, SbTheme.PRIMARY, "center", "para")
		l.name = "Word" if i == 0 else "Word%d" % i
		l.add_theme_font_override(&"font", SbTheme.strong_font())
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ic: Control = null
		if hint != "":
			ic = _Hint.new()
			ic.kind = hint
			ic.name = "Hint_" + hint
			ic.custom_minimum_size = Vector2(44, 44)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if ic != null and not rtl:
			row.add_child(ic)
		row.add_child(l)
		if ic != null and rtl:
			row.add_child(ic)
		col.add_child(row)
	_root.add_child(box)
	return box


## Every label in a chip (tests, layout).
func chip_labels(chip: Control) -> Array[Label]:
	var out: Array[Label] = []
	for n in chip.find_children("Word*", "Label", true, false):
		out.append(n as Label)
	return out


## Places the fight's controls where Main and MobileControls put them, then the labels next to them.
func _layout() -> void:
	if not is_inside_tree():
		return
	var vs: Vector2 = _root.get_viewport_rect().size
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	var safe := Rect2(float(ins.left), float(ins.top), vs.x - float(ins.left) - float(ins.right), vs.y - float(ins.top) - float(ins.bottom))
	var lo: float = safe.position.x + SbTheme.SPACE_M
	var hi: float = safe.end.x - SbTheme.SPACE_M
	_rings.clear()
	_links.clear()
	for c in _root.get_children():
		if String(c.name).begins_with("Fake"):
			c.free()
	var right: bool = GameState.controls_side == 1
	var inward: float = -1.0 if right else 1.0
	# --- HUD, top left, dimmed and unboxed (Main._spawn_hud): only so the screen looks like the fight
	var hud := VBoxContainer.new()
	hud.name = "FakeHud"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	hud.modulate = Color(1, 1, 1, 0.35)
	_root.add_child(hud)
	_root.move_child(hud, 1)
	var hearts := HBoxContainer.new()
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	for i in 3:
		hearts.add_child(SbKit.icon("heart", MainScript.HEART_PX))
	var lw := SbKit.label(tr("LIVES"), SbTheme.SMALL, SbTheme.TEXT, "start", "line")
	lw.add_theme_font_override(&"font", SbTheme.strong_font())
	lw.autowrap_mode = TextServer.AUTOWRAP_OFF
	lw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hearts.add_child(lw)
	hud.add_child(hearts)
	var gauge: Control = MainScript.HullGauge.new()
	gauge.process_mode = Node.PROCESS_MODE_DISABLED
	hud.add_child(gauge)
	gauge.call("set_values", 0.8, 3.0, 4)
	var coins := SbKit.counter(120, "money", SbTheme.BODY)
	coins.alignment = BoxContainer.ALIGNMENT_BEGIN
	coins.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hud.add_child(coins)
	hud.position = Vector2(lo, float(ins.top) + SbTheme.SPACE_S)
	hud.size = hud.get_combined_minimum_size()
	var hud_bottom: float = hud.position.y + hud.get_combined_minimum_size().y
	# --- the wheel, the torpedo button and the stick (MobileControls layouts)
	var bsize: float = MobileControls.BUTTON_BASE_SIZE * clampf(vs.x / 816.0, 0.85, 1.4)
	var lay: Array = MobileControls.wheel_layout(safe, bsize, GameState.controls_side)
	var wc: Vector2 = lay[0]
	var wr: float = lay[1]
	var tc: Vector2 = lay[2]
	var trr: float = lay[3]
	var wheel := MobileFireWheel.new()
	wheel.name = "FakeWheel"
	wheel.radius = wr
	wheel.right_side = right
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: float = wr * MobileFireWheel.HIT_SLACK
	wheel.size = Vector2(box, box) * 2.0
	wheel.position = wc - Vector2(box, box)
	_root.add_child(wheel)
	_root.move_child(wheel, 2)
	# the torpedo button drawn by the fight's own button script, loaded with 2 of 2
	var torp := Control.new()
	torp.name = "FakeTorpedo"
	torp.set_script(ButtonScript)
	torp.size = Vector2(trr, trr) * 2.0
	torp.position = tc - Vector2(trr, trr)
	torp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	torp.set_meta("col_panel", MobileControls.COL_PANEL)
	torp.set_meta("col_border", Color(MobileFireWheel.TORPEDO_COLOR, 0.80))
	torp.set_meta("col_glow", MobileFireWheel.TORPEDO_COLOR)
	torp.set_meta("icon", "torpedo")
	torp.set_meta("ready", true)
	torp.set_meta("ammo", 2)
	torp.set_meta("ammo_max", 2)
	_root.add_child(torp)
	_root.move_child(torp, 2)
	var stick_r := Rect2()
	if GameState.joystick_enabled:
		var jl: Array = MobileControls.joystick_layout(safe, bsize, GameState.controls_side)
		var hit: float = jl[2]
		var joy := Control.new()
		joy.name = "FakeStick"
		joy.set_script(preload("res://scripts/MobileJoystick.gd"))
		joy.size = Vector2(hit, hit) * 2.0
		joy.position = (jl[0] as Vector2 - Vector2(hit, hit)).clamp(safe.position, safe.end - joy.size)
		joy.set("base_radius", jl[1])
		joy.set("screen_aspect", vs.x / maxf(vs.y, 1.0))
		joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		joy.process_mode = Node.PROCESS_MODE_DISABLED
		_root.add_child(joy)
		_root.move_child(joy, 2)
		var mr: Rect2 = joy.call("map_rect") if joy.has_method("map_rect") else Rect2(Vector2.ZERO, joy.size)
		stick_r = Rect2(joy.position + mr.position, mr.size)
	var wheel_r := Rect2(wc - Vector2(wr, wr), Vector2(wr, wr) * 2.0)
	var torp_r := Rect2(tc - Vector2(trr, trr), Vector2(trr, trr) * 2.0)
	_rings.append(wheel_r.grow(SbTheme.SPACE_XS))
	_rings.append(torp_r.grow(SbTheme.SPACE_XS))
	if stick_r.size.x > 0.0:
		_rings.append(stick_r.grow(SbTheme.SPACE_XS))
	var stick_chip := Rect2()
	if stick_r.size.x > 0.0 and chips.has("stick"):
		# the stick's own short label, right above it
		_place(chips.stick, Vector2(stick_r.get_center().x, stick_r.position.y - SbTheme.SPACE_L), hi - lo, "bottom_mid")
		_links.append([chips.stick, Vector2(stick_r.get_center().x, stick_r.position.y - SbTheme.SPACE_XS)])
		stick_chip = (chips.stick as Control).get_rect()
	# --- torpedo label beside the button, toward the middle
	var tx: float = torp_r.end.x + SbTheme.SPACE_L if inward > 0.0 else torp_r.position.x - SbTheme.SPACE_L
	var t_room: float = (hi - tx) if inward > 0.0 else (tx - lo)
	if stick_r.size.x > 0.0:
		t_room = minf(t_room, ((stick_r.position.x - SbTheme.SPACE_S) - tx) if inward > 0.0 else (tx - (stick_r.end.x + SbTheme.SPACE_S)))
	_place(chips.torpedo, Vector2(tx, torp_r.get_center().y), maxf(180.0, t_room), "left_mid" if inward > 0.0 else "right_mid")
	var t_lines: int = 0
	for tl in chip_labels(chips.torpedo):
		t_lines += maxi(1, tl.get_line_count())
	var t_rect: Rect2 = (chips.torpedo as Control).get_rect()
	if t_lines > 2 or t_rect.intersects(stick_r.grow(SbTheme.SPACE_XS)) or t_rect.intersects(wheel_r) or (stick_chip.size.x > 0.0 and t_rect.grow(SbTheme.SPACE_S).intersects(stick_chip)):
		# no room beside it: above the button (and above the stick's label) instead
		var ty: float = torp_r.position.y
		if stick_chip.size.x > 0.0:
			ty = minf(ty, stick_chip.position.y)
		_place(chips.torpedo, Vector2(torp_r.get_center().x, ty - SbTheme.SPACE_L), hi - lo, "bottom_mid")
		_links.append([chips.torpedo, Vector2(torp_r.get_center().x, torp_r.position.y - SbTheme.SPACE_XS)])
	else:
		_links.append([chips.torpedo, Vector2(torp_r.end.x + SbTheme.SPACE_XS if inward > 0.0 else torp_r.position.x - SbTheme.SPACE_XS, torp_r.get_center().y)])
	# --- the wheel's ONE box, above the torpedo button on the wheel's side
	var top_y: float = minf(minf(torp_r.position.y, wheel_r.position.y), (chips.torpedo as Control).get_rect().position.y) - SbTheme.SPACE_L
	if stick_chip.size.x > 0.0:
		top_y = minf(top_y, stick_chip.position.y - SbTheme.SPACE_L)
	_place(chips.wheel, Vector2(lo if inward > 0.0 else hi, top_y), (hi - lo), "bottom_left" if inward > 0.0 else "bottom_right")
	var wbox: Rect2 = (chips.wheel as Control).get_rect()
	_links.append([chips.wheel, Vector2(clampf(wc.x, wbox.position.x + 30.0, wbox.end.x - 30.0), wheel_r.position.y - SbTheme.SPACE_XS)])
	# --- the ship above the wheel's box, DRAG TO MOVE over it (beside it on short screens)
	var ship := TextureRect.new()
	ship.name = "FakeShip"
	ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ship.texture = load(SHIP_TEX) if ResourceLoader.exists(SHIP_TEX) else null
	ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var short: bool = vs.y < 1500.0
	var sw: float = (96.0 if short else 120.0) * clampf(vs.x / 816.0, 1.0, 1.4)
	ship.size = Vector2(sw, sw)
	ship.position = Vector2(vs.x * (0.38 if inward > 0.0 else 0.62) - sw * 0.5, wbox.position.y - (SbTheme.SPACE_M if short else SbTheme.SPACE_L) - sw)		# a little toward the wheel: room for its label
	_root.add_child(ship)
	_root.move_child(ship, 2)
	var ship_r := Rect2(ship.position, ship.size)
	_rings.append(ship_r.grow(SbTheme.SPACE_XS))
	# DRAG TO MOVE beside the ship, away from the wheel (bottom-aligned, so long words grow upward)
	var mx0: float = ship_r.end.x + SbTheme.SPACE_L if inward > 0.0 else ship_r.position.x - SbTheme.SPACE_L
	_place(chips.move, Vector2(mx0, ship_r.end.y), maxf(180.0, (hi - mx0) if inward > 0.0 else (mx0 - lo)), "bottom_left" if inward > 0.0 else "bottom_right")
	var move_to := Vector2(ship_r.end.x + SbTheme.SPACE_XS if inward > 0.0 else ship_r.position.x - SbTheme.SPACE_XS, ship_r.get_center().y)
	_links.append([chips.move, move_to])

	# --- title between the HUD and the ship's label; GOT IT at the bottom, away from the wheel, clear of the stick
	# the title sits beside the dimmed HUD (the top right is free: nothing there is explained)
	var band_top: float = hud_bottom + SbTheme.SPACE_S
	var tx0: float = hud.position.x + hud.get_combined_minimum_size().x + SbTheme.SPACE_L
	title.custom_minimum_size = Vector2(maxf(160.0, hi - tx0), 0)
	title.size = Vector2(title.custom_minimum_size.x, 0)
	title.size = Vector2(title.custom_minimum_size.x, title.get_combined_minimum_size().y)
	title.position = Vector2(tx0, hud.position.y + maxf(0.0, (hud_bottom - hud.position.y - title.size.y) * 0.5))
	# GOT IT: the first spot clear of every label, ring and the title (bottom on the side away from the wheel
	# first, where the thumb that steers rests)
	var gh: float = SbTheme.MIN_TOUCH.y + SbTheme.SPACE_S
	var half: float = (hi - lo) * 0.5 - SbTheme.SPACE_S
	var away_x: float = (hi - half) if inward > 0.0 else lo
	var bottom: float = safe.end.y - SbTheme.SPACE_M - gh
	var cands: Array = [Rect2(away_x, bottom, half, gh)]
	if stick_r.size.x > 0.0:
		cands.append(Rect2(away_x, stick_r.position.y - SbTheme.SPACE_L - gh, half, gh))
	cands.append(Rect2(tx0, title.position.y + title.size.y + SbTheme.SPACE_M + 2.0, maxf(240.0, hi - tx0), gh))
	cands.append(Rect2(tx0, hud.position.y, maxf(240.0, hi - tx0), gh))		# top right, the title then goes under it
	cands.append(Rect2(vs.x * 0.5 - minf(hi - lo, 520.0) * 0.5, band_top, minf(hi - lo, 520.0), gh))
	# then any clear spot, scanning up from the bottom
	var y := bottom
	while y > band_top:
		for wdt in [half, minf(half, 360.0)]:
			cands.append(Rect2((hi - wdt) if inward > 0.0 else lo, y, wdt, gh))
			cands.append(Rect2(vs.x * 0.5 - wdt * 0.5, y, wdt, gh))
		y -= 24.0
	var pick: Rect2 = _first_clear(cands, safe)
	if pick.size.x > 0.0 and is_equal_approx(pick.position.y, hud.position.y) and is_equal_approx(pick.position.x, tx0):
		title.position.y = pick.end.y + SbTheme.SPACE_S
	if pick.size.x <= 0.0:
		pick = Rect2(vs.x * 0.5 - minf(hi - lo, 520.0) * 0.5, band_top, minf(hi - lo, 520.0), gh)
	got_it.custom_minimum_size = pick.size
	got_it.size = got_it.get_combined_minimum_size()
	got_it.position = pick.position
	# --- the hand on the wheel's top slice: press and hold
	_place_hand(wc + Vector2(0, -wr * 0.93), wr)		# on the top slice's rim, clear of its name
	(_root.get_node(^"Lines") as Control).queue_redraw()
	# wrapped labels learn their height a frame after their width: lay out again until it settles (3 passes)
	_passes += 1
	if _passes < 4 and is_inside_tree():
		get_tree().process_frame.connect(_layout, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	if not _arrived:
		_arrived = true
		SbKit.arrive([title, got_it] + chips.values())


var _hand: Control = null
var _hand_tw: Tween = null


## The first rect in `cands` inside the safe area and clear of the title, every label and every ring.
func _first_clear(cands: Array, safe: Rect2) -> Rect2:
	var avoid: Array[Rect2] = [title.get_rect()]
	for k in chips:
		avoid.append((chips[k] as Control).get_rect())
	for r in _rings:
		avoid.append(r)
	for cand in cands:
		var c: Rect2 = cand
		var ok := c.end.y <= safe.end.y and c.position.y >= safe.position.y
		for r in avoid:
			if c.grow(SbTheme.SPACE_M).intersects(r):
				ok = false
		if ok:
			return c
	return Rect2()


func _place_hand(at: Vector2, wr: float) -> void:
	if _hand == null or not is_instance_valid(_hand):
		_hand = _Hand.new()
		_hand.name = "Hand"
		_root.add_child(_hand)
	var hs: float = wr * 0.62
	_hand.size = Vector2(hs, hs * 1.3)
	_hand.position = at - Vector2(hs * 0.5, hs * 1.2)		# the fingertip (bottom middle) sits on `at`
	_hand.set("tip", Vector2(hs * 0.5, hs * 1.2))
	if _hand_tw != null and _hand_tw.is_valid():
		return
	_hand_tw = SbKit.tween(_hand)
	if _hand_tw == null:
		_hand.set("press", 1.0)		# reduce motion: one still picture of the finger pressing
		return
	_hand_tw.set_loops()
	_hand_tw.tween_property(_hand, "press", 0.0, 0.01)
	_hand_tw.tween_property(_hand, "lift", 1.0, 0.01)
	_hand_tw.tween_property(_hand, "lift", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hand_tw.tween_property(_hand, "press", 1.0, 0.9)
	_hand_tw.tween_interval(0.4)
	_hand_tw.tween_property(_hand, "lift", 1.0, 0.3)


var _arrived := false
var _passes := 0


## Puts a chip so `anchor` of it sits at `at`, at most `max_w` wide, inside the safe area.
func _place(chip: Control, at: Vector2, max_w: float, anchor: String) -> void:
	var labels := chip_labels(chip)
	var pad: float = SbTheme.SPACE_S * 2.0 + 8.0
	var natural: float = 0.0
	for l in labels:
		var f: Font = l.get_theme_font(&"font")
		var px: int = l.get_theme_font_size(&"font_size")
		var extra: float = 44.0 + SbTheme.SPACE_XS if l.get_parent().get_child_count() > 1 else 0.0
		natural = maxf(natural, f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 8.0 + extra + pad)
	var w: float = minf(natural, max_w)
	for l in labels:
		var extra2: float = 44.0 + SbTheme.SPACE_XS if l.get_parent().get_child_count() > 1 else 0.0
		l.custom_minimum_size = Vector2(w - pad - extra2, 0)
		l.size = Vector2(l.custom_minimum_size.x, 0)
		l.update_minimum_size()
		l.size = Vector2(l.custom_minimum_size.x, l.get_combined_minimum_size().y)
	for l in labels:
		var n: Node = l.get_parent()
		while n != null and n != chip:
			(n as Control).update_minimum_size()
			n = n.get_parent()
	chip.update_minimum_size()
	chip.size = Vector2(w, 0)
	chip.size = chip.get_combined_minimum_size()
	var s: Vector2 = chip.size
	var p := at
	match anchor:
		"left_mid": p = at - Vector2(0, s.y * 0.5)
		"right_mid": p = at - Vector2(s.x, s.y * 0.5)
		"bottom_mid": p = at - Vector2(s.x * 0.5, s.y)
		"bottom_left": p = at - Vector2(0, s.y)
		"bottom_right": p = at - Vector2(s.x, s.y)
	var vs: Vector2 = _root.get_viewport_rect().size
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	p.x = clampf(p.x, float(ins.left) + SbTheme.SPACE_M, maxf(float(ins.left) + SbTheme.SPACE_M, vs.x - float(ins.right) - SbTheme.SPACE_M - s.x))
	p.y = clampf(p.y, float(ins.top) + SbTheme.SPACE_S, maxf(float(ins.top) + SbTheme.SPACE_S, vs.y - float(ins.bottom) - SbTheme.SPACE_S - s.y))
	chip.position = p


## Rects of everything with words or a ring (tests).
func text_rects() -> Array[Rect2]:
	var out: Array[Rect2] = [title.get_global_rect(), got_it.get_global_rect()]
	for k in chips:
		out.append((chips[k] as Control).get_global_rect())
	return out


func ring_rects() -> Array[Rect2]:
	return _rings


class _Lines extends Control:
	var guide: ControlsGuide = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if guide == null:
			return
		for r in guide._rings:
			draw_style_box(_ring_style(), r)
		for pair in guide._links:
			var chip := pair[0] as Control
			var to: Vector2 = pair[1]
			var cr := chip.get_rect()
			var from := Vector2(clampf(to.x, cr.position.x + 20.0, cr.end.x - 20.0), clampf(to.y, cr.position.y, cr.end.y))
			if absf(from.y - to.y) < 1.0 or (to.x < cr.position.x or to.x > cr.end.x):
				from = Vector2(cr.position.x if to.x < cr.position.x else (cr.end.x if to.x > cr.end.x else from.x), clampf(to.y, cr.position.y + 12.0, cr.end.y - 12.0))
			draw_line(from, to, SbTheme.OUTLINE, 10.0, true)
			draw_line(from, to, SbTheme.PRIMARY, 5.0, true)
			draw_circle(to, 9.0, SbTheme.OUTLINE)
			draw_circle(to, 6.0, SbTheme.PRIMARY)

	var _sb: StyleBoxFlat = null

	func _ring_style() -> StyleBoxFlat:
		if _sb == null:
			_sb = StyleBoxFlat.new()
			_sb.draw_center = false
			_sb.set_border_width_all(5)
			_sb.border_color = SbTheme.PRIMARY
			_sb.set_corner_radius_all(SbTheme.SPACE_M)
		return _sb


## A small drawn hint before a wheel line: "hold" = a fingertip on a dot with a ring, "slide" = a curved arrow.
class _Hint extends Control:
	var kind := "hold"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		if kind == "hold":
			draw_arc(c, r, 0.0, TAU, 32, SbTheme.PRIMARY, 4.0, true)
			draw_circle(c, r * 0.45, SbTheme.PRIMARY)
		else:
			var pts := PackedVector2Array()
			for i in 13:
				var a: float = lerpf(PI * 1.15, PI * 1.85, float(i) / 12.0)
				pts.append(c + Vector2(cos(a), sin(a)) * r + Vector2(0, r * 0.45))
			draw_polyline(pts, SbTheme.PRIMARY, 5.0, true)
			var tip: Vector2 = pts[pts.size() - 1]
			var d: Vector2 = (tip - pts[pts.size() - 2]).normalized()
			var side := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([tip + d * 9.0, tip + side * 8.0 - d * 3.0, tip - side * 8.0 - d * 3.0]), SbTheme.PRIMARY)


## The teaching hand: a fingertip that comes down onto the wheel and holds (press 0..1 grows a ring under
## it), then lifts (lift 0..1 moves it up). Drawn, no image, no words.
class _Hand extends Control:
	var tip := Vector2.ZERO
	var press: float = 0.0:
		set(v):
			press = v
			queue_redraw()
	var lift: float = 0.0:
		set(v):
			lift = v
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var up := Vector2(0, -lift * size.y * 0.14)
		var t: Vector2 = tip + up
		if press > 0.0 and lift < 0.05:
			draw_arc(tip, 10.0 + press * size.x * 0.28, 0.0, TAU, 32, Color(SbTheme.PRIMARY, 0.9 - press * 0.4), 5.0, true)
		var w: float = size.x * 0.26
		# finger (a rounded bar from the tip down-right) and a palm
		var base := t + Vector2(0, -size.y * 0.42)		# the finger points down from above
		draw_line(t, base, SbTheme.OUTLINE, w + 8.0, true)
		draw_line(t, base, Color.WHITE, w, true)
		draw_circle(t, w * 0.5 + 4.0, SbTheme.OUTLINE)
		draw_circle(t, w * 0.5, Color.WHITE)
		var palm := Rect2(base + Vector2(-w * 1.3, -size.y * 0.40), Vector2(w * 2.6, size.y * 0.42))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.WHITE
		sb.border_color = SbTheme.OUTLINE
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(int(w))
		draw_style_box(sb, palm)
