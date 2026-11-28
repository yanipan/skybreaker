extends CanvasLayer
class_name ControlsGuide
## First-run controls guide (final round 28/11, owner decision: teach HOLD-to-fire before the first run instead
## of auto-fire). One screen: the fight screen's own controls, drawn where the fight puts them, on a dark
## field, each with a yellow ring and a short label: drag the ship to move, hold the wheel to shoot, slide on
## the wheel to change gun, tap the torpedo, keep the shield and health bars full, coins buy upgrades. One big
## GOT IT. Shown once to a NEW player when NEW GAME is tapped (StartScreen), and again from SETTINGS > HOW TO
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
	get_tree().process_frame.connect(_layout, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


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
	for k in ["move", "fire", "switch", "torpedo", "bars", "coins"]:
		var text: String = {"move": "DRAG TO MOVE", "fire": "HOLD HERE TO FIRE", "switch": "SLIDE TO SWITCH GUNS",
			"torpedo": "TAP TO FIRE A TORPEDO", "bars": "KEEP THESE FULL", "coins": "COINS BUY UPGRADES"}[k]
		chips[k] = _chip(k, tr(text))


func _chip(k: String, text: String) -> PanelContainer:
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
	var l := SbKit.label(text, SbTheme.BODY, SbTheme.PRIMARY, "center", "para")
	l.name = "Word"
	l.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(l)
	_root.add_child(box)
	return box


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
	# --- HUD, top left: hearts + LIVES, the shield / health gauge, the coins (Main._spawn_hud)
	var hud := VBoxContainer.new()
	hud.name = "FakeHud"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	_root.add_child(hud)
	_root.move_child(hud, 2)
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
	gauge.name = "FakeGauge"
	gauge.process_mode = Node.PROCESS_MODE_DISABLED
	hud.add_child(gauge)
	gauge.call("set_values", 0.8, 3.0, 4)
	var coins := SbKit.counter(120, "money", SbTheme.BODY)
	coins.alignment = BoxContainer.ALIGNMENT_BEGIN
	coins.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hud.add_child(coins)
	hud.position = Vector2(lo, float(ins.top) + SbTheme.SPACE_S)
	hud.size = hud.get_combined_minimum_size()
	# --- the wheel and the torpedo button (MobileControls.wheel_layout)
	var bsize: float = MobileControls.BUTTON_BASE_SIZE * clampf(vs.x / 816.0, 0.85, 1.4)
	var lay: Array = MobileControls.wheel_layout(safe, bsize, GameState.controls_side)
	var wc: Vector2 = lay[0]
	var wr: float = lay[1]
	var tc: Vector2 = lay[2]
	var trr: float = lay[3]
	var wheel := MobileFireWheel.new()
	wheel.name = "FakeWheel"
	wheel.radius = wr
	wheel.right_side = GameState.controls_side == 1
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: float = wr * MobileFireWheel.HIT_SLACK
	wheel.size = Vector2(box, box) * 2.0
	wheel.position = wc - Vector2(box, box)
	_root.add_child(wheel)
	_root.move_child(wheel, 2)
	var torp := _Torpedo.new()
	torp.name = "FakeTorpedo"
	torp.r = trr
	torp.position = tc - Vector2(trr, trr)
	torp.size = Vector2(trr, trr) * 2.0
	_root.add_child(torp)
	_root.move_child(torp, 2)
	# --- rings round what is explained
	# the VBox sorts its rows a frame late: measure the rows from their own sizes
	var sep: float = float(SbTheme.SPACE_XS)
	var hearts_h: float = hearts.get_combined_minimum_size().y
	var gauge_s: Vector2 = gauge.get_combined_minimum_size()
	var coins_s: Vector2 = coins.get_combined_minimum_size()
	var gauge_r := Rect2(hud.position + Vector2(0, hearts_h + sep), gauge_s)
	var coins_r := Rect2(hud.position + Vector2(0, hearts_h + sep + gauge_s.y + sep), coins_s)
	var wheel_r := Rect2(wc - Vector2(wr, wr), Vector2(wr, wr) * 2.0)
	var torp_r := Rect2(tc - Vector2(trr, trr), Vector2(trr, trr) * 2.0)
	for r in [gauge_r, coins_r, wheel_r, torp_r]:
		_rings.append((r as Rect2).grow(SbTheme.SPACE_XS))
	# --- labels: right of the HUD rows; over the ship; right of the torpedo; above the controls for the wheel
	var right_x: float = gauge_r.end.x + SbTheme.SPACE_L
	var w_right: float = maxf(160.0, hi - right_x)
	_place(chips.bars, Vector2(right_x, gauge_r.get_center().y), w_right, "left_mid")
	_place(chips.coins, Vector2(right_x, coins_r.get_center().y), w_right, "left_mid")
	var bars_end: float = (chips.bars as Control).get_rect().end.y + SbTheme.SPACE_XS
	if (chips.coins as Control).position.y < bars_end:
		(chips.coins as Control).position.y = bars_end
	_links.append([chips.bars, Vector2(gauge_r.end.x + SbTheme.SPACE_XS, gauge_r.get_center().y)])
	_links.append([chips.coins, Vector2(coins_r.end.x + SbTheme.SPACE_XS, coins_r.get_center().y)])
	var inward: float = -1.0 if GameState.controls_side == 1 else 1.0
	var tx: float = torp_r.end.x + SbTheme.SPACE_L if inward > 0.0 else torp_r.position.x - SbTheme.SPACE_L
	var w_t: float = maxf(160.0, (hi - tx) if inward > 0.0 else (tx - lo))
	_place(chips.torpedo, Vector2(tx, torp_r.get_center().y), w_t, "left_mid" if inward > 0.0 else "right_mid")
	_links.append([chips.torpedo, Vector2(torp_r.end.x + SbTheme.SPACE_XS if inward > 0.0 else torp_r.position.x - SbTheme.SPACE_XS, torp_r.get_center().y)])
	# wheel: two labels stacked above the torpedo button, on the wheel's side of the screen
	var top_y: float = minf(torp_r.position.y, wheel_r.position.y) - SbTheme.SPACE_L
	var wx: float = lo if inward > 0.0 else hi
	var w_w: float = (hi - lo) * 0.62
	_place(chips.switch, Vector2(wx, top_y), w_w, "bottom_left" if inward > 0.0 else "bottom_right")
	var sw_r := (chips.switch as Control).get_rect()
	_place(chips.fire, Vector2(wx, sw_r.position.y - SbTheme.SPACE_S), w_w, "bottom_left" if inward > 0.0 else "bottom_right")
	_links.append([chips.fire, wc + Vector2(0, -wr * 0.55)])
	_links.append([chips.switch, wc + MobileFireWheel.slot_dir(1, wheel.right_side) * wr * 0.55])
	# --- the ship, above the wheel's labels, and DRAG TO MOVE over it
	var ship := TextureRect.new()
	ship.name = "FakeShip"
	ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ship.texture = load(SHIP_TEX) if ResourceLoader.exists(SHIP_TEX) else null
	ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sw: float = 120.0 * clampf(vs.x / 816.0, 1.0, 1.4)
	ship.size = Vector2(sw, sw)
	var fire_top: float = (chips.fire as Control).get_rect().position.y
	ship.position = Vector2(vs.x * 0.5 - sw * 0.5, fire_top - SbTheme.SPACE_L - sw)
	_root.add_child(ship)
	_root.move_child(ship, 2)
	var ship_r := Rect2(ship.position, ship.size)
	_rings.append(ship_r.grow(SbTheme.SPACE_XS))
	_place(chips.move, Vector2(vs.x * 0.5, ship_r.position.y - SbTheme.SPACE_L), hi - lo, "bottom_mid")
	_links.append([chips.move, Vector2(ship_r.get_center().x, ship_r.position.y - SbTheme.SPACE_XS)])
	var room_top: float = maxf(hud.position.y + hud.size.y, (chips.coins as Control).get_rect().end.y) + SbTheme.SPACE_S
	if (chips.move as Control).position.y - room_top < title.get_combined_minimum_size().y + SbTheme.SPACE_M:
		# short screen (tablet): the label beside the ship, on the side away from the wheel
		var mx: float = ship_r.end.x + SbTheme.SPACE_L if inward > 0.0 else ship_r.position.x - SbTheme.SPACE_L
		_place(chips.move, Vector2(mx, ship_r.get_center().y), maxf(160.0, (hi - mx) if inward > 0.0 else (mx - lo)), "left_mid" if inward > 0.0 else "right_mid")
		_links[_links.size() - 1] = [chips.move, Vector2(ship_r.end.x + SbTheme.SPACE_XS if inward > 0.0 else ship_r.position.x - SbTheme.SPACE_XS, ship_r.get_center().y)]
	# --- title in the free band between the HUD and the ship's label; GOT IT at the bottom, on the side
	# away from the wheel (where the fight has its stick), so a thumb finds it where it will steer
	var band_top: float = maxf(hud.position.y + hud.size.y, (chips.coins as Control).get_rect().end.y) + SbTheme.SPACE_S
	var band_bot: float = minf((chips.move as Control).get_rect().position.y, ship_r.position.y) - SbTheme.SPACE_S
	title.custom_minimum_size = Vector2(hi - lo, 0)
	title.size = Vector2(hi - lo, 0)
	title.size = Vector2(hi - lo, title.get_combined_minimum_size().y)
	title.position = Vector2(lo, band_top + maxf(0.0, (band_bot - band_top - title.size.y) * 0.5))
	var half: float = (hi - lo) * 0.5 - SbTheme.SPACE_S
	got_it.custom_minimum_size = Vector2(half, SbTheme.MIN_TOUCH.y + SbTheme.SPACE_S)
	got_it.size = got_it.get_combined_minimum_size()
	var gx: float = (hi - got_it.size.x) if inward > 0.0 else lo
	got_it.position = Vector2(gx, safe.end.y - SbTheme.SPACE_M - got_it.size.y)
	(_root.get_node(^"Lines") as Control).queue_redraw()
	if not _arrived:
		_arrived = true
		SbKit.arrive([title, got_it] + chips.values())


var _arrived := false


## Puts a chip so `anchor` of it sits at `at`, at most `max_w` wide, inside the safe area.
func _place(chip: Control, at: Vector2, max_w: float, anchor: String) -> void:
	var l := chip.get_node(^"Word") as Label
	var f: Font = l.get_theme_font(&"font")
	var px: int = l.get_theme_font_size(&"font_size")
	var natural: float = f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 8.0 + SbTheme.SPACE_S * 2.0 + 8.0
	var w: float = minf(natural, max_w)
	l.custom_minimum_size = Vector2(w - SbTheme.SPACE_S * 2.0 - 8.0, 0)
	l.size = Vector2(l.custom_minimum_size.x, 0)
	l.update_minimum_size()
	l.size = Vector2(l.custom_minimum_size.x, l.get_combined_minimum_size().y)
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


class _Torpedo extends Control:
	var r: float = 60.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, r, Color(MobileFireWheel.TORPEDO_COLOR, 0.35))
		draw_arc(c, r, 0.0, TAU, 48, MobileFireWheel.TORPEDO_COLOR, 5.0, true)
		ControlsGuide.ButtonScript.draw_torpedo(self, c, r * 0.55, Color(1, 0.95, 0.9))
